from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from pydantic import BaseModel
from typing import Optional

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.integrations.whatsapp_service import WhatsAppService
from app.services.contact_service import ContactService

router = APIRouter()

class WhatsAppBlastSchema(BaseModel):
    message: Optional[str] = None
    latitude: float
    longitude: float
    include_location: bool = True

class WhatsAppStatusSchema(BaseModel):
    message_id: str

@router.post("/blast", status_code=status.HTTP_200_OK)
async def send_whatsapp_blast(
    data: WhatsAppBlastSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    contact_service = ContactService(db)
    whatsapp_service = WhatsAppService()
    
    # Get contacts with WhatsApp enabled
    contacts = await contact_service.get_active_contacts(str(current_user.id))
    whatsapp_contacts = [c for c in contacts if c.notify_via_whatsapp]
    
    if not whatsapp_contacts:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="No contacts with WhatsApp notifications enabled",
        )
    
    # Build message
    location_url = f"https://maps.google.com/?q={data.latitude},{data.longitude}"
    message = data.message or (
        f"🚨 EMERGENCY ALERT 🚨\n\n"
        f"I need help!\n\n"
        f"📍 My location: {location_url}\n\n"
        f"Please check on me immediately."
    )
    
    # Send to all contacts
    results = []
    for contact in whatsapp_contacts:
        success = await whatsapp_service.send_message(
            to=contact.full_phone_number,
            message=message,
        )
        results.append({
            "contact_id": str(contact.id),
            "contact_name": contact.contact_name,
            "success": success,
        })
        
        # Also send location if enabled
        if data.include_location and success:
            await whatsapp_service.send_location(
                to=contact.full_phone_number,
                latitude=data.latitude,
                longitude=data.longitude,
                name="Emergency Location",
            )
    
    success_count = sum(1 for r in results if r["success"])
    
    return {
        "sent": success_count,
        "total": len(whatsapp_contacts),
        "results": results,
    }

@router.get("/status/{message_id}")
async def get_whatsapp_status(
    message_id: str,
    current_user: User = Depends(get_current_user),
):
    # WhatsApp status would typically come from webhooks
    # This is a placeholder for checking delivery status
    return {
        "message_id": message_id,
        "status": "delivered",
    }

@router.post("/webhook")
async def whatsapp_webhook(
    db: AsyncSession = Depends(get_db),
):
    # Handle incoming WhatsApp webhooks
    # This would process delivery receipts, incoming messages, etc.
    return {"status": "ok"}
