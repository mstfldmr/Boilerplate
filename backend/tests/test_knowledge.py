"""Tests for knowledge endpoints."""

import pytest
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.knowledge import Knowledge
from app.models.user import User


@pytest.fixture
async def test_knowledge(db_session: AsyncSession, test_user: User) -> Knowledge:
    """Create a test knowledge entry."""
    knowledge = Knowledge(
        title="Test Knowledge",
        content="Test content for knowledge entry",
        category="Testing",
        tags=["test", "example"],
        author_id=test_user.id,
    )
    db_session.add(knowledge)
    await db_session.commit()
    await db_session.refresh(knowledge)
    return knowledge


@pytest.mark.unit
class TestKnowledgeList:
    """Test knowledge listing."""

    async def test_list_knowledge_empty(
        self, client: AsyncClient, test_user: User, auth_headers: dict
    ):
        """Test listing knowledge when empty."""
        response = await client.get("/api/v1/knowledge/", headers=auth_headers)

        assert response.status_code == 200
        assert response.json() == []

    async def test_list_knowledge_with_entries(
        self,
        client: AsyncClient,
        test_user: User,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test listing knowledge with entries."""
        response = await client.get("/api/v1/knowledge/", headers=auth_headers)

        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert data[0]["title"] == test_knowledge.title

    async def test_list_knowledge_no_auth(self, client: AsyncClient):
        """Test listing knowledge without auth fails."""
        response = await client.get("/api/v1/knowledge/")

        assert response.status_code == 401


@pytest.mark.unit
class TestKnowledgeCreate:
    """Test knowledge creation."""

    async def test_create_knowledge_success(
        self, client: AsyncClient, test_user: User, auth_headers: dict
    ):
        """Test successful knowledge creation."""
        response = await client.post(
            "/api/v1/knowledge/",
            headers=auth_headers,
            json={
                "title": "New Knowledge",
                "content": "Content for new knowledge",
                "category": "General",
                "tags": ["new", "test"],
            },
        )

        assert response.status_code == 201
        data = response.json()
        assert data["title"] == "New Knowledge"
        assert data["author_id"] == test_user.id

    async def test_create_knowledge_minimal(
        self, client: AsyncClient, test_user: User, auth_headers: dict
    ):
        """Test creating knowledge with minimal data."""
        response = await client.post(
            "/api/v1/knowledge/",
            headers=auth_headers,
            json={
                "title": "Minimal",
                "content": "Just content",
            },
        )

        assert response.status_code == 201
        data = response.json()
        assert data["title"] == "Minimal"
        assert data["tags"] == []

    async def test_create_knowledge_xss_prevention(
        self, client: AsyncClient, test_user: User, auth_headers: dict
    ):
        """Test XSS prevention in knowledge creation."""
        response = await client.post(
            "/api/v1/knowledge/",
            headers=auth_headers,
            json={
                "title": "<script>alert('xss')</script>Test",
                "content": "<p>Safe</p><script>bad()</script>",
            },
        )

        assert response.status_code == 201
        data = response.json()
        # Script tags should be stripped
        assert "<script>" not in data["title"]
        assert "<script>" not in data["content"]
        # Safe tags should remain in content
        assert "<p>" in data["content"]

    async def test_create_knowledge_empty_title(
        self, client: AsyncClient, auth_headers: dict
    ):
        """Test creating knowledge with empty title fails."""
        response = await client.post(
            "/api/v1/knowledge/",
            headers=auth_headers,
            json={
                "title": "",
                "content": "Content",
            },
        )

        assert response.status_code == 422


@pytest.mark.unit
class TestKnowledgeGet:
    """Test getting single knowledge entry."""

    async def test_get_knowledge_success(
        self,
        client: AsyncClient,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test getting knowledge by ID."""
        response = await client.get(
            f"/api/v1/knowledge/{test_knowledge.id}",
            headers=auth_headers,
        )

        assert response.status_code == 200
        data = response.json()
        assert data["id"] == test_knowledge.id
        assert data["title"] == test_knowledge.title

    async def test_get_knowledge_not_found(
        self, client: AsyncClient, auth_headers: dict
    ):
        """Test getting nonexistent knowledge returns 404."""
        response = await client.get(
            "/api/v1/knowledge/99999",
            headers=auth_headers,
        )

        assert response.status_code == 404


@pytest.mark.unit
class TestKnowledgeUpdate:
    """Test knowledge updates."""

    async def test_update_knowledge_success(
        self,
        client: AsyncClient,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test successful knowledge update."""
        response = await client.put(
            f"/api/v1/knowledge/{test_knowledge.id}",
            headers=auth_headers,
            json={
                "title": "Updated Title",
            },
        )

        assert response.status_code == 200
        data = response.json()
        assert data["title"] == "Updated Title"
        # Content should remain unchanged
        assert data["content"] == test_knowledge.content

    async def test_update_knowledge_not_found(
        self, client: AsyncClient, auth_headers: dict
    ):
        """Test updating nonexistent knowledge returns 404."""
        response = await client.put(
            "/api/v1/knowledge/99999",
            headers=auth_headers,
            json={"title": "New Title"},
        )

        assert response.status_code == 404


@pytest.mark.unit
class TestKnowledgeDelete:
    """Test knowledge deletion."""

    async def test_delete_knowledge_success(
        self,
        client: AsyncClient,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test successful knowledge deletion."""
        response = await client.delete(
            f"/api/v1/knowledge/{test_knowledge.id}",
            headers=auth_headers,
        )

        assert response.status_code == 204

        # Verify it's deleted
        response = await client.get(
            f"/api/v1/knowledge/{test_knowledge.id}",
            headers=auth_headers,
        )
        assert response.status_code == 404

    async def test_delete_knowledge_not_found(
        self, client: AsyncClient, auth_headers: dict
    ):
        """Test deleting nonexistent knowledge returns 404."""
        response = await client.delete(
            "/api/v1/knowledge/99999",
            headers=auth_headers,
        )

        assert response.status_code == 404


@pytest.mark.unit
class TestKnowledgeSearch:
    """Test knowledge search."""

    async def test_search_knowledge_found(
        self,
        client: AsyncClient,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test search finds matching entries."""
        response = await client.get(
            "/api/v1/knowledge/search",
            headers=auth_headers,
            params={"q": "Test"},
        )

        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert data[0]["id"] == test_knowledge.id

    async def test_search_knowledge_not_found(
        self,
        client: AsyncClient,
        auth_headers: dict,
        test_knowledge: Knowledge,
    ):
        """Test search returns empty for no matches."""
        response = await client.get(
            "/api/v1/knowledge/search",
            headers=auth_headers,
            params={"q": "nonexistent"},
        )

        assert response.status_code == 200
        assert response.json() == []
