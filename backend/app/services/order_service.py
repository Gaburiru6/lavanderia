"""Order creation, status management, and WhatsApp receipt formatting."""

from collections import OrderedDict
from datetime import UTC, datetime, timedelta, timezone
from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.exceptions import NotFoundError, ValidationDomainError
from app.models.order import Order, OrderItem
from app.repositories.customer_repo import CustomerRepository
from app.repositories.garment_repo import GarmentRepository
from app.repositories.order_repo import OrderRepository
from app.schemas.order import OrderCreate, OrderItemRead, OrderRead, OrderStatusUpdate, OrderSummaryRead

BRAZIL_TZ = timezone(timedelta(hours=-3))


def format_brl(value: Decimal) -> str:
    """Format a Decimal monetary amount in Brazilian Real format (R$ 1.234,56)."""
    quantized = Decimal(value).quantize(Decimal("0.01"))
    formatted = f"{quantized:,.2f}"
    formatted = formatted.replace(",", "X").replace(".", ",").replace("X", ".")
    return f"R$ {formatted}"


class OrderService:
    """Handles transactional order creation and WhatsApp receipt generation."""

    def __init__(
        self,
        order_repo: OrderRepository | None = None,
        customer_repo: CustomerRepository | None = None,
        garment_repo: GarmentRepository | None = None,
    ) -> None:
        self.order_repo = order_repo or OrderRepository()
        self.customer_repo = customer_repo or CustomerRepository()
        self.garment_repo = garment_repo or GarmentRepository()

    def list_orders(
        self,
        db: Session,
        customer_id: int | None = None,
        status: str | None = None,
        payment_status: str | None = None,
        limit: int = 50,
        offset: int = 0,
    ) -> list[OrderSummaryRead]:
        orders = self.order_repo.list_orders(
            db,
            customer_id=customer_id,
            status=status,
            payment_status=payment_status,
            limit=limit,
            offset=offset,
        )
        return [OrderSummaryRead.model_validate(order) for order in orders]

    def get_order(self, db: Session, order_id: int) -> OrderRead:
        order = self.order_repo.get_by_id(db, order_id)
        if not order:
            raise NotFoundError("Nota/Pedido", order_id)
        return self._to_order_read(order)

    def create_order(self, db: Session, payload: OrderCreate) -> OrderRead:
        customer = self.customer_repo.get_by_id(db, payload.customer_id)
        if not customer:
            raise NotFoundError("Cliente", payload.customer_id)

        merged_quantities: OrderedDict[int, int] = OrderedDict()
        for item in payload.items:
            merged_quantities[item.garment_type_id] = (
                merged_quantities.get(item.garment_type_id, 0) + item.quantity
            )

        garment_ids = list(merged_quantities.keys())
        garments = self.garment_repo.get_active_by_ids(db, garment_ids)
        garment_map = {g.id: g for g in garments}

        missing_ids = [gid for gid in garment_ids if gid not in garment_map]
        if missing_ids:
            raise ValidationDomainError(
                f"Peça(s) inexistente(s) ou inativa(s): {', '.join(map(str, missing_ids))}."
            )

        subtotal = Decimal("0.00")
        total_pieces = 0
        order_items: list[OrderItem] = []

        for gid, quantity in merged_quantities.items():
            garment = garment_map[gid]
            unit_price = Decimal(garment.unit_price).quantize(Decimal("0.01"))
            line_total = (unit_price * quantity).quantize(Decimal("0.01"))
            subtotal += line_total
            total_pieces += quantity
            order_items.append(
                OrderItem(
                    garment_type_id=garment.id,
                    garment_name=garment.name,
                    unit_price=unit_price,
                    quantity=quantity,
                    line_total=line_total,
                )
            )

        discount = Decimal(payload.discount).quantize(Decimal("0.01"))
        if discount > subtotal:
            raise ValidationDomainError("O desconto não pode ser maior que o subtotal da nota.")

        total_amount = (subtotal - discount).quantize(Decimal("0.01"))
        next_number = self.order_repo.next_order_number(db)
        order_code = f"LAV-{next_number:04d}"

        order = Order(
            code=order_code,
            customer_id=customer.id,
            customer_name=customer.name,
            customer_phone=customer.phone,
            status="pending",
            payment_status=payload.payment_status,
            discount=discount,
            subtotal=subtotal,
            total_amount=total_amount,
            total_pieces=total_pieces,
            notes=payload.notes,
            items=order_items,
        )
        saved = self.order_repo.save(db, order)
        return self._to_order_read(saved)

    def update_order(self, db: Session, order_id: int, payload: OrderStatusUpdate) -> OrderRead:
        order = self.order_repo.get_by_id(db, order_id)
        if not order:
            raise NotFoundError("Nota/Pedido", order_id)

        if payload.status is not None:
            order.status = payload.status
        if payload.payment_status is not None:
            order.payment_status = payload.payment_status
        if payload.notes is not None:
            order.notes = payload.notes.strip() or None
        if payload.mark_whatsapp_shared:
            order.whatsapp_shared_at = datetime.now(UTC)

        saved = self.order_repo.save(db, order)
        return self._to_order_read(saved)

    def delete_order(self, db: Session, order_id: int) -> None:
        order = self.order_repo.get_by_id(db, order_id)
        if not order:
            raise NotFoundError("Nota/Pedido", order_id)
        self.order_repo.delete(db, order)

    def build_whatsapp_message(self, order: Order, laundry_name: str | None = None) -> str:
        brand = laundry_name or get_settings().laundry_display_name
        created = order.created_at
        if created.tzinfo is None:
            created = created.replace(tzinfo=UTC)
        local_dt = created.astimezone(BRAZIL_TZ)
        date_str = local_dt.strftime("%d/%m/%Y às %H:%M")

        lines = [
            f"🫧 *{brand}*",
            f"📄 *Nota de Serviço:* {order.code}",
            f"📅 *Data:* {date_str}",
            f"👤 *Cliente:* {order.customer_name}",
            "",
            "*Itens:*",
        ]
        for item in order.items:
            lines.append(
                f"• {item.quantity}x {item.garment_name} "
                f"({format_brl(item.unit_price)}) = *{format_brl(item.line_total)}*"
            )

        lines.append("")
        lines.append(f"🧺 *Total de peças:* {order.total_pieces}")
        if Decimal(order.discount) > Decimal("0.00"):
            lines.append(f"💵 *Subtotal:* {format_brl(order.subtotal)}")
            lines.append(f"🏷️ *Desconto:* -{format_brl(order.discount)}")
        lines.append(f"💰 *Valor Total:* *{format_brl(order.total_amount)}*")
        payment_label = "Pago ✅" if order.payment_status == "paid" else "A pagar na retirada/entrega ⏳"
        lines.append(f"💳 *Pagamento:* {payment_label}")

        if order.notes:
            lines.append(f"📝 *Obs:* {order.notes}")

        lines.append("")
        lines.append("Obrigado pela preferência! Qualquer dúvida estamos à disposição.")
        return "\n".join(lines)

    def _to_order_read(self, order: Order) -> OrderRead:
        return OrderRead(
            id=order.id,
            code=order.code,
            customer_id=order.customer_id,
            customer_name=order.customer_name,
            customer_phone=order.customer_phone,
            status=order.status,
            payment_status=order.payment_status,
            discount=order.discount,
            subtotal=order.subtotal,
            total_amount=order.total_amount,
            total_pieces=order.total_pieces,
            notes=order.notes,
            whatsapp_shared_at=order.whatsapp_shared_at,
            created_at=order.created_at,
            updated_at=order.updated_at,
            items=[OrderItemRead.model_validate(item) for item in order.items],
            whatsapp_message=self.build_whatsapp_message(order),
        )
