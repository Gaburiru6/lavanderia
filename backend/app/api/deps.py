"""FastAPI dependencies for database sessions and JWT authentication."""

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.orm import Session

from app.core.database import get_db
from app.core.exceptions import ForbiddenError, UnauthorizedError
from app.core.security import decode_token
from app.models.user import User

_bearer_scheme = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(_bearer_scheme),
    db: Session = Depends(get_db),
) -> User:
    """Validate Bearer JWT access token and return the active user."""
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise UnauthorizedError("Autenticação obrigatória. Envie um token Bearer válido.")

    payload = decode_token(credentials.credentials, expected_type="access")
    try:
        user_id = int(payload["sub"])
    except (TypeError, ValueError) as exc:
        raise UnauthorizedError("Token de autenticação inválido.") from exc

    user = db.get(User, user_id)
    if not user or not user.is_active:
        raise UnauthorizedError("Usuário inativo ou não encontrado.")

    return user


def require_admin(current_user: User = Depends(get_current_user)) -> User:
    """Ensure the authenticated user has admin role."""
    if current_user.role != "admin":
        raise ForbiddenError("Acesso restrito ao administrador.")
    return current_user


__all__ = ["get_current_user", "get_db", "require_admin"]
