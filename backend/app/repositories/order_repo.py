"""Order persistence repository."""

from datetime import datetime

from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from app.models.order import Order, OrderItem


class OrderRepository:
    """Database access helpers for laundry orders and order items."""

    def list_orders(
        self,
        db: Session,
        customer_id: int | None = None,
        status: str | None = None,
        payment_status: str | None = None,
        limit: int = 50,
        offset: int = 0,
    ) -> list[Order]:
        stmt = select(Order).options(joinedload(Order.items)).order_by(Order.created_at.desc(), Order.id.desc())
        if customer_id is not None:
            stmt = stmt.where(Order.customer_id == customer_id)
        if status:
            stmt = stmt.where(Order.status == status)
        if payment_status:
            stmt = stmt.where(Order.payment_status == payment_status)
        stmt = stmt.limit(limit).offset(offset)
        return list(db.scalars(stmt).unique().all())

    def get_by_id(self, db: Session, order_id: int) -> Order | None:
        stmt = select(Order).options(joinedload(Order.items)).where(Order.id == order_id)
        return db.scalars(stmt).unique().first()

    def next_order_number(self, db: Session) -> int:
        max_id = db.scalar(select(func.coalesce(func.max(Order.id), 0)))
        return int(max_id or 0) + 1

    def list_in_range(self, db: Session, start_dt: datetime | None) -> list[Order]:
        stmt = select(Order).options(joinedload(Order.items)).order_by(Order.created_at.desc(), Order.id.desc())
        if start_dt is not None:
            stmt = stmt.where(Order.created_at >= start_dt)
        return list(db.scalars(stmt).unique().all())

    def list_order_items_in_range(self, db: Session, start_dt: datetime | None) -> list[OrderItem]:
        stmt = (
            select(OrderItem)
            .join(Order, OrderItem.order_id == Order.id)
            .where(Order.status != "cancelled")
        )
        if start_dt is not None:
            stmt = stmt.where(Order.created_at >= start_dt)
        return list(db.scalars(stmt).all())

    def save(self, db: Session, order: Order) -> Order:
        db.add(order)
        db.commit()
        db.refresh(order)
        return self.get_by_id(db, order.id) or order

    def delete(self, db: Session, order: Order) -> None:
        db.delete(order)
        db.commit()
