from typing import List
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.twilio_security import verify_twilio_signature
from app.models.user import User
from app.models.panic_event import PanicEvent, PanicTriggerType
from app.schemas.panic import (
    PanicTriggerSchema,
    PanicSmsInboundSchema,
    PanicResolveSchema,
    PanicEventResponseSchema,
    PanicNotificationSchema,
    PanicStatusResponseSchema,
)
from app.services.panic_service import PanicService

router = APIRouter()


async def _build_response(
    panic_event: PanicEvent,
    panic_service: PanicService,
) -> PanicEventResponseSchema:
    notifications = await panic_service.get_notifications_for_event(str(panic_event.id))
    return PanicEventResponseSchema(
        id=str(panic_event.id),
        user_id=str(panic_event.user_id),
        latitude=float(panic_event.latitude),
        longitude=float(panic_event.longitude),
        accuracy_meters=float(panic_event.accuracy_meters) if panic_event.accuracy_meters else None,
        trigger_type=panic_event.trigger_type.value,
        status=panic_event.status.value,
        battery_level=panic_event.battery_level,
        triggered_at=panic_event.triggered_at,
        acknowledged_at=panic_event.acknowledged_at,
        resolved_at=panic_event.resolved_at,
        resolution_notes=panic_event.resolution_notes,
        notifications=[
            PanicNotificationSchema(
                id=str(n.id),
                channel=n.channel,
                recipient_phone=n.recipient_phone,
                status=n.status,
                sent_at=n.sent_at,
                delivered_at=n.delivered_at,
            )
            for n in notifications
        ],
    )


@router.post("/trigger", response_model=PanicEventResponseSchema, status_code=status.HTTP_201_CREATED)
async def trigger_panic(
    data: PanicTriggerSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    panic_service = PanicService(db)

    active_panic = await panic_service.get_active_panic(str(current_user.id))
    if active_panic:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="An active panic already exists. Resolve it first.",
        )

    panic_event = await panic_service.trigger_panic(
        user_id=str(current_user.id),
        latitude=data.latitude,
        longitude=data.longitude,
        accuracy_meters=data.accuracy_meters,
        altitude_meters=data.altitude_meters,
        battery_level=data.battery_level,
        network_type=data.network_type,
        trigger_type=PanicTriggerType(data.trigger_type.value),
        device_id=data.device_id,
    )

    return await _build_response(panic_event, panic_service)

@router.post("/sms-inbound", status_code=status.HTTP_200_OK)
async def handle_sms_inbound(
    data: PanicSmsInboundSchema,
    db: AsyncSession = Depends(get_db),
    _: None = Depends(verify_twilio_signature),
):
    panic_service = PanicService(db)
    
    # Process SMS panic (from gateway webhook)
    panic_event = await panic_service.process_sms_panic(
        from_number=data.from_number,
        message_body=data.message_body,
    )
    
    if panic_event:
        return {"status": "processed", "panic_id": str(panic_event.id)}
    
    return {"status": "ignored"}

@router.get("/status/{panic_id}", response_model=PanicStatusResponseSchema)
async def get_panic_status(
    panic_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    panic_service = PanicService(db)
    status_data = await panic_service.get_panic_status(
        panic_id=panic_id,
        user_id=str(current_user.id),
    )
    
    if not status_data:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Panic event not found",
        )
    
    return PanicStatusResponseSchema(**status_data)

@router.post("/resolve/{panic_id}", response_model=PanicEventResponseSchema)
async def resolve_panic(
    panic_id: str,
    data: PanicResolveSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    panic_service = PanicService(db)
    
    panic_event = await panic_service.resolve_panic(
        panic_id=panic_id,
        user_id=str(current_user.id),
        notes=data.notes,
    )
    
    if not panic_event:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Panic event not found or already resolved",
        )

    return await _build_response(panic_event, panic_service)

@router.get("/history", response_model=List[PanicEventResponseSchema])
async def get_panic_history(
    limit: int = 20,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    panic_service = PanicService(db)
    events = await panic_service.get_panic_history(str(current_user.id), limit)
    
    return [
        await _build_response(e, panic_service)
        for e in events
    ]

@router.get("/active", response_model=PanicEventResponseSchema)
async def get_active_panic(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    panic_service = PanicService(db)
    panic_event = await panic_service.get_active_panic(str(current_user.id))
    
    if not panic_event:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active panic",
        )

    return await _build_response(panic_event, panic_service)
