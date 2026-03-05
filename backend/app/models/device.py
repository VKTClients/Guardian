import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Text, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship

from app.core.database import Base

class Device(Base):
    __tablename__ = "devices"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    device_id = Column(String(255), nullable=False)
    device_name = Column(String(100), nullable=True)
    platform = Column(String(20), nullable=False)  # 'android', 'ios'
    os_version = Column(String(20), nullable=True)
    app_version = Column(String(20), nullable=True)
    fcm_token = Column(Text, nullable=True)
    apns_token = Column(Text, nullable=True)
    
    # Security
    device_key_hash = Column(String(64), nullable=False)
    is_primary = Column(Boolean, default=False)
    is_trusted = Column(Boolean, default=True)
    
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    last_active_at = Column(DateTime(timezone=True), default=datetime.utcnow)

    # Relationships
    user = relationship("User", back_populates="devices")

    def __repr__(self):
        return f"<Device {self.id} - {self.device_name}>"
