"""Knowledge management endpoints."""

from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.deps import get_current_active_user
from app.core.logging import get_logger
from app.db import get_db
from app.models.knowledge import Knowledge
from app.models.user import User
from app.schemas.knowledge import KnowledgeCreate, KnowledgeResponse, KnowledgeUpdate

router = APIRouter()
logger = get_logger(__name__)


@router.get("/", response_model=list[KnowledgeResponse])
async def list_knowledge(
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    category: str | None = None,
) -> list[Knowledge]:
    """Get all knowledge entries for the current user."""
    query = select(Knowledge).where(Knowledge.author_id == current_user.id)

    if category:
        query = query.where(Knowledge.category == category)

    query = query.offset(skip).limit(limit).order_by(Knowledge.created_at.desc())

    result = await db.execute(query)
    return list(result.scalars().all())


@router.get("/search", response_model=list[KnowledgeResponse])
async def search_knowledge(
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
    q: str = Query(..., min_length=1, max_length=200),
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
) -> list[Knowledge]:
    """Search knowledge entries by title or content."""
    search_pattern = f"%{q}%"

    query = (
        select(Knowledge)
        .where(
            Knowledge.author_id == current_user.id,
            or_(
                Knowledge.title.ilike(search_pattern),
                Knowledge.content.ilike(search_pattern),
            ),
        )
        .offset(skip)
        .limit(limit)
        .order_by(Knowledge.created_at.desc())
    )

    result = await db.execute(query)
    return list(result.scalars().all())


@router.get("/{knowledge_id}", response_model=KnowledgeResponse)
async def get_knowledge(
    knowledge_id: int,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
) -> Knowledge:
    """Get a specific knowledge entry by ID."""
    result = await db.execute(
        select(Knowledge).where(
            Knowledge.id == knowledge_id,
            Knowledge.author_id == current_user.id,
        )
    )
    knowledge = result.scalar_one_or_none()

    if not knowledge:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Knowledge entry not found"
        )

    return knowledge


@router.post("/", response_model=KnowledgeResponse, status_code=status.HTTP_201_CREATED)
async def create_knowledge(
    knowledge_data: KnowledgeCreate,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
) -> Knowledge:
    """Create a new knowledge entry."""
    knowledge = Knowledge(
        title=knowledge_data.title,
        content=knowledge_data.content,
        category=knowledge_data.category,
        tags=knowledge_data.tags,
        author_id=current_user.id,
    )

    db.add(knowledge)
    await db.commit()
    await db.refresh(knowledge)

    logger.info(
        "knowledge_created",
        knowledge_id=knowledge.id,
        user_id=current_user.id,
    )

    return knowledge


@router.put("/{knowledge_id}", response_model=KnowledgeResponse)
async def update_knowledge(
    knowledge_id: int,
    knowledge_update: KnowledgeUpdate,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
) -> Knowledge:
    """Update a knowledge entry."""
    result = await db.execute(
        select(Knowledge).where(
            Knowledge.id == knowledge_id,
            Knowledge.author_id == current_user.id,
        )
    )
    knowledge = result.scalar_one_or_none()

    if not knowledge:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Knowledge entry not found"
        )

    update_data = knowledge_update.model_dump(exclude_unset=True)

    for field, value in update_data.items():
        setattr(knowledge, field, value)

    await db.commit()
    await db.refresh(knowledge)

    logger.info(
        "knowledge_updated",
        knowledge_id=knowledge.id,
        user_id=current_user.id,
    )

    return knowledge


@router.delete("/{knowledge_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_knowledge(
    knowledge_id: int,
    db: Annotated[AsyncSession, Depends(get_db)],
    current_user: Annotated[User, Depends(get_current_active_user)],
) -> None:
    """Delete a knowledge entry."""
    result = await db.execute(
        select(Knowledge).where(
            Knowledge.id == knowledge_id,
            Knowledge.author_id == current_user.id,
        )
    )
    knowledge = result.scalar_one_or_none()

    if not knowledge:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Knowledge entry not found"
        )

    await db.delete(knowledge)
    await db.commit()

    logger.info(
        "knowledge_deleted",
        knowledge_id=knowledge_id,
        user_id=current_user.id,
    )
