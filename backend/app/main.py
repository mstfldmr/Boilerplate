"""
Boilerplate Backend API
FastAPI application with security, logging, and rate limiting
"""

from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.openapi.utils import get_openapi
from fastapi.responses import JSONResponse
from slowapi import _rate_limit_exceeded_handler
from slowapi.errors import RateLimitExceeded

from app.api.deps import rate_limiter
from app.api.v1 import api_router
from app.core.config import settings
from app.core.logging import get_logger, setup_logging
from app.middleware import LoggingMiddleware, RequestIDMiddleware


# OpenAPI tags metadata
tags_metadata = [
    {
        "name": "authentication",
        "description": "User authentication operations including registration, login, and token refresh.",
    },
    {
        "name": "users",
        "description": "User management operations. Admin users can list all users.",
    },
    {
        "name": "knowledge",
        "description": "Knowledge entry CRUD operations. Users can create, read, update, and delete their own knowledge entries.",
    },
]

# Setup logging
setup_logging(log_level=settings.LOG_LEVEL, log_format=settings.LOG_FORMAT)
logger = get_logger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan events."""
    logger.info(
        "application_starting",
        app_name=settings.APP_NAME,
        version=settings.APP_VERSION,
        environment=settings.ENVIRONMENT,
    )
    yield
    logger.info("application_shutdown")


# Create FastAPI app
app = FastAPI(
    title=settings.APP_NAME,
    description="""
## Boilerplate API

A secure REST API for managing data with user authentication.

### Features
- **JWT Authentication**: Secure token-based authentication with access and refresh tokens
- **Knowledge Management**: Create, read, update, and delete knowledge entries
- **User Management**: Register, login, and manage user accounts
- **Rate Limiting**: Protection against abuse with configurable rate limits
- **Search**: Full-text search across knowledge entries

### Authentication
Most endpoints require authentication. Use the `/api/v1/auth/login` endpoint to obtain an access token,
then include it in the `Authorization` header as `Bearer <token>`.
    """,
    version=settings.APP_VERSION,
    docs_url="/api/docs",
    redoc_url="/api/redoc",
    openapi_url="/api/openapi.json",
    openapi_tags=tags_metadata,
    contact={
        "name": "Your Team",
        "email": "support@example.com",
    },
    license_info={
        "name": "MIT",
        "url": "https://opensource.org/licenses/MIT",
    },
    lifespan=lifespan,
)

# Add rate limiter
app.state.limiter = rate_limiter
app.add_exception_handler(RateLimitExceeded, _rate_limit_exceeded_handler)

# Add custom middleware (order matters - first added is outermost)
app.add_middleware(LoggingMiddleware)
app.add_middleware(RequestIDMiddleware)

# CORS Configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.allowed_origins_list,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"],
    allow_headers=["Content-Type", "Authorization", "Accept", "Origin", "X-Request-ID"],
    expose_headers=["Content-Range", "X-Content-Range", "X-Request-ID"],
    max_age=600,
)

# Include API v1 router
app.include_router(api_router)


def custom_openapi():
    """Generate custom OpenAPI schema with security definitions."""
    if app.openapi_schema:
        return app.openapi_schema

    openapi_schema = get_openapi(
        title=app.title,
        version=app.version,
        description=app.description,
        routes=app.routes,
        tags=tags_metadata,
        contact=app.contact,
        license_info=app.license_info,
    )

    # Add security scheme for JWT Bearer token
    openapi_schema["components"]["securitySchemes"] = {
        "BearerAuth": {
            "type": "http",
            "scheme": "bearer",
            "bearerFormat": "JWT",
            "description": "Enter your JWT access token obtained from /api/v1/auth/login",
        },
        "OAuth2PasswordBearer": {
            "type": "oauth2",
            "flows": {
                "password": {
                    "tokenUrl": "/api/v1/auth/login",
                    "scopes": {},
                }
            },
        },
    }

    # Apply security globally (can be overridden per endpoint)
    openapi_schema["security"] = [{"BearerAuth": []}, {"OAuth2PasswordBearer": []}]

    app.openapi_schema = openapi_schema
    return app.openapi_schema


app.openapi = custom_openapi


# Root endpoint
@app.get("/")
async def root():
    """Root endpoint - API information."""
    return {
        "message": settings.APP_NAME,
        "version": settings.APP_VERSION,
        "status": "online",
        "docs": "/api/docs",
        "api_version": "v1",
        "api_base": "/api/v1",
    }


# Health check endpoint
@app.get("/health")
async def health_check():
    """Health check endpoint for container orchestration."""
    return {
        "status": "healthy",
        "service": settings.APP_NAME,
        "version": settings.APP_VERSION,
    }


# API status endpoint
@app.get("/api/status")
@rate_limiter.limit(f"{settings.RATE_LIMIT_PER_MINUTE}/minute")
async def api_status(request: Request):
    """API status endpoint with rate limiting."""
    return {
        "status": "operational",
        "version": settings.APP_VERSION,
        "environment": settings.ENVIRONMENT,
    }


# Error handlers
@app.exception_handler(404)
async def not_found_handler(request: Request, exc):
    """Handle 404 errors."""
    return JSONResponse(
        status_code=404,
        content={
            "status": "error",
            "message": "Resource not found",
            "path": str(request.url.path),
        },
    )


@app.exception_handler(500)
async def internal_error_handler(request: Request, exc):
    """Handle 500 errors."""
    logger.error("internal_server_error", error=str(exc), path=str(request.url.path))
    return JSONResponse(
        status_code=500,
        content={
            "status": "error",
            "message": "Internal server error",
        },
    )


if __name__ == "__main__":
    import uvicorn

    uvicorn.run(
        "app.main:app",
        host=settings.HOST,
        port=settings.PORT,
        reload=not settings.is_production,
    )
