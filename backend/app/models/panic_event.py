import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Integer, Text, ForeignKey, Numeric, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from geoalchemy2 import Geography
import enum

from app.core.database import Base

class PanicStatus(str, enum.Enum):
    TRIGGERED = "triggered"
    SMS_SENT = "sms_sent"
    SMS_DELIVERED = "sms_delivered"
    CONTACTS_NOTIFIED = "contacts_notified"
    ACKNOWLEDGED = "acknowledged"
    ESCALATED = "escalated"
    RESOLVED = "resolved"
    FALSE_ALARM = "false_alarm"

class PanicTriggerType(str, enum.Enum):
    MANUAL = "manual"
    TIMER = "timer"
    GEOFENCE = "geofence"
    SHAKE = "shake"
    VOICE = "voice"

class PanicEvent(Base):
    __tablename__ = "panic_events"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    device_id = Column(UUID(as_uuid=True), ForeignKey("devices.id"), nullable=True)
    
    # Location data
    latitude = Column(Numeric(10, 8), nullable=False)
    longitude = Column(Numeric(11, 8), nullable=False)
    accuracy_meters = Column(Numeric(8, 2), nullable=True)
    altitude_meters = Column(Numeric(8, 2), nullable=True)
    location_timestamp = Column(DateTime(timezone=True), nullable=True)
    
    # PostGIS geometry
    location = Column(Geography(geometry_type='POINT', srid=4326), nullable=True)
    
    # Event metadata
    trigger_type = Column(Enum(PanicTriggerType), nullable=False, default=PanicTriggerType.MANUAL)
    status = Column(Enum(PanicStatus), nullable=False, default=PanicStatus.TRIGGERED)
    battery_level = Column(Integer, nullable=True)
    network_type = Column(String(20), nullable=True)
    
    # Encrypted payload (for SMS-received panics)
    encrypted_payload = Column(Text, nullable=True)
    payload_signature = Column(String(64), nullable=True)
    
    # Timestamps
    triggered_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    acknowledged_at = Column(DateTime(timezone=True), nullable=True)
    resolved_at = Column(DateTime(timezone=True), nullable=True)
    
    # Resolution
    resolution_notes = Column(Text, nullable=True)
    resolved_by = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=True)

    # Relationships
    user = relationship("User", back_populates="panic_events", foreign_keys=[user_id])
    notifications = relationship("PanicNotification", back_populates="panic_event", cascade="all, delete-orphan")

    def __repr__(self):
        return f"<PanicEvent {self.id} - {self.status}>"


class PanicNotification(Base):
    __tablename__ = "panic_notifications"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    panic_event_id = Column(UUID(as_uuid=True), ForeignKey("panic_events.id", ondelete="CASCADE"), nullable=False)
    contact_id = Column(UUID(as_uuid=True), ForeignKey("emergency_contacts.id"), nullable=True)
    
    channel = Column(String(20), nullable=False)  # 'sms', 'whatsapp', 'push', 'call'
    recipient_phone = Column(String(20), nullable=True)
    
    # Delivery tracking
    status = Column(String(20), nullable=False, default="pending")
    external_id = Column(String(100), nullable=True)
    
    sent_at = Column(DateTime(timezone=True), nullable=True)
    delivered_at = Column(DateTime(timezone=True), nullable=True)
    failed_at = Column(DateTime(timezone=True), nullable=True)
    failure_reason = Column(Text, nullable=True)
    
    retry_count = Column(Integer, default=0)
    max_retries = Column(Integer, default=3)

    # Relationships
    panic_event = relationship("PanicEvent", back_populates="notifications")

    def __repr__(self):
        return f"<PanicNotification {self.id} - {self.channel} - {self.status}>"
