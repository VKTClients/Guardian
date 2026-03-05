from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from slowapi import Limiter
from slowapi.util import get_remote_address

from app.core.database import get_db
from app.core.config import settings
from app.core.security import decode_token
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.auth import (
    OtpRequestSchema,
    OtpVerifySchema,
    TokenResponseSchema,
    RefreshTokenSchema,
    UserResponseSchema,
)
from app.services.auth_service import AuthService

router = APIRouter()

_otp_limiter = Limiter(key_func=get_remote_address)


@router.post("/otp/request", status_code=status.HTTP_200_OK)
@_otp_limiter.limit(f"{settings.OTP_RATE_LIMIT_PER_HOUR}/hour")
async def request_otp(
    request: Request,
    data: OtpRequestSchema,
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    success = await auth_service.request_otp(
        phone_number=data.phone_number,
        country_code=data.country_code,
    )
    
    if not success:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to send OTP. Please try again.",
        )
    
    return {"message": "OTP sent successfully", "phone_number": data.phone_number}

@router.post("/otp/verify", response_model=TokenResponseSchema)
async def verify_otp(
    data: OtpVerifySchema,
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    
    try:
        user, access_token, refresh_token, is_new_user = await auth_service.verify_otp(
            phone_number=data.phone_number,
            country_code=data.country_code,
            otp=data.otp,
            device_id=data.device_id,
            device_name=data.device_name,
            platform=data.platform,
            fcm_token=data.fcm_token,
        )
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )
    except Exception:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Verification failed. Please try again.",
        )
    
    return TokenResponseSchema(
        access_token=access_token,
        refresh_token=refresh_token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        user=UserResponseSchema(
            id=str(user.id),
            phone_number=user.phone_number,
            phone_country_code=user.phone_country_code,
            display_name=user.display_name,
            profile_image_url=user.profile_image_url,
            is_verified=user.is_verified,
            created_at=user.created_at.isoformat(),
        ),
    )

@router.post("/refresh", response_model=TokenResponseSchema)
async def refresh_token(
    data: RefreshTokenSchema,
    db: AsyncSession = Depends(get_db),
):
    payload = decode_token(data.refresh_token)
    
    if payload is None or payload.get("type") != "refresh":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token",
        )
    
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token payload",
        )
    
    auth_service = AuthService(db)
    try:
        access_token, new_refresh_token = await auth_service.refresh_tokens(
            user_id=user_id,
            old_refresh_token=data.refresh_token,
        )
    except ValueError as e:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=str(e),
        )
    
    from app.services.user_service import UserService
    user_service = UserService(db)
    user = await user_service.get_by_id(user_id)
    
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found",
        )
    
    return TokenResponseSchema(
        access_token=access_token,
        refresh_token=new_refresh_token,
        token_type="bearer",
        expires_in=settings.ACCESS_TOKEN_EXPIRE_MINUTES * 60,
        user=UserResponseSchema(
            id=str(user.id),
            phone_number=user.phone_number,
            phone_country_code=user.phone_country_code,
            display_name=user.display_name,
            profile_image_url=user.profile_image_url,
            is_verified=user.is_verified,
            created_at=user.created_at.isoformat(),
        ),
    )

@router.post("/logout", status_code=status.HTTP_200_OK)
async def logout(
    data: RefreshTokenSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    auth_service = AuthService(db)
    await auth_service.logout(
        user_id=str(current_user.id),
        refresh_token=data.refresh_token,
    )
    return {"message": "Logged out successfully"}
