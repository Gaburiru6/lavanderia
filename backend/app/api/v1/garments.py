"""Garment catalog and unit pricing endpoints."""

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.common import MessageResponse
from app.schemas.garment_type import GarmentTypeCreate, GarmentTypeRead, GarmentTypeUpdate
from app.services.garment_service import GarmentService

router = APIRouter(prefix="/garments", tags=["Peças e Preços"])
service = GarmentService()


@router.get("", response_model=list[GarmentTypeRead])
def list_garments(
    search: str | None = Query(default=None, description="Filtrar por nome ou categoria"),
    category: str | None = Query(default=None, description="Filtrar por categoria"),
    db: Session = Depends(get_db),
) -> list[GarmentTypeRead]:
    return service.list_garments(db, search=search, category=category)


@router.get("/{garment_id}", response_model=GarmentTypeRead)
def get_garment(garment_id: int, db: Session = Depends(get_db)) -> GarmentTypeRead:
    return service.get_garment(db, garment_id)


@router.post("", response_model=GarmentTypeRead, status_code=status.HTTP_201_CREATED)
def create_garment(payload: GarmentTypeCreate, db: Session = Depends(get_db)) -> GarmentTypeRead:
    return service.create_garment(db, payload)


@router.put("/{garment_id}", response_model=GarmentTypeRead)
def update_garment(
    garment_id: int,
    payload: GarmentTypeUpdate,
    db: Session = Depends(get_db),
) -> GarmentTypeRead:
    return service.update_garment(db, garment_id, payload)


@router.delete("/{garment_id}", response_model=MessageResponse)
def delete_garment(garment_id: int, db: Session = Depends(get_db)) -> MessageResponse:
    service.delete_garment(db, garment_id)
    return MessageResponse(message="Tipo de peça removido com sucesso.")
