"""Tests for security utilities."""

import pytest

from app.core.security import (
    create_access_token,
    create_refresh_token,
    decode_token,
    get_password_hash,
    sanitize_html,
    sanitize_text,
    verify_password,
)


@pytest.mark.unit
class TestPasswordHashing:
    """Test password hashing functions."""

    def test_hash_password(self):
        """Test password hashing creates hash."""
        password = "TestPassword123"
        hashed = get_password_hash(password)

        assert hashed != password
        assert len(hashed) > 0

    def test_verify_password_correct(self):
        """Test verifying correct password."""
        password = "TestPassword123"
        hashed = get_password_hash(password)

        assert verify_password(password, hashed) is True

    def test_verify_password_incorrect(self):
        """Test verifying incorrect password."""
        password = "TestPassword123"
        hashed = get_password_hash(password)

        assert verify_password("WrongPassword", hashed) is False


@pytest.mark.unit
class TestJWTTokens:
    """Test JWT token functions."""

    def test_create_access_token(self):
        """Test creating access token."""
        token = create_access_token(data={"sub": "testuser"})

        assert token is not None
        assert len(token) > 0

    def test_create_refresh_token(self):
        """Test creating refresh token."""
        token = create_refresh_token(data={"sub": "testuser"})

        assert token is not None
        assert len(token) > 0

    def test_decode_access_token(self):
        """Test decoding access token."""
        token = create_access_token(data={"sub": "testuser"})
        payload = decode_token(token)

        assert payload is not None
        assert payload["sub"] == "testuser"
        assert payload["type"] == "access"

    def test_decode_refresh_token(self):
        """Test decoding refresh token."""
        token = create_refresh_token(data={"sub": "testuser"})
        payload = decode_token(token)

        assert payload is not None
        assert payload["sub"] == "testuser"
        assert payload["type"] == "refresh"

    def test_decode_invalid_token(self):
        """Test decoding invalid token returns None."""
        payload = decode_token("invalid-token")

        assert payload is None


@pytest.mark.unit
class TestInputSanitization:
    """Test input sanitization functions."""

    def test_sanitize_html_removes_script(self):
        """Test sanitize_html removes script tags."""
        dangerous = "<p>Hello</p><script>alert('xss')</script>"
        sanitized = sanitize_html(dangerous)

        assert "<script>" not in sanitized
        assert "<p>Hello</p>" in sanitized

    def test_sanitize_html_allows_safe_tags(self):
        """Test sanitize_html allows safe HTML tags."""
        safe = "<p><strong>Bold</strong> and <em>italic</em></p>"
        sanitized = sanitize_html(safe)

        assert "<strong>" in sanitized
        assert "<em>" in sanitized
        assert "<p>" in sanitized

    def test_sanitize_html_removes_onclick(self):
        """Test sanitize_html removes event handlers."""
        dangerous = '<p onclick="evil()">Click me</p>'
        sanitized = sanitize_html(dangerous)

        assert "onclick" not in sanitized

    def test_sanitize_text_removes_all_html(self):
        """Test sanitize_text removes all HTML."""
        html = "<p>Hello <strong>World</strong></p>"
        sanitized = sanitize_text(html)

        assert "<" not in sanitized
        assert ">" not in sanitized
        assert "Hello World" in sanitized

    def test_sanitize_text_handles_script(self):
        """Test sanitize_text removes script content."""
        dangerous = "Hello<script>alert('xss')</script>World"
        sanitized = sanitize_text(dangerous)

        assert "<script>" not in sanitized
        assert "alert" not in sanitized
