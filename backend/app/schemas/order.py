"""Order and receipt schemas."""

from datetime import datetime
from decimal import Decimal
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.schemas.common import Money

OrderStatus = Literal["pending", "washing", "ready", "delivered", "cancelled"]
PaymentStatus = Literal["unpaid", "paid"]


class OrderItemInput(BaseModel):
    garment_type_id: int = Field(..., gt=0)
    quantity: int = Field(..., gt=0, le=9999)


class OrderCreate(BaseModel):
    customer_id: int = Field(..., gt=0)
    items: list[OrderItemInput] = Field(..., min_length=1)
    discount: Decimal = Field(default=Decimal("0.00"), ge=0, max_digits=10, decimal_places=2)
    payment_status: PaymentStatus = "unpaid"
    notes: str | None = Field(default=None, max_length=1000)

    @field_validator("notes")
    @classmethod
    def clean_notes(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned if cleaned else None


class OrderStatusUpdate(BaseModel):
    status: OrderStatus | None = None
    payment_status: PaymentStatus | None = None
    notes: str | None = Field(default=None, max_length=1000)
    mark_whatsapp_shared: bool = False


class OrderItemRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    garment_type_id: int | None
    garment_name: str
    unit_price: Money
    quantity: int
    line_total: Money


class OrderSummaryRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    code: str
    customer_id: int
    customer_name: str
    customer_phone: str
    status: str
    payment_status: str
    discount: Money
    subtotal: Money
    total_amount: Money
    total_pieces: int
    notes: str | None
    whatsapp_shared_at: datetime | None
    created_at: datetime
    updated_at: datetime


class OrderRead(OrderSummaryRead):
    items: list[OrderItemRead]
    whatsapp_message: str = ""
