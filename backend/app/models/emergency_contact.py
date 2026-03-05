import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Integer, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.core.database import Base

class EmergencyContact(Base):
    __tablename__ = "emergency_contacts"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    contact_name = Column(String(100), nullable=False)
    phone_number = Column(String(20), nullable=False)
    phone_country_code = Column(String(5), nullable=False, default="+27")
    relationship = Column(String(50), nullable=True)
    
    # Notification preferences
    notify_via_sms = Column(Boolean, default=True)
    notify_via_whatsapp = Column(Boolean, default=True)
    notify_via_call = Column(Boolean, default=False)
    
    # Priority (1 = highest)
    priority = Column(Integer, default=1)
    is_active = Column(Boolean, default=True)
    
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    user = relationship("User", back_populates="emergency_contacts")

    @property
    def full_phone_number(self) -> str:
        return f"{self.phone_country_code}{self.phone_number}"

    def __repr__(self):
        return f"<EmergencyContact {self.id} - {self.contact_name}>"
