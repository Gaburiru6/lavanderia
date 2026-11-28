"""Dashboard analytics response schemas."""

from typing import Literal

from pydantic import BaseModel

from app.schemas.common import Money
from app.schemas.order import OrderSummaryRead

DashboardPeriod = Literal["today", "7d", "30d", "month", "all"]


class DailyRevenuePoint(BaseModel):
    date: str
    label: str
    revenue: Money
    orders_count: int
    pieces_count: int


class GarmentRevenueBreakdown(BaseModel):
    garment_name: str
    total_quantity: int
    total_revenue: Money


class TopCustomerSummary(BaseModel):
    customer_id: int
    customer_name: str
    orders_count: int
    total_spent: Money


class DashboardResponse(BaseModel):
    period: DashboardPeriod
    total_revenue: Money
    paid_revenue: Money
    pending_revenue: Money
    orders_count: int
    cancelled_orders_count: int
    total_pieces: int
    average_ticket: Money
    active_customers_count: int
    active_garments_count: int
    daily_revenue: list[DailyRevenuePoint]
    top_garments: list[GarmentRevenueBreakdown]
    top_customers: list[TopCustomerSummary]
    recent_orders: list[OrderSummaryRead]
