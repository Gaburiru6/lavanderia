"""Garment type catalog and pricing service."""

from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.exceptions import ConflictError, NotFoundError
from app.models.garment_type import GarmentType
from app.repositories.garment_repo import GarmentRepository
from app.schemas.garment_type import GarmentTypeCreate, GarmentTypeRead, GarmentTypeUpdate


class GarmentService:
    """Handles CRUD for laundry garment types and unit prices."""

    def __init__(self, repo: GarmentRepository | None = None) -> None:
        self.repo = repo or GarmentRepository()

    def list_garments(
        self,
        db: Session,
        search: str | None = None,
        category: str | None = None,
    ) -> list[GarmentTypeRead]:
        garments = self.repo.list_active(db, search=search, category=category)
        return [GarmentTypeRead.model_validate(item) for item in garments]

    def get_garment(self, db: Session, garment_id: int) -> GarmentTypeRead:
        garment = self.repo.get_by_id(db, garment_id)
        if not garment:
            raise NotFoundError("Tipo de peça", garment_id)
        return GarmentTypeRead.model_validate(garment)

    def create_garment(self, db: Session, payload: GarmentTypeCreate) -> GarmentTypeRead:
        existing = self.repo.find_active_by_name(db, payload.name)
        if existing:
            raise ConflictError(f"Já existe uma peça ativa cadastrada com o nome '{payload.name}'.")

        garment = GarmentType(
            name=payload.name,
            unit_price=Decimal(payload.unit_price).quantize(Decimal("0.01")),
            category=payload.category,
            icon_key=payload.icon_key,
        )
        saved = self.repo.save(db, garment)
        return GarmentTypeRead.model_validate(saved)

    def update_garment(self, db: Session, garment_id: int, payload: GarmentTypeUpdate) -> GarmentTypeRead:
        garment = self.repo.get_by_id(db, garment_id)
        if not garment:
            raise NotFoundError("Tipo de peça", garment_id)

        update_data = payload.model_dump(exclude_unset=True)
        if "name" in update_data and update_data["name"] is not None:
            new_name = update_data["name"].strip()
            duplicate = self.repo.find_active_by_name(db, new_name, exclude_id=garment_id)
            if duplicate:
                raise ConflictError(f"Já existe outra peça ativa com o nome '{new_name}'.")
            update_data["name"] = new_name

        if "category" in update_data and update_data["category"] is not None:
            update_data["category"] = update_data["category"].strip()

        if "unit_price" in update_data and update_data["unit_price"] is not None:
            update_data["unit_price"] = Decimal(update_data["unit_price"]).quantize(Decimal("0.01"))

        for field, value in update_data.items():
            if value is not None:
                setattr(garment, field, value)

        saved = self.repo.save(db, garment)
        return GarmentTypeRead.model_validate(saved)

    def delete_garment(self, db: Session, garment_id: int) -> None:
        garment = self.repo.get_by_id(db, garment_id)
        if not garment:
            raise NotFoundError("Tipo de peça", garment_id)
        garment.is_active = False
        self.repo.save(db, garment)
