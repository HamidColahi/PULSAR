# ===============================================
# File: backend/general/user/routes/register.py
# Description: Transaction-safe account registration with profile ownership.
# Modified: 2026-12-12 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from uuid import UUID

from fastapi import APIRouter, HTTPException, Depends, status
from pydantic import BaseModel, Field
from passlib.context import CryptContext
from sqlalchemy import func, select, text
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.user.models.profile import Profile
from general.user.models.user import User


router = APIRouter()

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


def hash_password(password: str) -> str:
    return pwd_context.hash(password)


class RegisterRequest(BaseModel):
    email: str = Field(..., min_length=3, max_length=50, example="user@example.com")
    password: str = Field(..., min_length=6, example="strongpassword")
    profile_id: UUID = Field(..., example="00000000-0000-0000-0000-000000000000")


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register_user(
    register_req: RegisterRequest,
    db: AsyncSession = Depends(get_async_session),
):
    """Register an account and its profile membership in one transaction."""
    try:
        # Serialize first-account ownership assignment for this profile.
        profile = await db.scalar(
            select(Profile)
            .where(Profile.profile_id == register_req.profile_id)
            .with_for_update()
        )
        if profile is None:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="The selected profile does not exist.",
            )

        normalized_email = register_req.email.strip().lower()
        existing_user = await db.scalar(
            select(User).where(func.lower(User.c_user_email) == normalized_email)
        )
        if existing_user is not None:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Email already registered.",
            )

        owner_exists = await db.scalar(
            text(
                """
                SELECT EXISTS (
                    SELECT 1
                    FROM pulsar.t_profile_user
                    WHERE profile_id = :profile_id
                      AND c_role_code = 'OWNER'
                      AND c_state = 'active'
                )
                """
            ),
            {"profile_id": str(register_req.profile_id)},
        )

        user = User(
            c_user_email=normalized_email,
            c_user_password=hash_password(register_req.password),
            profile_id=register_req.profile_id,
            c_user_active=True,
        )
        db.add(user)
        await db.flush()

        membership_role = "MEMBER" if owner_exists else "OWNER"
        await db.execute(
            text(
                """
                INSERT INTO pulsar.t_profile_user
                    (profile_id, c_user_id, c_role_code, c_state, c_created_by)
                VALUES
                    (:profile_id, :user_id, :role_code, 'active', :user_id)
                """
            ),
            {
                "profile_id": str(register_req.profile_id),
                "user_id": str(user.c_user_id),
                "role_code": membership_role,
            },
        )

        await db.commit()
        await db.refresh(user)

        return {
            "message": "User registered successfully.",
            "user_id": str(user.c_user_id),
            "profile_id": str(register_req.profile_id),
            "profile_role": membership_role,
        }

    except HTTPException:
        await db.rollback()
        raise
    except IntegrityError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="The account or profile membership conflicts with an existing record.",
        ) from exc
    except SQLAlchemyError as exc:
        await db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Account registration could not be completed.",
        ) from exc
