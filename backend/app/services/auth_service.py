from typing import Optional, Tuple
from datetime import datetime, timedelta
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, delete, and_

from app.core.config import settings
from app.core.security import (
    generate_otp,
    hash_otp,
    verify_otp,
    create_access_token,
    create_refresh_token,
    hash_token,
    generate_device_key,
)
from app.models.user import User
from app.models.device import Device
from app.models.otp_request import OtpRequest
from app.models.auth_session import AuthSession
from app.services.user_service import UserService
from app.integrations.sms_gateway import SmsGateway

_OTP_TTL_MINUTES = 5
_OTP_MAX_ATTEMPTS = 3


class AuthService:
    def __init__(self, db: AsyncSession):
        self.db = db
        self.user_service = UserService(db)
        self.sms_gateway = SmsGateway()

    async def request_otp(
        self,
        phone_number: str,
        country_code: str = "+27",
    ) -> bool:
        # Expire any existing unused OTPs for this number first
        await self.db.execute(
            delete(OtpRequest).where(
                and_(
                    OtpRequest.phone_number == phone_number,
                    OtpRequest.verified_at.is_(None),
                )
            )
        )

        otp = generate_otp(6)
        otp_hash = hash_otp(otp)
        expires_at = datetime.utcnow() + timedelta(minutes=_OTP_TTL_MINUTES)

        otp_record = OtpRequest(
            phone_number=phone_number,
            otp_hash=otp_hash,
            purpose="login",
            attempts=0,
            max_attempts=_OTP_MAX_ATTEMPTS,
            expires_at=expires_at,
        )
        self.db.add(otp_record)
        await self.db.flush()

        full_number = f"{country_code}{phone_number}"
        message = (
            f"Your Guardian verification code is: {otp}. "
            f"Valid for {_OTP_TTL_MINUTES} minutes. Do not share this code."
        )

        success = await self.sms_gateway.send_sms(to=full_number, message=message)
        return success

    async def verify_otp(
        self,
        phone_number: str,
        country_code: str,
        otp: str,
        device_id: str,
        device_name: Optional[str],
        platform: str,
        fcm_token: Optional[str] = None,
    ) -> Tuple[User, str, str, bool]:
        # Fetch the most recent valid, unverified OTP record
        result = await self.db.execute(
            select(OtpRequest)
            .where(
                and_(
                    OtpRequest.phone_number == phone_number,
                    OtpRequest.purpose == "login",
                    OtpRequest.verified_at.is_(None),
                    OtpRequest.expires_at > datetime.utcnow(),
                )
            )
            .order_by(OtpRequest.created_at.desc())
            .limit(1)
        )
        otp_record = result.scalar_one_or_none()

        if otp_record is None:
            raise ValueError("OTP not found or expired")

        # Increment attempt counter before checking to prevent timing attacks
        otp_record.attempts += 1
        await self.db.flush()

        if otp_record.attempts > otp_record.max_attempts:
            raise ValueError("Too many incorrect attempts. Request a new OTP.")

        if not verify_otp(otp, otp_record.otp_hash):
            raise ValueError("Invalid OTP")

        # Mark as verified
        otp_record.verified_at = datetime.utcnow()
        await self.db.flush()

        # Get or create user
        user = await self.user_service.get_by_phone(phone_number, country_code)
        is_new_user = False

        if not user:
            user = await self.user_service.create(
                phone_number=phone_number,
                country_code=country_code,
            )
            is_new_user = True

        # Mark user as verified on first successful OTP
        if not user.is_verified:
            user.is_verified = True

        # Register/update device
        device = await self._register_device(
            user_id=str(user.id),
            device_id=device_id,
            device_name=device_name,
            platform=platform,
            fcm_token=fcm_token,
        )

        # Generate tokens
        access_token = create_access_token(subject=str(user.id))
        refresh_token = create_refresh_token(subject=str(user.id))

        # Persist the session so logout can invalidate it
        session = AuthSession(
            user_id=user.id,
            device_id=device.id,
            refresh_token_hash=hash_token(refresh_token),
            expires_at=datetime.utcnow() + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS),
        )
        self.db.add(session)

        await self.user_service.update_last_seen(str(user.id))
        await self.db.flush()

        return user, access_token, refresh_token, is_new_user

    async def refresh_tokens(
        self,
        user_id: str,
        old_refresh_token: str,
    ) -> Tuple[str, str]:
        token_hash = hash_token(old_refresh_token)

        # Verify session exists and has not been revoked
        result = await self.db.execute(
            select(AuthSession).where(
                and_(
                    AuthSession.user_id == UUID(user_id),
                    AuthSession.refresh_token_hash == token_hash,
                    AuthSession.revoked_at.is_(None),
                    AuthSession.expires_at > datetime.utcnow(),
                )
            )
        )
        session = result.scalar_one_or_none()

        if session is None:
            raise ValueError("Invalid or revoked refresh token")

        # Rotate: revoke old session, issue new tokens + new session
        session.revoked_at = datetime.utcnow()

        access_token = create_access_token(subject=user_id)
        refresh_token = create_refresh_token(subject=user_id)

        new_session = AuthSession(
            user_id=UUID(user_id),
            device_id=session.device_id,
            refresh_token_hash=hash_token(refresh_token),
            expires_at=datetime.utcnow() + timedelta(days=settings.REFRESH_TOKEN_EXPIRE_DAYS),
        )
        self.db.add(new_session)
        await self.db.flush()

        return access_token, refresh_token

    async def logout(self, user_id: str, refresh_token: str) -> bool:
        token_hash = hash_token(refresh_token)
        result = await self.db.execute(
            select(AuthSession).where(
                and_(
                    AuthSession.user_id == UUID(user_id),
                    AuthSession.refresh_token_hash == token_hash,
                    AuthSession.revoked_at.is_(None),
                )
            )
        )
        session = result.scalar_one_or_none()

        if session:
            session.revoked_at = datetime.utcnow()
            await self.db.flush()

        return True

    async def _register_device(
        self,
        user_id: str,
        device_id: str,
        device_name: Optional[str],
        platform: str,
        fcm_token: Optional[str] = None,
    ) -> Device:
        result = await self.db.execute(
            select(Device).where(
                and_(
                    Device.user_id == UUID(user_id),
                    Device.device_id == device_id,
                )
            )
        )
        device = result.scalar_one_or_none()

        if device:
            device.fcm_token = fcm_token
            device.last_active_at = datetime.utcnow()
        else:
            device_key = generate_device_key()
            device = Device(
                user_id=UUID(user_id),
                device_id=device_id,
                device_name=device_name,
                platform=platform,
                fcm_token=fcm_token,
                device_key_hash=hash_token(device_key),
                is_primary=True,
            )
            self.db.add(device)

        await self.db.flush()
        return device
