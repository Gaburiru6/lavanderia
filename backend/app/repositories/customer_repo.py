"""Customer persistence repository."""

from decimal import Decimal

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.customer import Customer
from app.models.order import Order


class CustomerRepository:
    """Database access helpers for customers."""

    def list_with_stats(self, db: Session, search: str | None = None) -> list[tuple[Customer, int, Decimal]]:
        """Return active customers with non-cancelled order counts and total spent."""
        stmt = (
            select(
                Customer,
                func.count(Order.id).label("orders_count"),
                func.coalesce(func.sum(Order.total_amount), Decimal("0.00")).label("total_spent"),
            )
            .outerjoin(
                Order,
                (Order.customer_id == Customer.id) & (Order.status != "cancelled"),
            )
            .where(Customer.is_active.is_(True))
            .group_by(Customer.id)
            .order_by(Customer.name.asc())
        )
        if search:
            pattern = f"%{search.strip()}%"
            stmt = stmt.where((Customer.name.ilike(pattern)) | (Customer.phone.ilike(pattern)))

        rows = db.execute(stmt).all()
        return [(row[0], int(row[1] or 0), Decimal(row[2] or 0)) for row in rows]

    def get_by_id(self, db: Session, customer_id: int, include_inactive: bool = False) -> Customer | None:
        stmt = select(Customer).where(Customer.id == customer_id)
        if not include_inactive:
            stmt = stmt.where(Customer.is_active.is_(True))
        return db.scalar(stmt)

    def get_stats(self, db: Session, customer_id: int) -> tuple[int, Decimal]:
        stmt = select(
            func.count(Order.id),
            func.coalesce(func.sum(Order.total_amount), Decimal("0.00")),
        ).where((Order.customer_id == customer_id) & (Order.status != "cancelled"))
        row = db.execute(stmt).one()
        return int(row[0] or 0), Decimal(row[1] or 0)

    def count_active(self, db: Session) -> int:
        stmt = select(func.count(Customer.id)).where(Customer.is_active.is_(True))
        return int(db.scalar(stmt) or 0)

    def save(self, db: Session, customer: Customer) -> Customer:
        db.add(customer)
        db.commit()
        db.refresh(customer)
        return customer
