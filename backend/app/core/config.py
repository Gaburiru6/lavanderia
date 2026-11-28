"""Application configuration via environment variables."""

import os
import secrets
from functools import lru_cache
from pathlib import Path
from typing import Any

from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Centralized settings loaded from environment or .env file."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "Lavanderia API"
    app_version: str = "1.1.0"
    environment: str = "development"
    database_url: str = "sqlite:///./data/lavanderia.db"
    cors_origins: list[str] = ["*"]
    auto_seed_demo: bool = True
    laundry_display_name: str = "Lavanderia AquaClean"
    api_host: str = "0.0.0.0"
    api_port: int = 8000

    # Security & Auth
    secret_key: str = ""
    secret_key_file: str = "./data/.jwt_secret"
    access_token_expire_minutes: int = 720
    refresh_token_expire_days: int = 30
    enable_docs: bool = True
    login_max_attempts: int = 8
    login_window_seconds: int = 300

    # Optional initial admin bootstrap via environment
    initial_admin_name: str = "Administrador"
    initial_admin_username: str = ""
    initial_admin_password: str = ""

    @field_validator("cors_origins", mode="before")
    @classmethod
    def parse_cors_origins(cls, value: Any) -> list[str]:
        if isinstance(value, str):
            stripped = value.strip()
            if not stripped:
                return ["*"]
            if stripped.startswith("["):
                import json

                return list(json.loads(stripped))
            return [origin.strip() for origin in stripped.split(",") if origin.strip()]
        return list(value)

    def ensure_sqlite_directory(self) -> None:
        """Create parent directory if using a file-based SQLite URL."""
        if self.database_url.startswith("sqlite:///"):
            db_path = self.database_url.replace("sqlite:///", "", 1)
            if db_path and db_path != ":memory:":
                Path(db_path).parent.mkdir(parents=True, exist_ok=True)

    def get_jwt_secret(self) -> str:
        """Return configured SECRET_KEY or persist a strong generated secret on disk."""
        configured = self.secret_key.strip()
        if configured:
            return configured

        secret_path = Path(self.secret_key_file)
        if secret_path.exists():
            stored = secret_path.read_text(encoding="utf-8").strip()
            if len(stored) >= 32:
                return stored

        secret_path.parent.mkdir(parents=True, exist_ok=True)
        generated = secrets.token_urlsafe(48)
        secret_path.write_text(generated, encoding="utf-8")
        try:
            os.chmod(secret_path, 0o600)
        except OSError:
            pass
        return generated


@lru_cache
def get_settings() -> Settings:
    return Settings()
