"""Dashboard analytics aggregation service."""

from collections import defaultdict
from datetime import UTC, datetime, timedelta, timezone
from decimal import Decimal

from sqlalchemy.orm import Session

from app.repositories.customer_repo import CustomerRepository
from app.repositories.garment_repo import GarmentRepository
from app.repositories.order_repo import OrderRepository
from app.schemas.dashboard import (
    DailyRevenuePoint,
    DashboardPeriod,
    DashboardResponse,
    GarmentRevenueBreakdown,
    TopCustomerSummary,
)
from app.schemas.order import OrderSummaryRead

BRAZIL_TZ = timezone(timedelta(hours=-3))


class DashboardService:
    """Computes KPIs, daily revenue series, top garments, and top customers."""

    def __init__(
        self,
        order_repo: OrderRepository | None = None,
        customer_repo: CustomerRepository | None = None,
        garment_repo: GarmentRepository | None = None,
    ) -> None:
        self.order_repo = order_repo or OrderRepository()
        self.customer_repo = customer_repo or CustomerRepository()
        self.garment_repo = garment_repo or GarmentRepository()

    def get_dashboard(self, db: Session, period: DashboardPeriod = "30d") -> DashboardResponse:
        now_local = datetime.now(BRAZIL_TZ)
        start_dt = self._resolve_start_datetime(now_local, period)

        all_orders = self.order_repo.list_in_range(db, start_dt=start_dt)
        valid_orders = [o for o in all_orders if o.status != "cancelled"]
        cancelled_count = sum(1 for o in all_orders if o.status == "cancelled")

        total_revenue = sum((Decimal(o.total_amount) for o in valid_orders), Decimal("0.00"))
        paid_revenue = sum(
            (Decimal(o.total_amount) for o in valid_orders if o.payment_status == "paid"),
            Decimal("0.00"),
        )
        pending_revenue = (total_revenue - paid_revenue).quantize(Decimal("0.01"))
        orders_count = len(valid_orders)
        total_pieces = sum(o.total_pieces for o in valid_orders)
        average_ticket = (
            (total_revenue / orders_count).quantize(Decimal("0.01"))
            if orders_count > 0
            else Decimal("0.00")
        )

        # Daily revenue aggregation (filled across continuous days for 7d/30d/today/month)
        daily_map: dict[str, dict[str, Decimal | int]] = defaultdict(
            lambda: {"revenue": Decimal("0.00"), "orders_count": 0, "pieces_count": 0}
        )
        for order in valid_orders:
            created = order.created_at
            if created.tzinfo is None:
                created = created.replace(tzinfo=UTC)
            local_date = created.astimezone(BRAZIL_TZ).date().isoformat()
            daily_map[local_date]["revenue"] = Decimal(daily_map[local_date]["revenue"]) + Decimal(
                order.total_amount
            )
            daily_map[local_date]["orders_count"] = int(daily_map[local_date]["orders_count"]) + 1
            daily_map[local_date]["pieces_count"] = int(daily_map[local_date]["pieces_count"]) + order.total_pieces

        daily_points = self._build_daily_series(now_local, period, daily_map)

        # Top garments
        items = self.order_repo.list_order_items_in_range(db, start_dt=start_dt)
        garment_agg: dict[str, dict[str, Decimal | int]] = defaultdict(
            lambda: {"qty": 0, "rev": Decimal("0.00")}
        )
        for item in items:
            garment_agg[item.garment_name]["qty"] = int(garment_agg[item.garment_name]["qty"]) + item.quantity
            garment_agg[item.garment_name]["rev"] = Decimal(garment_agg[item.garment_name]["rev"]) + Decimal(
                item.line_total
            )

        top_garments = [
            GarmentRevenueBreakdown(
                garment_name=name,
                total_quantity=int(stats["qty"]),
                total_revenue=Decimal(stats["rev"]).quantize(Decimal("0.01")),
            )
            for name, stats in sorted(
                garment_agg.items(),
                key=lambda kv: (Decimal(kv[1]["rev"]), int(kv[1]["qty"])),
                reverse=True,
            )[:8]
        ]

        # Top customers
        cust_agg: dict[int, dict[str, object]] = {}
        for order in valid_orders:
            entry = cust_agg.setdefault(
                order.customer_id,
                {"name": order.customer_name, "orders": 0, "spent": Decimal("0.00")},
            )
            entry["orders"] = int(entry["orders"]) + 1
            entry["spent"] = Decimal(entry["spent"]) + Decimal(order.total_amount)

        top_customers = [
            TopCustomerSummary(
                customer_id=cid,
                customer_name=str(stats["name"]),
                orders_count=int(stats["orders"]),
                total_spent=Decimal(stats["spent"]).quantize(Decimal("0.01")),
            )
            for cid, stats in sorted(
                cust_agg.items(),
                key=lambda kv: Decimal(kv[1]["spent"]),  # type: ignore[arg-type]
                reverse=True,
            )[:6]
        ]

        return DashboardResponse(
            period=period,
            total_revenue=total_revenue.quantize(Decimal("0.01")),
            paid_revenue=paid_revenue.quantize(Decimal("0.01")),
            pending_revenue=pending_revenue,
            orders_count=orders_count,
            cancelled_orders_count=cancelled_count,
            total_pieces=total_pieces,
            average_ticket=average_ticket,
            active_customers_count=self.customer_repo.count_active(db),
            active_garments_count=self.garment_repo.count_active(db),
            daily_revenue=daily_points,
            top_garments=top_garments,
            top_customers=top_customers,
            recent_orders=[OrderSummaryRead.model_validate(o) for o in all_orders[:10]],
        )

    @staticmethod
    def _resolve_start_datetime(now_local: datetime, period: DashboardPeriod) -> datetime | None:
        if period == "today":
            start_local = now_local.replace(hour=0, minute=0, second=0, microsecond=0)
            return start_local.astimezone(UTC)
        if period == "7d":
            start_local = (now_local - timedelta(days=6)).replace(
                hour=0, minute=0, second=0, microsecond=0
            )
            return start_local.astimezone(UTC)
        if period == "30d":
            start_local = (now_local - timedelta(days=29)).replace(
                hour=0, minute=0, second=0, microsecond=0
            )
            return start_local.astimezone(UTC)
        if period == "month":
            start_local = now_local.replace(day=1, hour=0, minute=0, second=0, microsecond=0)
            return start_local.astimezone(UTC)
        return None

    @staticmethod
    def _build_daily_series(
        now_local: datetime,
        period: DashboardPeriod,
        daily_map: dict[str, dict[str, Decimal | int]],
    ) -> list[DailyRevenuePoint]:
        today = now_local.date()
        if period == "today":
            days = [today]
        elif period == "7d":
            days = [today - timedelta(days=i) for i in range(6, -1, -1)]
        elif period == "30d":
            days = [today - timedelta(days=i) for i in range(29, -1, -1)]
        elif period == "month":
            first_day = today.replace(day=1)
            span = (today - first_day).days
            days = [first_day + timedelta(days=i) for i in range(span + 1)]
        else:
            sorted_dates = sorted(daily_map.keys())
            if not sorted_dates:
                days = [today - timedelta(days=i) for i in range(6, -1, -1)]
            else:
                return [
                    DailyRevenuePoint(
                        date=d,
                        label=f"{d[8:10]}/{d[5:7]}",
                        revenue=Decimal(daily_map[d]["revenue"]).quantize(Decimal("0.01")),
                        orders_count=int(daily_map[d]["orders_count"]),
                        pieces_count=int(daily_map[d]["pieces_count"]),
                    )
                    for d in sorted_dates
                ]

        result: list[DailyRevenuePoint] = []
        for day in days:
            iso = day.isoformat()
            stats = daily_map.get(iso)
            result.append(
                DailyRevenuePoint(
                    date=iso,
                    label=day.strftime("%d/%m"),
                    revenue=Decimal(stats["revenue"]).quantize(Decimal("0.01"))
                    if stats
                    else Decimal("0.00"),
                    orders_count=int(stats["orders_count"]) if stats else 0,
                    pieces_count=int(stats["pieces_count"]) if stats else 0,
                )
            )
        return result
