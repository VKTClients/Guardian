import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Integer, Text
from sqlalchemy.dialects.postgresql import UUID, INET
from sqlalchemy.orm import relationship

from app.core.database import Base

class User(Base):
    __tablename__ = "users"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    phone_number = Column(String(20), unique=True, nullable=False, index=True)
    phone_country_code = Column(String(5), nullable=False, default="+27")
    display_name = Column(String(100), nullable=True)
    profile_image_url = Column(Text, nullable=True)
    is_verified = Column(Boolean, default=False)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)
    last_seen_at = Column(DateTime(timezone=True), nullable=True)
    
    # Anti-fraud fields
    device_fingerprint_hash = Column(String(64), nullable=True)
    registration_ip = Column(INET, nullable=True)
    fraud_score = Column(Integer, default=0)

    # Relationships
    devices = relationship("Device", back_populates="user", cascade="all, delete-orphan")
    emergency_contacts = relationship("EmergencyContact", back_populates="user", cascade="all, delete-orphan")
    panic_events = relationship("PanicEvent", back_populates="user")
    subscriptions = relationship("Subscription", back_populates="user")
    geofences = relationship("Geofence", back_populates="user", cascade="all, delete-orphan")

    @property
    def full_phone_number(self) -> str:
        return f"{self.phone_country_code}{self.phone_number}"

    def __repr__(self):
        return f"<User {self.id} - {self.full_phone_number}>"
