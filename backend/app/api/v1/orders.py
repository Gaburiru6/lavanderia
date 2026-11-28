"""Orders and WhatsApp receipts endpoints."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.common import MessageResponse
from app.schemas.order import OrderCreate, OrderRead, OrderStatusUpdate, OrderSummaryRead
from app.services.order_service import OrderService

router = APIRouter(prefix="/orders", tags=["Notas e Pedidos"])
service = OrderService()


@router.get("", response_model=list[OrderSummaryRead])
def list_orders(
    customer_id: int | None = Query(default=None),
    status_filter: str | None = Query(default=None, alias="status"),
    payment_status: str | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
) -> list[OrderSummaryRead]:
    return service.list_orders(
        db,
        customer_id=customer_id,
        status=status_filter,
        payment_status=payment_status,
        limit=limit,
        offset=offset,
    )


@router.get("/{order_id}", response_model=OrderRead)
def get_order(order_id: int, db: Session = Depends(get_db)) -> OrderRead:
    return service.get_order(db, order_id)


@router.post("", response_model=OrderRead, status_code=status.HTTP_201_CREATED)
def create_order(payload: OrderCreate, db: Session = Depends(get_db)) -> OrderRead:
    return service.create_order(db, payload)


@router.patch("/{order_id}", response_model=OrderRead)
def update_order(
    order_id: int,
    payload: OrderStatusUpdate,
    db: Session = Depends(get_db),
) -> OrderRead:
    return service.update_order(db, order_id, payload)


@router.delete("/{order_id}", response_model=MessageResponse)
def delete_order(order_id: int, db: Session = Depends(get_db)) -> MessageResponse:
    service.delete_order(db, order_id)
    return MessageResponse(message="Nota removida com sucesso.")
