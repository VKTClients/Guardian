from typing import List, Optional
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException, status, Query
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select

from app.core.database import get_db
from app.core.dependencies import get_current_user, get_optional_user
from app.models.user import User
from app.models.risk_zone import RiskZone, IncidentReport, ZoneSeverity
from app.schemas.zone import (
    RiskZoneResponseSchema,
    IncidentReportCreateSchema,
    IncidentReportResponseSchema,
    HeatmapRequestSchema,
    HeatmapResponseSchema,
    HeatmapPointSchema,
)

router = APIRouter()

@router.get("/risk", response_model=List[RiskZoneResponseSchema])
async def get_risk_zones(
    latitude: Optional[float] = Query(None, ge=-90, le=90),
    longitude: Optional[float] = Query(None, ge=-180, le=180),
    radius_km: float = Query(10, ge=1, le=100),
    db: AsyncSession = Depends(get_db),
    current_user: Optional[User] = Depends(get_optional_user),
):
    # Get active risk zones
    result = await db.execute(
        select(RiskZone).where(RiskZone.is_active == True)
    )
    zones = list(result.scalars().all())
    
    # TODO: Filter by location using PostGIS ST_DWithin
    # For now, return all active zones
    
    return [
        RiskZoneResponseSchema(
            id=str(z.id),
            name=z.name,
            description=z.description,
            boundary=[],  # TODO: Parse GeoJSON from PostGIS
            center_latitude=None,
            center_longitude=None,
            severity=z.severity.value,
            source=z.source.value,
            category=z.category,
            is_time_sensitive=z.is_time_sensitive,
            high_risk_start_hour=z.high_risk_start_hour,
            high_risk_end_hour=z.high_risk_end_hour,
            incident_count=z.incident_count,
            last_incident_at=z.last_incident_at,
        )
        for z in zones
    ]

@router.post("/report", response_model=IncidentReportResponseSchema, status_code=status.HTTP_201_CREATED)
async def report_incident(
    data: IncidentReportCreateSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    incident = IncidentReport(
        user_id=current_user.id,
        latitude=str(data.latitude),
        longitude=str(data.longitude),
        category=data.category,
        severity=ZoneSeverity(data.severity.value),
        description=data.description,
        incident_time=data.incident_time or datetime.utcnow(),
        address=data.address,
    )
    db.add(incident)
    await db.flush()
    
    return IncidentReportResponseSchema(
        id=str(incident.id),
        latitude=float(incident.latitude),
        longitude=float(incident.longitude),
        category=incident.category,
        severity=incident.severity.value,
        description=incident.description,
        incident_time=incident.incident_time,
        reported_at=incident.reported_at,
        is_verified=incident.is_verified,
        verification_count=incident.verification_count,
    )

@router.get("/heatmap", response_model=HeatmapResponseSchema)
async def get_heatmap(
    min_lat: float = Query(..., ge=-90, le=90),
    max_lat: float = Query(..., ge=-90, le=90),
    min_lng: float = Query(..., ge=-180, le=180),
    max_lng: float = Query(..., ge=-180, le=180),
    db: AsyncSession = Depends(get_db),
):
    # TODO: Aggregate incident data into heatmap points
    # For now, return sample data
    
    return HeatmapResponseSchema(
        points=[
            HeatmapPointSchema(
                latitude=-26.2041,
                longitude=28.0473,
                weight=0.8,
            ),
            HeatmapPointSchema(
                latitude=-26.1952,
                longitude=28.0341,
                weight=0.6,
            ),
        ],
        generated_at=datetime.utcnow(),
    )

@router.get("/incidents", response_model=List[IncidentReportResponseSchema])
async def get_incidents(
    latitude: Optional[float] = Query(None, ge=-90, le=90),
    longitude: Optional[float] = Query(None, ge=-180, le=180),
    radius_km: float = Query(5, ge=1, le=50),
    limit: int = Query(50, ge=1, le=100),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(IncidentReport)
        .where(IncidentReport.is_approved == True)
        .order_by(IncidentReport.reported_at.desc())
        .limit(limit)
    )
    incidents = list(result.scalars().all())
    
    return [
        IncidentReportResponseSchema(
            id=str(i.id),
            latitude=float(i.latitude),
            longitude=float(i.longitude),
            category=i.category,
            severity=i.severity.value,
            description=i.description,
            incident_time=i.incident_time,
            reported_at=i.reported_at,
            is_verified=i.is_verified,
            verification_count=i.verification_count,
        )
        for i in incidents
    ]

@router.post("/incidents/{incident_id}/verify", status_code=status.HTTP_200_OK)
async def verify_incident(
    incident_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    from uuid import UUID
    result = await db.execute(
        select(IncidentReport).where(IncidentReport.id == UUID(incident_id))
    )
    incident = result.scalar_one_or_none()
    
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found",
        )
    
    incident.verification_count += 1
    if incident.verification_count >= 3:
        incident.is_verified = True
    
    await db.flush()
    
    return {"verified": True, "verification_count": incident.verification_count}
