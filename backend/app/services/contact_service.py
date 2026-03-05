from typing import Optional, List
from uuid import UUID
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, delete

from app.models.emergency_contact import EmergencyContact

class ContactService:
    def __init__(self, db: AsyncSession):
        self.db = db

    async def get_contacts(self, user_id: str) -> List[EmergencyContact]:
        result = await self.db.execute(
            select(EmergencyContact)
            .where(EmergencyContact.user_id == UUID(user_id))
            .order_by(EmergencyContact.priority)
        )
        return list(result.scalars().all())

    async def get_active_contacts(self, user_id: str) -> List[EmergencyContact]:
        result = await self.db.execute(
            select(EmergencyContact)
            .where(
                EmergencyContact.user_id == UUID(user_id),
                EmergencyContact.is_active == True,
            )
            .order_by(EmergencyContact.priority)
        )
        return list(result.scalars().all())

    async def get_by_id(self, contact_id: str, user_id: str) -> Optional[EmergencyContact]:
        result = await self.db.execute(
            select(EmergencyContact).where(
                EmergencyContact.id == UUID(contact_id),
                EmergencyContact.user_id == UUID(user_id),
            )
        )
        return result.scalar_one_or_none()

    async def create(
        self,
        user_id: str,
        contact_name: str,
        phone_number: str,
        phone_country_code: str = "+27",
        relationship: Optional[str] = None,
        notify_via_sms: bool = True,
        notify_via_whatsapp: bool = True,
        notify_via_call: bool = False,
        priority: int = 1,
    ) -> EmergencyContact:
        # Get current max priority
        contacts = await self.get_contacts(user_id)
        if priority == 1 and contacts:
            priority = max(c.priority for c in contacts) + 1

        contact = EmergencyContact(
            user_id=UUID(user_id),
            contact_name=contact_name,
            phone_number=phone_number,
            phone_country_code=phone_country_code,
            relationship=relationship,
            notify_via_sms=notify_via_sms,
            notify_via_whatsapp=notify_via_whatsapp,
            notify_via_call=notify_via_call,
            priority=priority,
        )
        self.db.add(contact)
        await self.db.flush()
        return contact

    async def update(
        self,
        contact_id: str,
        user_id: str,
        **kwargs,
    ) -> Optional[EmergencyContact]:
        contact = await self.get_by_id(contact_id, user_id)
        if not contact:
            return None

        for key, value in kwargs.items():
            if value is not None and hasattr(contact, key):
                setattr(contact, key, value)

        await self.db.flush()
        return contact

    async def delete(self, contact_id: str, user_id: str) -> bool:
        result = await self.db.execute(
            delete(EmergencyContact).where(
                EmergencyContact.id == UUID(contact_id),
                EmergencyContact.user_id == UUID(user_id),
            )
        )
        await self.db.flush()
        return result.rowcount > 0

    async def reorder(self, user_id: str, contact_ids: List[str]) -> List[EmergencyContact]:
        contacts = await self.get_contacts(user_id)
        contact_map = {str(c.id): c for c in contacts}

        for priority, contact_id in enumerate(contact_ids, start=1):
            if contact_id in contact_map:
                contact_map[contact_id].priority = priority

        await self.db.flush()
        return await self.get_contacts(user_id)
