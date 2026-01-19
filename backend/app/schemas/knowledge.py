"""Knowledge schemas for request/response validation."""

from datetime import datetime

from pydantic import BaseModel, Field, field_validator

from app.core.security import sanitize_html, sanitize_text


class KnowledgeBase(BaseModel):
    """Base knowledge schema with common fields."""

    title: str = Field(..., min_length=1, max_length=200)
    content: str = Field(..., min_length=1)
    category: str | None = Field(None, max_length=100)
    tags: list[str] = Field(default_factory=list)

    @field_validator("title")
    @classmethod
    def sanitize_title(cls, v: str) -> str:
        """Sanitize title to prevent XSS."""
        return sanitize_text(v)

    @field_validator("content")
    @classmethod
    def sanitize_content(cls, v: str) -> str:
        """Sanitize content allowing safe HTML tags."""
        return sanitize_html(v)

    @field_validator("category")
    @classmethod
    def sanitize_category(cls, v: str | None) -> str | None:
        """Sanitize category to prevent XSS."""
        return sanitize_text(v) if v else None

    @field_validator("tags")
    @classmethod
    def sanitize_tags(cls, v: list[str]) -> list[str]:
        """Sanitize tags to prevent XSS."""
        return [sanitize_text(tag) for tag in v if tag.strip()]


class KnowledgeCreate(KnowledgeBase):
    """Schema for creating a new knowledge entry."""

    pass


class KnowledgeUpdate(BaseModel):
    """Schema for updating a knowledge entry."""

    title: str | None = Field(None, min_length=1, max_length=200)
    content: str | None = Field(None, min_length=1)
    category: str | None = Field(None, max_length=100)
    tags: list[str] | None = None

    @field_validator("title")
    @classmethod
    def sanitize_title(cls, v: str | None) -> str | None:
        """Sanitize title to prevent XSS."""
        return sanitize_text(v) if v else None

    @field_validator("content")
    @classmethod
    def sanitize_content(cls, v: str | None) -> str | None:
        """Sanitize content allowing safe HTML tags."""
        return sanitize_html(v) if v else None

    @field_validator("category")
    @classmethod
    def sanitize_category(cls, v: str | None) -> str | None:
        """Sanitize category to prevent XSS."""
        return sanitize_text(v) if v else None

    @field_validator("tags")
    @classmethod
    def sanitize_tags(cls, v: list[str] | None) -> list[str] | None:
        """Sanitize tags to prevent XSS."""
        return [sanitize_text(tag) for tag in v if tag.strip()] if v else None


class KnowledgeResponse(KnowledgeBase):
    """Schema for knowledge response."""

    id: int
    author_id: int
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True
