import uuid
from datetime import datetime, time
from sqlalchemy import Column, String, Boolean, DateTime, Integer, ForeignKey, Enum, Time, ARRAY
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
from geoalchemy2 import Geography
import enum

from app.core.database import Base

class GeofenceType(str, enum.Enum):
    SAFE_ZONE = "safe_zone"
    DANGER_ZONE = "danger_zone"
    CUSTOM = "custom"

class GeofenceAction(str, enum.Enum):
    NOTIFY = "notify"
    ALERT = "alert"
    PANIC = "panic"

class Geofence(Base):
    __tablename__ = "geofences"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    name = Column(String(100), nullable=False)
    
    # Geometry
    center_latitude = Column(String(20), nullable=False)
    center_longitude = Column(String(20), nullable=False)
    radius_meters = Column(Integer, nullable=False)
    boundary = Column(Geography(geometry_type='POLYGON', srid=4326), nullable=True)
    
    # Configuration
    fence_type = Column(Enum(GeofenceType), nullable=False, default=GeofenceType.CUSTOM)
    trigger_on_enter = Column(Boolean, default=True)
    trigger_on_exit = Column(Boolean, default=False)
    action_type = Column(Enum(GeofenceAction), nullable=False, default=GeofenceAction.NOTIFY)
    
    # Time-based
    active_days = Column(ARRAY(Integer), nullable=True)  # 0=Sun, 1=Mon, etc.
    active_start_time = Column(Time, nullable=True)
    active_end_time = Column(Time, nullable=True)
    
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    user = relationship("User", back_populates="geofences")

    def __repr__(self):
        return f"<Geofence {self.id} - {self.name}>"
