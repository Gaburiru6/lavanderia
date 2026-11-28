"""Revenue dashboard analytics endpoints."""

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.api.deps import get_db
from app.schemas.dashboard import DashboardPeriod, DashboardResponse
from app.services.dashboard_service import DashboardService

router = APIRouter(prefix="/dashboard", tags=["Dashboard"])
service = DashboardService()


@router.get("", response_model=DashboardResponse)
def get_dashboard(
    period: DashboardPeriod = Query(default="30d", description="Período: today, 7d, 30d, month, all"),
    db: Session = Depends(get_db),
) -> DashboardResponse:
    return service.get_dashboard(db, period=period)
