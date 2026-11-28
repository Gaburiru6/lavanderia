"""Authentication and user management Pydantic schemas."""

from datetime import datetime
import re
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator

UserRole = Literal["admin", "operator"]

USERNAME_PATTERN = re.compile(r"^[a-z0-9._-]{3,60}$")


def _validate_username(value: str) -> str:
    cleaned = value.strip().lower()
    if not USERNAME_PATTERN.match(cleaned):
        raise ValueError(
            "Usuário deve ter entre 3 e 60 caracteres (apenas letras, números, '.', '_' ou '-')."
        )
    return cleaned


class AuthStatusResponse(BaseModel):
    needs_setup: bool
    app_name: str
    laundry_display_name: str


class SetupAdminRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    username: str = Field(..., min_length=3, max_length=60)
    password: str = Field(..., min_length=6, max_length=128)

    @field_validator("name")
    @classmethod
    def clean_name(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Informe o nome completo.")
        return cleaned

    @field_validator("username")
    @classmethod
    def clean_username(cls, value: str) -> str:
        return _validate_username(value)


class LoginRequest(BaseModel):
    username: str = Field(..., min_length=1, max_length=60)
    password: str = Field(..., min_length=1, max_length=128)

    @field_validator("username")
    @classmethod
    def normalize_username(cls, value: str) -> str:
        return value.strip().lower()


class RefreshRequest(BaseModel):
    refresh_token: str = Field(..., min_length=10)


class ChangePasswordRequest(BaseModel):
    current_password: str = Field(..., min_length=1, max_length=128)
    new_password: str = Field(..., min_length=6, max_length=128)


class UserCreateRequest(BaseModel):
    name: str = Field(..., min_length=2, max_length=120)
    username: str = Field(..., min_length=3, max_length=60)
    password: str = Field(..., min_length=6, max_length=128)
    role: UserRole = "operator"

    @field_validator("name")
    @classmethod
    def clean_name(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) < 2:
            raise ValueError("Nome deve ter ao menos 2 caracteres.")
        return cleaned

    @field_validator("username")
    @classmethod
    def clean_username(cls, value: str) -> str:
        return _validate_username(value)


class UserUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=2, max_length=120)
    role: UserRole | None = None
    is_active: bool | None = None
    new_password: str | None = Field(default=None, min_length=6, max_length=128)


class UserRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    name: str
    username: str
    role: UserRole
    is_active: bool
    last_login_at: datetime | None
    created_at: datetime
    updated_at: datetime


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    user: UserRead
