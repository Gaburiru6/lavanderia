"""Customer endpoints."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.common import MessageResponse
from app.schemas.customer import CustomerCreate, CustomerRead, CustomerUpdate
from app.services.customer_service import CustomerService

router = APIRouter(prefix="/customers", tags=["Clientes"])
service = CustomerService()


@router.get("", response_model=list[CustomerRead])
def list_customers(
    search: str | None = Query(default=None, description="Filtrar por nome ou telefone"),
    db: Session = Depends(get_db),
) -> list[CustomerRead]:
    return service.list_customers(db, search=search)


@router.get("/{customer_id}", response_model=CustomerRead)
def get_customer(customer_id: int, db: Session = Depends(get_db)) -> CustomerRead:
    return service.get_customer(db, customer_id)


@router.post("", response_model=CustomerRead, status_code=status.HTTP_201_CREATED)
def create_customer(payload: CustomerCreate, db: Session = Depends(get_db)) -> CustomerRead:
    return service.create_customer(db, payload)


@router.put("/{customer_id}", response_model=CustomerRead)
def update_customer(
    customer_id: int,
    payload: CustomerUpdate,
    db: Session = Depends(get_db),
) -> CustomerRead:
    return service.update_customer(db, customer_id, payload)


@router.delete("/{customer_id}", response_model=MessageResponse)
def delete_customer(customer_id: int, db: Session = Depends(get_db)) -> MessageResponse:
    service.delete_customer(db, customer_id)
    return MessageResponse(message="Cliente removido com sucesso.")
