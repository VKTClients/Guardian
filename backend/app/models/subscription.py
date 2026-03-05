import uuid
from datetime import datetime
from sqlalchemy import Column, String, Boolean, DateTime, Integer, ForeignKey, Enum
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import relationship
import enum

from app.core.database import Base

class SubscriptionStatus(str, enum.Enum):
    TRIAL = "trial"
    ACTIVE = "active"
    PAST_DUE = "past_due"
    CANCELLED = "cancelled"
    EXPIRED = "expired"

class SubscriptionPlan(Base):
    __tablename__ = "subscription_plans"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    name = Column(String(100), nullable=False)
    description = Column(String(500), nullable=True)
    price_cents = Column(Integer, nullable=False)  # R29 = 2900 cents
    currency = Column(String(3), nullable=False, default="ZAR")
    billing_period = Column(String(20), nullable=False)  # 'monthly', 'yearly'
    
    # Features
    max_contacts = Column(Integer, default=5)
    max_geofences = Column(Integer, default=3)
    includes_dispatch = Column(Boolean, default=False)
    includes_family_circle = Column(Boolean, default=False)
    
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)

    def __repr__(self):
        return f"<SubscriptionPlan {self.id} - {self.name}>"


class Subscription(Base):
    __tablename__ = "subscriptions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    plan_id = Column(UUID(as_uuid=True), ForeignKey("subscription_plans.id"), nullable=False)
    
    status = Column(Enum(SubscriptionStatus), nullable=False, default=SubscriptionStatus.TRIAL)
    
    # Billing
    current_period_start = Column(DateTime(timezone=True), nullable=False)
    current_period_end = Column(DateTime(timezone=True), nullable=False)
    
    # External payment provider
    external_subscription_id = Column(String(100), nullable=True)
    payment_provider = Column(String(50), nullable=True)  # 'payfast', 'stripe', 'paystack'
    
    # Trial
    trial_ends_at = Column(DateTime(timezone=True), nullable=True)
    
    cancelled_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    updated_at = Column(DateTime(timezone=True), default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relationships
    user = relationship("User", back_populates="subscriptions")
    plan = relationship("SubscriptionPlan")

    def __repr__(self):
        return f"<Subscription {self.id} - {self.status}>"


class SpotFeeTransaction(Base):
    __tablename__ = "spot_fee_transactions"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    panic_event_id = Column(UUID(as_uuid=True), ForeignKey("panic_events.id"), nullable=True)
    
    amount_cents = Column(Integer, nullable=False)
    currency = Column(String(3), nullable=False, default="ZAR")
    
    # Service details
    service_type = Column(String(50), nullable=False)  # 'dispatch', 'escort', 'patrol'
    provider_name = Column(String(100), nullable=True)
    
    # Payment
    payment_status = Column(String(20), nullable=False, default="pending")
    payment_provider = Column(String(50), nullable=True)
    external_transaction_id = Column(String(100), nullable=True)
    
    created_at = Column(DateTime(timezone=True), default=datetime.utcnow)
    paid_at = Column(DateTime(timezone=True), nullable=True)

    def __repr__(self):
        return f"<SpotFeeTransaction {self.id} - {self.service_type}>"
