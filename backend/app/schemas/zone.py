from typing import Optional, List
from datetime import datetime
from pydantic import BaseModel, Field
from enum import Enum

class ZoneSeverityEnum(str, Enum):
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"

class ZoneSourceEnum(str, Enum):
    OFFICIAL = "official"
    USER_REPORTED = "user_reported"
    AGGREGATED = "aggregated"
    PARTNER = "partner"

class RiskZoneResponseSchema(BaseModel):
    id: str
    name: Optional[str] = None
    description: Optional[str] = None
    boundary: List[List[float]]  # GeoJSON coordinates
    center_latitude: Optional[float] = None
    center_longitude: Optional[float] = None
    severity: str
    source: str
    category: Optional[str] = None
    is_time_sensitive: bool
    high_risk_start_hour: Optional[int] = None
    high_risk_end_hour: Optional[int] = None
    incident_count: int
    last_incident_at: Optional[datetime] = None

    class Config:
        from_attributes = True

class IncidentReportCreateSchema(BaseModel):
    latitude: float = Field(..., ge=-90, le=90)
    longitude: float = Field(..., ge=-180, le=180)
    category: str = Field(..., min_length=1, max_length=50)
    severity: ZoneSeverityEnum = ZoneSeverityEnum.MEDIUM
    description: Optional[str] = None
    incident_time: Optional[datetime] = None
    address: Optional[str] = None

class IncidentReportResponseSchema(BaseModel):
    id: str
    latitude: float
    longitude: float
    category: str
    severity: str
    description: Optional[str] = None
    incident_time: Optional[datetime] = None
    reported_at: datetime
    is_verified: bool
    verification_count: int

    class Config:
        from_attributes = True

class HeatmapRequestSchema(BaseModel):
    min_lat: float = Field(..., ge=-90, le=90)
    max_lat: float = Field(..., ge=-90, le=90)
    min_lng: float = Field(..., ge=-180, le=180)
    max_lng: float = Field(..., ge=-180, le=180)

class HeatmapPointSchema(BaseModel):
    latitude: float
    longitude: float
    weight: float

class HeatmapResponseSchema(BaseModel):
    points: List[HeatmapPointSchema]
    generated_at: datetime
