from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, Field
from enum import Enum

class PanicTriggerTypeEnum(str, Enum):
    MANUAL = "manual"
    TIMER = "timer"
    GEOFENCE = "geofence"
    SHAKE = "shake"
    VOICE = "voice"

class PanicStatusEnum(str, Enum):
    TRIGGERED = "triggered"
    SMS_SENT = "sms_sent"
    SMS_DELIVERED = "sms_delivered"
    CONTACTS_NOTIFIED = "contacts_notified"
    ACKNOWLEDGED = "acknowledged"
    ESCALATED = "escalated"
    RESOLVED = "resolved"
    FALSE_ALARM = "false_alarm"

class PanicTriggerSchema(BaseModel):
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    accuracy_meters: Optional[float] = None
    altitude_meters: Optional[float] = None
    battery_level: Optional[int] = Field(None, ge=0, le=100)
    network_type: Optional[str] = None
    trigger_type: PanicTriggerTypeEnum = PanicTriggerTypeEnum.MANUAL
    device_id: Optional[str] = None

class PanicSmsInboundSchema(BaseModel):
    from_number: str
    message_body: str
    message_id: Optional[str] = None
    timestamp: Optional[datetime] = None

class PanicResolveSchema(BaseModel):
    notes: Optional[str] = None

class PanicNotificationSchema(BaseModel):
    id: str
    channel: str
    recipient_phone: Optional[str] = None
    status: str
    sent_at: Optional[datetime] = None
    delivered_at: Optional[datetime] = None

    class Config:
        from_attributes = True

class PanicEventResponseSchema(BaseModel):
    id: str
    user_id: str
    latitude: float
    longitude: float
    accuracy_meters: Optional[float] = None
    trigger_type: str
    status: str
    battery_level: Optional[int] = None
    triggered_at: datetime
    acknowledged_at: Optional[datetime] = None
    resolved_at: Optional[datetime] = None
    resolution_notes: Optional[str] = None
    notifications: List[PanicNotificationSchema] = []

    class Config:
        from_attributes = True

class PanicStatusResponseSchema(BaseModel):
    id: str
    status: str
    contacts_notified: int
    total_contacts: int
    sms_delivered: bool
    whatsapp_delivered: bool
    last_update: datetime
