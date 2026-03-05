from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.schemas.contact import (
    ContactCreateSchema,
    ContactUpdateSchema,
    ContactResponseSchema,
    ContactReorderSchema,
)
from app.services.contact_service import ContactService

router = APIRouter()

@router.get("", response_model=List[ContactResponseSchema])
async def get_contacts(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    contacts = await contact_service.get_contacts(str(current_user.id))
    
    return [
        ContactResponseSchema(
            id=str(c.id),
            contact_name=c.contact_name,
            phone_number=c.phone_number,
            phone_country_code=c.phone_country_code,
            relationship=c.relationship,
            notify_via_sms=c.notify_via_sms,
            notify_via_whatsapp=c.notify_via_whatsapp,
            notify_via_call=c.notify_via_call,
            priority=c.priority,
            is_active=c.is_active,
            created_at=c.created_at,
            updated_at=c.updated_at,
        )
        for c in contacts
    ]

@router.post("", response_model=ContactResponseSchema, status_code=status.HTTP_201_CREATED)
async def create_contact(
    data: ContactCreateSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    
    contact = await contact_service.create(
        user_id=str(current_user.id),
        contact_name=data.contact_name,
        phone_number=data.phone_number,
        phone_country_code=data.phone_country_code,
        relationship=data.relationship,
        notify_via_sms=data.notify_via_sms,
        notify_via_whatsapp=data.notify_via_whatsapp,
        notify_via_call=data.notify_via_call,
        priority=data.priority,
    )
    
    return ContactResponseSchema(
        id=str(contact.id),
        contact_name=contact.contact_name,
        phone_number=contact.phone_number,
        phone_country_code=contact.phone_country_code,
        relationship=contact.relationship,
        notify_via_sms=contact.notify_via_sms,
        notify_via_whatsapp=contact.notify_via_whatsapp,
        notify_via_call=contact.notify_via_call,
        priority=contact.priority,
        is_active=contact.is_active,
        created_at=contact.created_at,
        updated_at=contact.updated_at,
    )

@router.get("/{contact_id}", response_model=ContactResponseSchema)
async def get_contact(
    contact_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    contact = await contact_service.get_by_id(contact_id, str(current_user.id))
    
    if not contact:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Contact not found",
        )
    
    return ContactResponseSchema(
        id=str(contact.id),
        contact_name=contact.contact_name,
        phone_number=contact.phone_number,
        phone_country_code=contact.phone_country_code,
        relationship=contact.relationship,
        notify_via_sms=contact.notify_via_sms,
        notify_via_whatsapp=contact.notify_via_whatsapp,
        notify_via_call=contact.notify_via_call,
        priority=contact.priority,
        is_active=contact.is_active,
        created_at=contact.created_at,
        updated_at=contact.updated_at,
    )

@router.patch("/{contact_id}", response_model=ContactResponseSchema)
async def update_contact(
    contact_id: str,
    data: ContactUpdateSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    
    contact = await contact_service.update(
        contact_id=contact_id,
        user_id=str(current_user.id),
        **data.model_dump(exclude_unset=True),
    )
    
    if not contact:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Contact not found",
        )
    
    return ContactResponseSchema(
        id=str(contact.id),
        contact_name=contact.contact_name,
        phone_number=contact.phone_number,
        phone_country_code=contact.phone_country_code,
        relationship=contact.relationship,
        notify_via_sms=contact.notify_via_sms,
        notify_via_whatsapp=contact.notify_via_whatsapp,
        notify_via_call=contact.notify_via_call,
        priority=contact.priority,
        is_active=contact.is_active,
        created_at=contact.created_at,
        updated_at=contact.updated_at,
    )

@router.delete("/{contact_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_contact(
    contact_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    deleted = await contact_service.delete(contact_id, str(current_user.id))
    
    if not deleted:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Contact not found",
        )

@router.post("/reorder", response_model=List[ContactResponseSchema])
async def reorder_contacts(
    data: ContactReorderSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    contacts = await contact_service.reorder(str(current_user.id), data.contact_ids)
    
    return [
        ContactResponseSchema(
            id=str(c.id),
            contact_name=c.contact_name,
            phone_number=c.phone_number,
            phone_country_code=c.phone_country_code,
            relationship=c.relationship,
            notify_via_sms=c.notify_via_sms,
            notify_via_whatsapp=c.notify_via_whatsapp,
            notify_via_call=c.notify_via_call,
            priority=c.priority,
            is_active=c.is_active,
            created_at=c.created_at,
            updated_at=c.updated_at,
        )
        for c in contacts
    ]
