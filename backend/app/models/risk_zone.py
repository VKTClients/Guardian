import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Integer, Text, Enum
from sqlalchemy.dialects.postgresql import UUID
from geoalchemy2 import Geography
import enum

from app.core.database import Base

class ZoneSeverity(str, enum.Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"

class ZoneSource(str, enum.Enum):
    OFFICIAL = "official"
    USER_REPORTED = "user_reported"
    AGGREGATED = "aggregated"
    PARTNER = "partner"

class RiskZone(Base):
    __tablename__ = "risk_zones"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(200), nullable=True)
    description = Column(Text, nullable=True)
    
    # Geometry
    boundary = Column(Geography(geometry_type='GEOMETRY', srid=4326), nullable=False)
    center_point = Column(Geography(geometry_type='POINT', srid=4326), nullable=True)
    
    # Classification
    severity = Column(Enum(ZoneSeverity), nullable=False, default=ZoneSeverity.MEDIUM)
    source = Column(Enum(ZoneSource), nullable=False, default=ZoneSource.OFFICIAL)
    category = Column(String(50), nullable=True)
    
    # Time-based risk
    is_time_sensitive = Column(Boolean, default=False)
    high_risk_start_hour = Column(Integer, nullable=True)
    high_risk_end_hour = Column(Integer, nullable=True)
    
    # Validity
    valid_from = Column(DateTime(timezone=True), default=datetime.utcnow)
    valid_until = Column(DateTime(timezone=True), nullable=True)
    is_active = Column(Boolean, default=True)
    
    # Stats
    incident_count = Column(Integer, default=0)
    last_incident_at = Column(DateTime(timezone=True), nullable=True)
    
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)

    def __repr__(self):
        return f"<RiskZone {self.id} - {self.name}>"


class IncidentReport(Base):
    __tablename__ = "incident_reports"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), nullable=True)
    
    # Location
    latitude = Column(String(20), nullable=False)
    longitude = Column(String(20), nullable=False)
    location = Column(Geography(geometry_type='POINT', srid=4326), nullable=True)
    address = Column(Text, nullable=True)
    
    # Incident details
    category = Column(String(50), nullable=False)
    severity = Column(Enum(ZoneSeverity), nullable=False, default=ZoneSeverity.MEDIUM)
    description = Column(Text, nullable=True)
    
    # Verification
    is_verified = Column(Boolean, default=False)
    verified_by = Column(UUID(as_uuid=True), nullable=True)
    verification_count = Column(Integer, default=0)
    
    # Timestamps
    incident_time = Column(DateTime(timezone=True), nullable=True)
    reported_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    
    # Moderation
    is_approved = Column(Boolean, default=True)
    is_spam = Column(Boolean, default=False)

    def __repr__(self):
        return f"<IncidentReport {self.id} - {self.category}>"
