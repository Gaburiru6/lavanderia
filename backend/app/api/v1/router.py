"""API v1 router aggregator with JWT protection on business resources."""

from fastapi import APIRouter, Depends

from app.api.deps import get_current_user
from app.api.v1 import auth, customers, dashboard, garments, health, orders

api_v1_router = APIRouter(prefix="/api/v1")
api_v1_router.include_router(health.router)
api_v1_router.include_router(auth.router)

protected_deps = [Depends(get_current_user)]
api_v1_router.include_router(customers.router, dependencies=protected_deps)
api_v1_router.include_router(garments.router, dependencies=protected_deps)
api_v1_router.include_router(orders.router, dependencies=protected_deps)
api_v1_router.include_router(dashboard.router, dependencies=protected_deps)
