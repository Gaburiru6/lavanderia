"""FastAPI application entrypoint."""

from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.v1.health import router as root_health_router
from app.api.v1.router import api_v1_router
from app.core.config import get_settings
from app.core.database import Base, SessionLocal, engine
from app.services.seed_service import ensure_env_admin, seed_initial_data


@asynccontextmanager
async def lifespan(_app: FastAPI):
    settings = get_settings()
    settings.ensure_sqlite_directory()
    Base.metadata.create_all(bind=engine)
    with SessionLocal() as db:
        ensure_env_admin(db)
        if settings.auto_seed_demo:
            seed_initial_data(db)
    yield


def create_app() -> FastAPI:
    settings = get_settings()
    application = FastAPI(
        title=settings.app_name,
        version=settings.app_version,
        description="API REST protegida por JWT para gestão de lavanderia.",
        docs_url="/docs" if settings.enable_docs else None,
        redoc_url="/redoc" if settings.enable_docs else None,
        openapi_url="/openapi.json" if settings.enable_docs else None,
        lifespan=lifespan,
    )

    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=False if "*" in settings.cors_origins else True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    application.include_router(root_health_router)
    application.include_router(api_v1_router)
    return application


app = create_app()
