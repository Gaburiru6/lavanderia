"""Shared schema types and common responses."""

from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, PlainSerializer

Money = Annotated[
    Decimal,
    PlainSerializer(lambda v: float(round(v, 2)), return_type=float, when_used="json"),
]


class HealthResponse(BaseModel):
    status: str
    app_name: str
    version: str
    database: str


class MessageResponse(BaseModel):
    message: str
