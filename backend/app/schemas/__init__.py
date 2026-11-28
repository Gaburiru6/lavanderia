"""Schema exports."""

from app.schemas.common import HealthResponse, MessageResponse
from app.schemas.customer import CustomerCreate, CustomerRead, CustomerUpdate
from app.schemas.dashboard import (
    DailyRevenuePoint,
    DashboardPeriod,
    DashboardResponse,
    GarmentRevenueBreakdown,
    TopCustomerSummary,
)
from app.schemas.garment_type import GarmentTypeCreate, GarmentTypeRead, GarmentTypeUpdate
from app.schemas.order import (
    OrderCreate,
    OrderItemInput,
    OrderItemRead,
    OrderRead,
    OrderStatusUpdate,
    OrderSummaryRead,
)

__all__ = [
    "CustomerCreate",
    "CustomerRead",
    "CustomerUpdate",
    "DailyRevenuePoint",
    "DashboardPeriod",
    "DashboardResponse",
    "GarmentRevenueBreakdown",
    "GarmentTypeCreate",
    "GarmentTypeRead",
    "GarmentTypeUpdate",
    "HealthResponse",
    "MessageResponse",
    "OrderCreate",
    "OrderItemInput",
    "OrderItemRead",
    "OrderRead",
    "OrderStatusUpdate",
    "OrderSummaryRead",
    "TopCustomerSummary",
]