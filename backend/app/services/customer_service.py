"""Customer business logic service."""

from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.exceptions import NotFoundError
from app.models.customer import Customer
from app.repositories.customer_repo import CustomerRepository
from app.schemas.customer import CustomerCreate, CustomerRead, CustomerUpdate


class CustomerService:
    """Handles customer lifecycle and summary enrichment."""

    def __init__(self, repo: CustomerRepository | None = None) -> None:
        self.repo = repo or CustomerRepository()

    def list_customers(self, db: Session, search: str | None = None) -> list[CustomerRead]:
        rows = self.repo.list_with_stats(db, search=search)
        return [
            self._to_read(customer, orders_count=orders_count, total_spent=total_spent)
            for customer, orders_count, total_spent in rows
        ]

    def get_customer(self, db: Session, customer_id: int) -> CustomerRead:
        customer = self.repo.get_by_id(db, customer_id)
        if not customer:
            raise NotFoundError("Cliente", customer_id)
        orders_count, total_spent = self.repo.get_stats(db, customer.id)
        return self._to_read(customer, orders_count=orders_count, total_spent=total_spent)

    def create_customer(self, db: Session, payload: CustomerCreate) -> CustomerRead:
        customer = Customer(
            name=payload.name,
            phone=payload.phone,
            email=payload.email,
            address=payload.address,
            notes=payload.notes,
        )
        saved = self.repo.save(db, customer)
        return self._to_read(saved, orders_count=0, total_spent=Decimal("0.00"))

    def update_customer(self, db: Session, customer_id: int, payload: CustomerUpdate) -> CustomerRead:
        customer = self.repo.get_by_id(db, customer_id)
        if not customer:
            raise NotFoundError("Cliente", customer_id)

        update_data = payload.model_dump(exclude_unset=True)
        for field, value in update_data.items():
            if isinstance(value, str):
                value = value.strip() or None if field in {"email", "address", "notes"} else value.strip()
            setattr(customer, field, value)

        saved = self.repo.save(db, customer)
        orders_count, total_spent = self.repo.get_stats(db, saved.id)
        return self._to_read(saved, orders_count=orders_count, total_spent=total_spent)

    def delete_customer(self, db: Session, customer_id: int) -> None:
        customer = self.repo.get_by_id(db, customer_id)
        if not customer:
            raise NotFoundError("Cliente", customer_id)
        customer.is_active = False
        self.repo.save(db, customer)

    @staticmethod
    def _to_read(customer: Customer, orders_count: int, total_spent: Decimal) -> CustomerRead:
        return CustomerRead(
            id=customer.id,
            name=customer.name,
            phone=customer.phone,
            email=customer.email,
            address=customer.address,
            notes=customer.notes,
            is_active=customer.is_active,
            created_at=customer.created_at,
            updated_at=customer.updated_at,
            orders_count=orders_count,
            total_spent=total_spent,
        )
