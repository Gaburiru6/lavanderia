"""User account persistence repository."""

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.models.user import User


class UserRepository:
    """Database access helpers for user accounts."""

    def count_users(self, db: Session) -> int:
        return int(db.scalar(select(func.count(User.id))) or 0)

    def count_active_admins(self, db: Session) -> int:
        stmt = select(func.count(User.id)).where(
            User.is_active.is_(True),
            User.role == "admin",
        )
        return int(db.scalar(stmt) or 0)

    def list_all(self, db: Session) -> list[User]:
        stmt = select(User).order_by(User.role.asc(), User.name.asc())
        return list(db.scalars(stmt).all())

    def get_by_id(self, db: Session, user_id: int) -> User | None:
        return db.get(User, user_id)

    def get_by_username(self, db: Session, username: str) -> User | None:
        stmt = select(User).where(func.lower(User.username) == username.strip().lower())
        return db.scalar(stmt)

    def save(self, db: Session, user: User) -> User:
        db.add(user)
        db.commit()
        db.refresh(user)
        return user

    def delete(self, db: Session, user: User) -> None:
        db.delete(user)
        db.commit()
