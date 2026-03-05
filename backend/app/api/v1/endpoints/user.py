from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from pydantic import BaseModel
from typing import Optional

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.services.user_service import UserService
from app.schemas.auth import UserResponseSchema

router = APIRouter()

class ProfileUpdateSchema(BaseModel):
    display_name: Optional[str] = None
    profile_image_url: Optional[str] = None

class UserSettingsSchema(BaseModel):
    shake_to_panic: bool = True
    geofence_alerts: bool = True
    audio_alerts: bool = False
    countdown_seconds: int = 3
    lock_screen_panic: bool = False

@router.get("/profile", response_model=UserResponseSchema)
async def get_profile(
    current_user: User = Depends(get_current_user),
):
    return UserResponseSchema(
        id=str(current_user.id),
        phone_number=current_user.phone_number,
        phone_country_code=current_user.phone_country_code,
        display_name=current_user.display_name,
        profile_image_url=current_user.profile_image_url,
        is_verified=current_user.is_verified,
        created_at=current_user.created_at.isoformat(),
    )

@router.patch("/profile", response_model=UserResponseSchema)
async def update_profile(
    data: ProfileUpdateSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    user_service = UserService(db)
    
    user = await user_service.update_profile(
        user_id=str(current_user.id),
        display_name=data.display_name,
        profile_image_url=data.profile_image_url,
    )
    
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found",
        )
    
    return UserResponseSchema(
        id=str(user.id),
        phone_number=user.phone_number,
        phone_country_code=user.phone_country_code,
        display_name=user.display_name,
        profile_image_url=user.profile_image_url,
        is_verified=user.is_verified,
        created_at=user.created_at.isoformat(),
    )

@router.get("/settings", response_model=UserSettingsSchema)
async def get_settings(
    current_user: User = Depends(get_current_user),
):
    # In production, fetch from database
    return UserSettingsSchema(
        shake_to_panic=True,
        geofence_alerts=True,
        audio_alerts=False,
        countdown_seconds=3,
        lock_screen_panic=False,
    )

@router.put("/settings", response_model=UserSettingsSchema)
async def update_settings(
    data: UserSettingsSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # In production, save to database
    return data

@router.delete("/account", status_code=status.HTTP_200_OK)
async def delete_account(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    user_service = UserService(db)
    await user_service.deactivate(str(current_user.id))
    
    return {
        "message": "Account deactivated. Your data will be deleted within 30 days.",
    }
