from typing import Optional
from uuid import UUID
from datetime import datetime
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.models.user import User

class UserService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_by_id(self, user_id: str) -> Optional[User]:
        result = await self.db.execute(
            select(User).where(User.id == UUID(user_id))
        )
        return result.scalar_one_or_none()

    async def get_by_phone(self, phone_number: str, country_code: str = "+27") -> Optional[User]:
        result = await self.db.execute(
            select(User).where(
                User.phone_number == phone_number,
                User.phone_country_code == country_code
            )
        )
        return result.scalar_one_or_none()

    async def create(
        self,
        phone_number: str,
        country_code: str = "+27",
        device_fingerprint: Optional[str] = None,
        registration_ip: Optional[str] = None,
    ) -> User:
        user = User(
            phone_number=phone_number,
            phone_country_code=country_code,
            device_fingerprint_hash=device_fingerprint,
            registration_ip=registration_ip,
            is_verified=True,
        )
        self.db.add(user)
        await self.db.flush()
        return user

    async def update_last_seen(self, user_id: str) -> None:
        result = await self.db.execute(
            select(User).where(User.id == UUID(user_id))
        )
        user = result.scalar_one_or_none()
        if user:
            user.last_seen_at = datetime.utcnow()
            await self.db.flush()

    async def update_profile(
        self,
        user_id: str,
        display_name: Optional[str] = None,
        profile_image_url: Optional[str] = None,
    ) -> Optional[User]:
        result = await self.db.execute(
            select(User).where(User.id == UUID(user_id))
        )
        user = result.scalar_one_or_none()
        if user:
            if display_name is not None:
                user.display_name = display_name
            if profile_image_url is not None:
                user.profile_image_url = profile_image_url
            await self.db.flush()
        return user

    async def deactivate(self, user_id: str) -> bool:
        result = await self.db.execute(
            select(User).where(User.id == UUID(user_id))
        )
        user = result.scalar_one_or_none()
        if user:
            user.is_active = False
            await self.db.flush()
            return True
        return False
