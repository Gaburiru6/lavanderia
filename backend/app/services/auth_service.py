"""Authentication, JWT session issuance, and user management service."""

from datetime import UTC, datetime

from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.exceptions import (
    ConflictError,
    ForbiddenError,
    NotFoundError,
    TooManyRequestsError,
    UnauthorizedError,
    ValidationDomainError,
)
from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    hash_password,
    login_rate_limiter,
    verify_password,
)
from app.models.user import User
from app.repositories.user_repo import UserRepository
from app.schemas.auth import (
    AuthStatusResponse,
    ChangePasswordRequest,
    LoginRequest,
    SetupAdminRequest,
    TokenResponse,
    UserCreateRequest,
    UserRead,
    UserUpdateRequest,
)


class AuthService:
    """Handles initial admin bootstrap, login, token refresh, and user RBAC."""

    def __init__(self, user_repo: UserRepository | None = None) -> None:
        self.user_repo = user_repo or UserRepository()

    def get_status(self, db: Session) -> AuthStatusResponse:
        settings = get_settings()
        return AuthStatusResponse(
            needs_setup=self.user_repo.count_users(db) == 0,
            app_name=settings.app_name,
            laundry_display_name=settings.laundry_display_name,
        )

    def setup_initial_admin(self, db: Session, payload: SetupAdminRequest) -> TokenResponse:
        if self.user_repo.count_users(db) > 0:
            raise ForbiddenError("O administrador inicial já foi configurado.")

        admin = User(
            name=payload.name,
            username=payload.username,
            password_hash=hash_password(payload.password),
            role="admin",
            is_active=True,
            last_login_at=datetime.now(UTC),
        )
        saved = self.user_repo.save(db, admin)
        return self._issue_tokens(saved)

    def login(self, db: Session, payload: LoginRequest, client_ip: str = "unknown") -> TokenResponse:
        rate_key = f"{client_ip}:{payload.username}"
        retry_after = login_rate_limiter.check_allowed(rate_key)
        if retry_after is not None:
            raise TooManyRequestsError(retry_after)

        user = self.user_repo.get_by_username(db, payload.username)
        if not user or not verify_password(payload.password, user.password_hash):
            login_rate_limiter.record_failure(rate_key)
            raise UnauthorizedError("Usuário ou senha inválidos.")

        if not user.is_active:
            raise ForbiddenError("Esta conta está desativada. Contate o administrador.")

        login_rate_limiter.reset(rate_key)
        user.last_login_at = datetime.now(UTC)
        saved = self.user_repo.save(db, user)
        return self._issue_tokens(saved)

    def refresh(self, db: Session, refresh_token: str) -> TokenResponse:
        payload = decode_token(refresh_token, expected_type="refresh")
        try:
            user_id = int(payload["sub"])
        except (TypeError, ValueError) as exc:
            raise UnauthorizedError("Token de atualização inválido.") from exc

        user = self.user_repo.get_by_id(db, user_id)
        if not user or not user.is_active:
            raise UnauthorizedError("Usuário inativo ou não encontrado.")

        return self._issue_tokens(user)

    def change_password(
        self,
        db: Session,
        current_user: User,
        payload: ChangePasswordRequest,
    ) -> None:
        if not verify_password(payload.current_password, current_user.password_hash):
            raise ValidationDomainError("A senha atual informada está incorreta.")
        current_user.password_hash = hash_password(payload.new_password)
        self.user_repo.save(db, current_user)

    def list_users(self, db: Session) -> list[UserRead]:
        return [UserRead.model_validate(u) for u in self.user_repo.list_all(db)]

    def create_user(self, db: Session, payload: UserCreateRequest) -> UserRead:
        if self.user_repo.get_by_username(db, payload.username):
            raise ConflictError(f"O usuário '{payload.username}' já está em uso.")

        user = User(
            name=payload.name,
            username=payload.username,
            password_hash=hash_password(payload.password),
            role=payload.role,
            is_active=True,
        )
        saved = self.user_repo.save(db, user)
        return UserRead.model_validate(saved)

    def update_user(
        self,
        db: Session,
        user_id: int,
        payload: UserUpdateRequest,
        acting_user: User,
    ) -> UserRead:
        target = self.user_repo.get_by_id(db, user_id)
        if not target:
            raise NotFoundError("Usuário", user_id)

        if target.id == acting_user.id:
            if payload.is_active is False:
                raise ValidationDomainError("Você não pode desativar a sua própria conta.")
            if payload.role is not None and payload.role != "admin":
                raise ValidationDomainError("Você não pode remover seu próprio perfil de administrador.")

        if payload.name is not None:
            cleaned = payload.name.strip()
            if len(cleaned) < 2:
                raise ValidationDomainError("Nome deve ter ao menos 2 caracteres.")
            target.name = cleaned
        if payload.role is not None:
            if target.role == "admin" and payload.role != "admin" and self.user_repo.count_active_admins(db) <= 1:
                raise ValidationDomainError("Deve permanecer pelo menos um administrador ativo.")
            target.role = payload.role
        if payload.is_active is not None:
            if (
                target.role == "admin"
                and not payload.is_active
                and target.is_active
                and self.user_repo.count_active_admins(db) <= 1
            ):
                raise ValidationDomainError("Deve permanecer pelo menos um administrador ativo.")
            target.is_active = payload.is_active
        if payload.new_password is not None:
            target.password_hash = hash_password(payload.new_password)

        saved = self.user_repo.save(db, target)
        return UserRead.model_validate(saved)

    def delete_user(self, db: Session, user_id: int, acting_user: User) -> None:
        target = self.user_repo.get_by_id(db, user_id)
        if not target:
            raise NotFoundError("Usuário", user_id)
        if target.id == acting_user.id:
            raise ValidationDomainError("Você não pode excluir a sua própria conta.")
        if target.role == "admin" and target.is_active and self.user_repo.count_active_admins(db) <= 1:
            raise ValidationDomainError("Não é possível excluir o único administrador ativo.")
        self.user_repo.delete(db, target)

    @staticmethod
    def _issue_tokens(user: User) -> TokenResponse:
        access_token, expires_in = create_access_token(
            user_id=user.id,
            username=user.username,
            role=user.role,
        )
        refresh_token = create_refresh_token(user_id=user.id)
        return TokenResponse(
            access_token=access_token,
            refresh_token=refresh_token,
            expires_in=expires_in,
            user=UserRead.model_validate(user),
        )
