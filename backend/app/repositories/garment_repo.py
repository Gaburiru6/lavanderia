"""Garment type persistence repository."""

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.garment_type import GarmentType


class GarmentRepository:
    """Database access helpers for garment catalog and prices."""

    def list_active(
        self,
        db: Session,
        search: str | None = None,
        category: str | None = None,
    ) -> list[GarmentType]:
        stmt = (
            select(GarmentType)
            .where(GarmentType.is_active.is_(True))
            .order_by(GarmentType.category.asc(), GarmentType.name.asc())
        )
        if search:
            pattern = f"%{search.strip()}%"
            stmt = stmt.where(
                (GarmentType.name.ilike(pattern)) | (GarmentType.category.ilike(pattern))
            )
        if category and category.lower() != "todas":
            stmt = stmt.where(func.lower(GarmentType.category) == category.strip().lower())
        return list(db.scalars(stmt).all())

    def get_by_id(self, db: Session, garment_id: int, include_inactive: bool = False) -> GarmentType | None:
        stmt = select(GarmentType).where(GarmentType.id == garment_id)
        if not include_inactive:
            stmt = stmt.where(GarmentType.is_active.is_(True))
        return db.scalar(stmt)

    def get_active_by_ids(self, db: Session, garment_ids: list[int]) -> list[GarmentType]:
        if not garment_ids:
            return []
        stmt = select(GarmentType).where(
            GarmentType.id.in_(garment_ids),
            GarmentType.is_active.is_(True),
        )
        return list(db.scalars(stmt).all())

    def find_active_by_name(
        self,
        db: Session,
        name: str,
        exclude_id: int | None = None,
    ) -> GarmentType | None:
        stmt = select(GarmentType).where(
            GarmentType.is_active.is_(True),
            func.lower(GarmentType.name) == name.strip().lower(),
        )
        if exclude_id is not None:
            stmt = stmt.where(GarmentType.id != exclude_id)
        return db.scalar(stmt)

    def count_active(self, db: Session) -> int:
        stmt = select(func.count(GarmentType.id)).where(GarmentType.is_active.is_(True))
        return int(db.scalar(stmt) or 0)

    def save(self, db: Session, garment: GarmentType) -> GarmentType:
        db.add(garment)
        db.commit()
        db.refresh(garment)
        return garment
