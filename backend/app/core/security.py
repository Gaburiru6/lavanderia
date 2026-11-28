"""Password hashing (Argon2id), JWT tokens, and login rate limiting."""

from collections import defaultdict, deque
from datetime import UTC, datetime, timedelta
from threading import Lock
import time

from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerifyMismatchError
import jwt

from app.core.config import get_settings
from app.core.exceptions import UnauthorizedError

JWT_ALGORITHM = "HS256"

_password_hasher = PasswordHasher()


def hash_password(plain_password: str) -> str:
    """Hash a plaintext password using Argon2id."""
    return _password_hasher.hash(plain_password)


def verify_password(plain_password: str, password_hash: str) -> bool:
    """Constant-time verification against Argon2id hash."""
    try:
        return _password_hasher.verify(password_hash, plain_password)
    except (VerifyMismatchError, InvalidHashError):
        return False


def create_access_token(*, user_id: int, username: str, role: str) -> tuple[str, int]:
    """Issue a signed JWT access token and return (token, expires_in_seconds)."""
    settings = get_settings()
    now = datetime.now(UTC)
    expires_delta = timedelta(minutes=settings.access_token_expire_minutes)
    exp = now + expires_delta
    payload = {
        "sub": str(user_id),
        "username": username,
        "role": role,
        "type": "access",
        "iat": int(now.timestamp()),
        "exp": int(exp.timestamp()),
    }
    token = jwt.encode(payload, settings.get_jwt_secret(), algorithm=JWT_ALGORITHM)
    return token, int(expires_delta.total_seconds())


def create_refresh_token(*, user_id: int) -> str:
    """Issue a signed JWT refresh token."""
    settings = get_settings()
    now = datetime.now(UTC)
    exp = now + timedelta(days=settings.refresh_token_expire_days)
    payload = {
        "sub": str(user_id),
        "type": "refresh",
        "iat": int(now.timestamp()),
        "exp": int(exp.timestamp()),
    }
    return jwt.encode(payload, settings.get_jwt_secret(), algorithm=JWT_ALGORITHM)


def decode_token(token: str, *, expected_type: str) -> dict:
    """Decode and validate JWT signature, expiration, and token type."""
    settings = get_settings()
    try:
        payload = jwt.decode(
            token,
            settings.get_jwt_secret(),
            algorithms=[JWT_ALGORITHM],
        )
    except jwt.ExpiredSignatureError as exc:
        raise UnauthorizedError("Sessão expirada. Faça login novamente.") from exc
    except jwt.InvalidTokenError as exc:
        raise UnauthorizedError("Token de autenticação inválido.") from exc

    if payload.get("type") != expected_type or not payload.get("sub"):
        raise UnauthorizedError("Token incompatível ou inválido.")
    return payload


class LoginRateLimiter:
    """Thread-safe sliding window rate limiter for failed login attempts."""

    def __init__(self) -> None:
        self._failures: dict[str, deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def _prune(self, key: str, now: float, window_seconds: int) -> deque[float]:
        queue = self._failures[key]
        cutoff = now - window_seconds
        while queue and queue[0] < cutoff:
            queue.popleft()
        return queue

    def check_allowed(self, key: str) -> int | None:
        """Return remaining retry_after seconds if blocked, else None."""
        settings = get_settings()
        now = time.monotonic()
        with self._lock:
            queue = self._prune(key, now, settings.login_window_seconds)
            if len(queue) >= settings.login_max_attempts:
                retry_after = int(settings.login_window_seconds - (now - queue[0]))
                return max(1, retry_after)
        return None

    def record_failure(self, key: str) -> None:
        settings = get_settings()
        now = time.monotonic()
        with self._lock:
            queue = self._prune(key, now, settings.login_window_seconds)
            queue.append(now)

    def reset(self, key: str) -> None:
        with self._lock:
            self._failures.pop(key, None)


login_rate_limiter = LoginRateLimiter()
