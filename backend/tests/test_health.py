"""Tests for health and status endpoints."""

import pytest
from httpx import AsyncClient


@pytest.mark.unit
class TestHealthEndpoints:
    """Test health check endpoints."""

    async def test_root_endpoint(self, client: AsyncClient):
        """Test root endpoint returns API info."""
        response = await client.get("/")

        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "online"
        assert "version" in data
        assert data["api_version"] == "v1"

    async def test_health_check(self, client: AsyncClient):
        """Test health check endpoint."""
        response = await client.get("/health")

        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "healthy"

    async def test_api_status(self, client: AsyncClient):
        """Test API status endpoint."""
        response = await client.get("/api/status")

        assert response.status_code == 200
        data = response.json()
        assert data["status"] == "operational"


@pytest.mark.unit
class TestErrorHandling:
    """Test error handling."""

    async def test_not_found(self, client: AsyncClient):
        """Test 404 error response."""
        response = await client.get("/nonexistent-endpoint")

        assert response.status_code == 404
        data = response.json()
        assert data["status"] == "error"
        assert "path" in data
