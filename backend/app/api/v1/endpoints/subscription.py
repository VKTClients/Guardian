from datetime import datetime, timedelta
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select
from pydantic import BaseModel
from typing import Optional
from uuid import UUID

from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.models.user import User
from app.models.subscription import Subscription, SubscriptionPlan, SubscriptionStatus

router = APIRouter()

class SubscriptionResponseSchema(BaseModel):
    id: str
    plan_name: str
    status: str
    price_cents: int
    currency: str
    current_period_start: datetime
    current_period_end: datetime
    trial_ends_at: Optional[datetime] = None
    is_active: bool

class SubscriptionCreateSchema(BaseModel):
    plan_id: str
    payment_provider: str = "payfast"

@router.get("/status", response_model=SubscriptionResponseSchema)
async def get_subscription_status(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Subscription)
        .where(Subscription.user_id == current_user.id)
        .order_by(Subscription.created_at.desc())
    )
    subscription = result.scalar_one_or_none()
    
    if not subscription:
        # Create trial subscription
        plan_result = await db.execute(
            select(SubscriptionPlan).where(SubscriptionPlan.is_active == True).limit(1)
        )
        plan = plan_result.scalar_one_or_none()
        
        if not plan:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="No subscription plans available",
            )
        
        now = datetime.utcnow()
        subscription = Subscription(
            user_id=current_user.id,
            plan_id=plan.id,
            status=SubscriptionStatus.TRIAL,
            current_period_start=now,
            current_period_end=now + timedelta(days=7),
            trial_ends_at=now + timedelta(days=7),
        )
        db.add(subscription)
        await db.flush()
    
    # Get plan details
    plan_result = await db.execute(
        select(SubscriptionPlan).where(SubscriptionPlan.id == subscription.plan_id)
    )
    plan = plan_result.scalar_one()
    
    is_active = subscription.status in [SubscriptionStatus.TRIAL, SubscriptionStatus.ACTIVE]
    
    return SubscriptionResponseSchema(
        id=str(subscription.id),
        plan_name=plan.name,
        status=subscription.status.value,
        price_cents=plan.price_cents,
        currency=plan.currency,
        current_period_start=subscription.current_period_start,
        current_period_end=subscription.current_period_end,
        trial_ends_at=subscription.trial_ends_at,
        is_active=is_active,
    )

@router.post("/create", status_code=status.HTTP_201_CREATED)
async def create_subscription(
    data: SubscriptionCreateSchema,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    # Verify plan exists
    plan_result = await db.execute(
        select(SubscriptionPlan).where(SubscriptionPlan.id == UUID(data.plan_id))
    )
    plan = plan_result.scalar_one_or_none()
    
    if not plan:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Plan not found",
        )
    
    # Check for existing subscription
    existing_result = await db.execute(
        select(Subscription).where(
            Subscription.user_id == current_user.id,
            Subscription.status.in_([SubscriptionStatus.ACTIVE, SubscriptionStatus.TRIAL]),
        )
    )
    existing = existing_result.scalar_one_or_none()
    
    if existing:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="Active subscription already exists",
        )
    
    # Create subscription (in production, integrate with payment provider)
    now = datetime.utcnow()
    subscription = Subscription(
        user_id=current_user.id,
        plan_id=plan.id,
        status=SubscriptionStatus.ACTIVE,
        current_period_start=now,
        current_period_end=now + timedelta(days=30),
        payment_provider=data.payment_provider,
    )
    db.add(subscription)
    await db.flush()
    
    return {
        "subscription_id": str(subscription.id),
        "status": "active",
        "message": "Subscription created successfully",
    }

@router.post("/cancel", status_code=status.HTTP_200_OK)
async def cancel_subscription(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Subscription).where(
            Subscription.user_id == current_user.id,
            Subscription.status.in_([SubscriptionStatus.ACTIVE, SubscriptionStatus.TRIAL]),
        )
    )
    subscription = result.scalar_one_or_none()
    
    if not subscription:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active subscription found",
        )
    
    subscription.status = SubscriptionStatus.CANCELLED
    subscription.cancelled_at = datetime.utcnow()
    await db.flush()
    
    return {
        "message": "Subscription cancelled. Access continues until end of billing period.",
        "access_until": subscription.current_period_end.isoformat(),
    }

@router.get("/plans")
async def get_plans(
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(SubscriptionPlan).where(SubscriptionPlan.is_active == True)
    )
    plans = list(result.scalars().all())
    
    return [
        {
            "id": str(p.id),
            "name": p.name,
            "description": p.description,
            "price_cents": p.price_cents,
            "currency": p.currency,
            "billing_period": p.billing_period,
            "max_contacts": p.max_contacts,
            "max_geofences": p.max_geofences,
            "includes_dispatch": p.includes_dispatch,
            "includes_family_circle": p.includes_family_circle,
        }
        for p in plans
    ]
