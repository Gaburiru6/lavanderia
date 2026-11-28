"""Garment type request and response schemas."""

from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import Money

ALLOWED_ICONS = {
    "checkroom",
    "shirt",
    "pants",
    "dress",
    "bed",
    "towel",
    "suit",
    "jacket",
    "socks",
    "sparkles",
}


class GarmentTypeBase(BaseModel):
    name: str = Field(..., min_length=2, max_length=100)
    unit_price: Decimal = Field(..., gt=0, max_digits=10, decimal_places=2)
    category: str = Field(default="Geral", min_length=2, max_length=50)
    icon_key: str = Field(default="checkroom", max_length=40)

    @field_validator("name", "category")
    @classmethod
    def strip_text(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned:
            raise ValueError("Campo obrigatório não pode ser vazio.")
        return cleaned

    @field_validator("icon_key")
    @classmethod
    def normalize_icon(cls, value: str) -> str:
        cleaned = value.strip().lower()
        return cleaned if cleaned in ALLOWED_ICONS else "checkroom"


class GarmentTypeCreate(GarmentTypeBase):
    pass


class GarmentTypeUpdate(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=100)
    unit_price: Decimal | None = Field(default=None, gt=0, max_digits=10, decimal_places=2)
    category: str | None = Field(default=None, min_length=2, max_length=50)
    icon_key: str | None = Field(default=None, max_length=40)

    @field_validator("icon_key")
    @classmethod
    def normalize_icon(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip().lower()
        return cleaned if cleaned in ALLOWED_ICONS else "checkroom"


class GarmentTypeRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    unit_price: Money
    category: str
    icon_key: str
    is_active: bool
    created_at: datetime
    updated_at: datetime
