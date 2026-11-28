"""Domain exceptions and uniform HTTP error responses."""

from fastapi import HTTPException, status


class AppError(HTTPException):
    """Base structured HTTP exception."""

    def __init__(
        self,
        status_code: int,
        code: str,
        message: str,
        headers: dict[str, str] | None = None,
    ) -> None:
        super().__init__(
            status_code=status_code,
            detail={"code": code, "message": message},
            headers=headers,
        )


class NotFoundError(AppError):
    """Raised when a requested domain entity does not exist."""

    def __init__(self, entity: str, identifier: int | str) -> None:
        super().__init__(
            status_code=status.HTTP_404_NOT_FOUND,
            code="NOT_FOUND",
            message=f"{entity} ({identifier}) não encontrado.",
        )


class ConflictError(AppError):
    """Raised on duplicate names or invalid uniqueness constraints."""

    def __init__(self, message: str) -> None:
        super().__init__(
            status_code=status.HTTP_409_CONFLICT,
            code="CONFLICT",
            message=message,
        )


class ValidationDomainError(AppError):
    """Raised when business validation fails."""

    def __init__(self, message: str) -> None:
        super().__init__(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            code="VALIDATION_ERROR",
            message=message,
        )


class UnauthorizedError(AppError):
    """Raised on missing, invalid, or expired authentication credentials."""

    def __init__(self, message: str = "Autenticação necessária ou sessão expirada.") -> None:
        super().__init__(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code="UNAUTHORIZED",
            message=message,
            headers={"WWW-Authenticate": "Bearer"},
        )


class ForbiddenError(AppError):
    """Raised when the authenticated user lacks required permissions."""

    def __init__(self, message: str = "Você não tem permissão para executar esta ação.") -> None:
        super().__init__(
            status_code=status.HTTP_403_FORBIDDEN,
            code="FORBIDDEN",
            message=message,
        )


class TooManyRequestsError(AppError):
    """Raised when brute-force protection triggers."""

    def __init__(self, retry_after_seconds: int) -> None:
        super().__init__(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            code="RATE_LIMITED",
            message=f"Muitas tentativas de login. Aguarde {retry_after_seconds}s e tente novamente.",
            headers={"Retry-After": str(retry_after_seconds)},
        )
