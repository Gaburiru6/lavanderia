"""One-time demo/starter catalog and optional env-admin seeding service."""

from decimal import Decimal

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.security import hash_password
from app.models.customer import Customer
from app.models.garment_type import GarmentType
from app.models.metadata import AppMetadata
from app.models.user import User

SEED_KEY = "initial_seed_done"


def ensure_env_admin(db: Session) -> None:
    """Create initial admin from environment variables if no users exist yet."""
    settings = get_settings()
    username = settings.initial_admin_username.strip().lower()
    password = settings.initial_admin_password
    if not username or not password:
        return

    has_users = db.query(User.id).first() is not None
    if has_users:
        return

    admin = User(
        name=settings.initial_admin_name.strip() or "Administrador",
        username=username,
        password_hash=hash_password(password),
        role="admin",
        is_active=True,
    )
    db.add(admin)
    db.commit()


def seed_initial_data(db: Session) -> None:
    """Populate initial common garment types and sample customer once on first boot."""
    already_seeded = db.get(AppMetadata, SEED_KEY)
    if already_seeded is not None:
        return

    has_garments = db.query(GarmentType.id).first() is not None
    has_customers = db.query(Customer.id).first() is not None

    if not has_garments:
        starter_garments = [
            GarmentType(
                name="Camisa",
                unit_price=Decimal("5.00"),
                category="Social",
                icon_key="shirt",
            ),
            GarmentType(
                name="Camiseta",
                unit_price=Decimal("4.00"),
                category="Dia a dia",
                icon_key="shirt",
            ),
            GarmentType(
                name="Calça Jeans",
                unit_price=Decimal("8.00"),
                category="Dia a dia",
                icon_key="pants",
            ),
            GarmentType(
                name="Calça Social",
                unit_price=Decimal("10.00"),
                category="Social",
                icon_key="pants",
            ),
            GarmentType(
                name="Vestido",
                unit_price=Decimal("18.00"),
                category="Delicadas",
                icon_key="dress",
            ),
            GarmentType(
                name="Terno Completo",
                unit_price=Decimal("28.00"),
                category="Social",
                icon_key="suit",
            ),
            GarmentType(
                name="Lençol",
                unit_price=Decimal("12.00"),
                category="Cama e Banho",
                icon_key="bed",
            ),
            GarmentType(
                name="Edredom Casal",
                unit_price=Decimal("35.00"),
                category="Pesadas",
                icon_key="bed",
            ),
        ]
        db.add_all(starter_garments)

    if not has_customers:
        db.add(
            Customer(
                name="João Silva",
                phone="(11) 99999-0001",
                notes="Cliente exemplo — prefere camisas dobradas",
            )
        )

    db.add(AppMetadata(key=SEED_KEY, value="1"))
    db.commit()
