"""Service exports."""

from app.services.auth_service import AuthService
from app.services.customer_service import CustomerService
from app.services.dashboard_service import DashboardService
from app.services.garment_service import GarmentService
from app.services.order_service import OrderService

__all__ = [
    "AuthService",
    "CustomerService",
    "DashboardService",
    "GarmentService",
    "OrderService",
]
