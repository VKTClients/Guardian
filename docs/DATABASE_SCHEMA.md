# Project Guardian - Database Schema

## PostgreSQL Schema

```sql
-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ============================================
-- USERS & AUTHENTICATION
-- ============================================

CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    phone_country_code VARCHAR(5) NOT NULL DEFAULT '+27',
    display_name VARCHAR(100),
    profile_image_url TEXT,
    is_verified BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_seen_at TIMESTAMP WITH TIME ZONE,
    
    -- Anti-fraud fields
    device_fingerprint_hash VARCHAR(64),
    registration_ip INET,
    fraud_score INTEGER DEFAULT 0,
    
    CONSTRAINT valid_phone CHECK (phone_number ~ '^\d{9,15}$')
);

CREATE INDEX idx_users_phone ON users(phone_number);
CREATE INDEX idx_users_active ON users(is_active) WHERE is_active = TRUE;

CREATE TABLE devices (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(255) NOT NULL,
    device_name VARCHAR(100),
    platform VARCHAR(20) NOT NULL, -- 'android', 'ios'
    os_version VARCHAR(20),
    app_version VARCHAR(20),
    fcm_token TEXT,
    apns_token TEXT,
    
    -- Security
    device_key_hash VARCHAR(64) NOT NULL,
    is_primary BOOLEAN DEFAULT FALSE,
    is_trusted BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_active_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(user_id, device_id)
);

CREATE INDEX idx_devices_user ON devices(user_id);
CREATE INDEX idx_devices_fcm ON devices(fcm_token) WHERE fcm_token IS NOT NULL;

CREATE TABLE auth_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
    refresh_token_hash VARCHAR(64) NOT NULL,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    revoked_at TIMESTAMP WITH TIME ZONE,
    
    CONSTRAINT valid_expiry CHECK (expires_at > created_at)
);

CREATE INDEX idx_sessions_user ON auth_sessions(user_id);
CREATE INDEX idx_sessions_token ON auth_sessions(refresh_token_hash);

CREATE TABLE otp_requests (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone_number VARCHAR(20) NOT NULL,
    otp_hash VARCHAR(64) NOT NULL,
    purpose VARCHAR(20) NOT NULL, -- 'login', 'verify', 'reset'
    attempts INTEGER DEFAULT 0,
    max_attempts INTEGER DEFAULT 3,
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    verified_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_attempts CHECK (attempts <= max_attempts)
);

CREATE INDEX idx_otp_phone ON otp_requests(phone_number, purpose);
CREATE INDEX idx_otp_expires ON otp_requests(expires_at);

-- ============================================
-- EMERGENCY CONTACTS
-- ============================================

CREATE TABLE emergency_contacts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    contact_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    phone_country_code VARCHAR(5) NOT NULL DEFAULT '+27',
    relationship VARCHAR(50), -- 'family', 'friend', 'colleague'
    
    -- Notification preferences
    notify_via_sms BOOLEAN DEFAULT TRUE,
    notify_via_whatsapp BOOLEAN DEFAULT TRUE,
    notify_via_call BOOLEAN DEFAULT FALSE,
    
    -- Priority (1 = highest)
    priority INTEGER DEFAULT 1,
    is_active BOOLEAN DEFAULT TRUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT valid_priority CHECK (priority BETWEEN 1 AND 10)
);

CREATE INDEX idx_contacts_user ON emergency_contacts(user_id);
CREATE INDEX idx_contacts_active ON emergency_contacts(user_id, is_active) WHERE is_active = TRUE;

-- ============================================
-- PANIC EVENTS
-- ============================================

CREATE TYPE panic_status AS ENUM (
    'triggered',      -- Initial trigger
    'sms_sent',       -- SMS dispatched
    'sms_delivered',  -- SMS confirmed delivered
    'contacts_notified', -- All contacts alerted
    'acknowledged',   -- User confirmed safe
    'escalated',      -- Sent to responders
    'resolved',       -- Incident closed
    'false_alarm'     -- User cancelled
);

CREATE TYPE panic_trigger_type AS ENUM (
    'manual',         -- User pressed button
    'timer',          -- Safety timer expired
    'geofence',       -- Entered danger zone
    'shake',          -- Shake detection
    'voice'           -- Voice command
);

CREATE TABLE panic_events (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id),
    device_id UUID REFERENCES devices(id),
    
    -- Location data
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    accuracy_meters DECIMAL(8, 2),
    altitude_meters DECIMAL(8, 2),
    location_timestamp TIMESTAMP WITH TIME ZONE,
    
    -- PostGIS geometry for spatial queries
    location GEOGRAPHY(POINT, 4326),
    
    -- Event metadata
    trigger_type panic_trigger_type NOT NULL DEFAULT 'manual',
    status panic_status NOT NULL DEFAULT 'triggered',
    battery_level INTEGER,
    network_type VARCHAR(20), -- 'wifi', '4g', '3g', '2g', 'none'
    
    -- Encrypted payload (for SMS-received panics)
    encrypted_payload TEXT,
    payload_signature VARCHAR(64),
    
    -- Timestamps
    triggered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    acknowledged_at TIMESTAMP WITH TIME ZONE,
    resolved_at TIMESTAMP WITH TIME ZONE,
    
    -- Resolution
    resolution_notes TEXT,
    resolved_by UUID REFERENCES users(id)
);

CREATE INDEX idx_panic_user ON panic_events(user_id);
CREATE INDEX idx_panic_status ON panic_events(status);
CREATE INDEX idx_panic_time ON panic_events(triggered_at DESC);
CREATE INDEX idx_panic_location ON panic_events USING GIST(location);

CREATE TABLE panic_notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    panic_event_id UUID NOT NULL REFERENCES panic_events(id) ON DELETE CASCADE,
    contact_id UUID REFERENCES emergency_contacts(id),
    
    channel VARCHAR(20) NOT NULL, -- 'sms', 'whatsapp', 'push', 'call'
    recipient_phone VARCHAR(20),
    
    -- Delivery tracking
    status VARCHAR(20) NOT NULL DEFAULT 'pending', -- 'pending', 'sent', 'delivered', 'failed'
    external_id VARCHAR(100), -- SMS gateway message ID
    
    sent_at TIMESTAMP WITH TIME ZONE,
    delivered_at TIMESTAMP WITH TIME ZONE,
    failed_at TIMESTAMP WITH TIME ZONE,
    failure_reason TEXT,
    
    retry_count INTEGER DEFAULT 0,
    max_retries INTEGER DEFAULT 3
);

CREATE INDEX idx_panic_notif_event ON panic_notifications(panic_event_id);
CREATE INDEX idx_panic_notif_status ON panic_notifications(status);

-- ============================================
-- RISK ZONES & INCIDENTS
-- ============================================

CREATE TYPE zone_severity AS ENUM ('low', 'medium', 'high', 'critical');
CREATE TYPE zone_source AS ENUM ('official', 'user_reported', 'aggregated', 'partner');

CREATE TABLE risk_zones (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(200),
    description TEXT,
    
    -- Geometry (polygon or multipolygon)
    boundary GEOGRAPHY(GEOMETRY, 4326) NOT NULL,
    center_point GEOGRAPHY(POINT, 4326),
    
    -- Classification
    severity zone_severity NOT NULL DEFAULT 'medium',
    source zone_source NOT NULL DEFAULT 'official',
    category VARCHAR(50), -- 'crime', 'traffic', 'natural', 'civil_unrest'
    
    -- Time-based risk
    is_time_sensitive BOOLEAN DEFAULT FALSE,
    high_risk_start_hour INTEGER, -- 0-23
    high_risk_end_hour INTEGER,
    
    -- Validity
    valid_from TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    valid_until TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Stats
    incident_count INTEGER DEFAULT 0,
    last_incident_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_zones_boundary ON risk_zones USING GIST(boundary);
CREATE INDEX idx_zones_active ON risk_zones(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_zones_severity ON risk_zones(severity);

CREATE TABLE incident_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    
    -- Location
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location GEOGRAPHY(POINT, 4326),
    address TEXT,
    
    -- Incident details
    category VARCHAR(50) NOT NULL, -- 'theft', 'assault', 'suspicious', 'accident'
    severity zone_severity NOT NULL DEFAULT 'medium',
    description TEXT,
    
    -- Verification
    is_verified BOOLEAN DEFAULT FALSE,
    verified_by UUID REFERENCES users(id),
    verification_count INTEGER DEFAULT 0,
    
    -- Media (optional)
    media_urls TEXT[], -- Array of S3/MinIO URLs
    
    -- Timestamps
    incident_time TIMESTAMP WITH TIME ZONE,
    reported_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Moderation
    is_approved BOOLEAN DEFAULT TRUE,
    is_spam BOOLEAN DEFAULT FALSE
);

CREATE INDEX idx_incidents_location ON incident_reports USING GIST(location);
CREATE INDEX idx_incidents_time ON incident_reports(incident_time DESC);
CREATE INDEX idx_incidents_category ON incident_reports(category);

-- ============================================
-- GEOFENCES
-- ============================================

CREATE TYPE geofence_type AS ENUM ('safe_zone', 'danger_zone', 'custom');
CREATE TYPE geofence_action AS ENUM ('notify', 'alert', 'panic');

CREATE TABLE geofences (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    
    -- Geometry
    center_latitude DECIMAL(10, 8) NOT NULL,
    center_longitude DECIMAL(11, 8) NOT NULL,
    radius_meters INTEGER NOT NULL,
    boundary GEOGRAPHY(POLYGON, 4326),
    
    -- Configuration
    fence_type geofence_type NOT NULL DEFAULT 'custom',
    trigger_on_enter BOOLEAN DEFAULT TRUE,
    trigger_on_exit BOOLEAN DEFAULT FALSE,
    action_type geofence_action NOT NULL DEFAULT 'notify',
    
    -- Time-based
    active_days INTEGER[], -- 0=Sun, 1=Mon, etc.
    active_start_time TIME,
    active_end_time TIME,
    
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_geofences_user ON geofences(user_id);
CREATE INDEX idx_geofences_boundary ON geofences USING GIST(boundary);

-- ============================================
-- SUBSCRIPTIONS & PAYMENTS
-- ============================================

CREATE TYPE subscription_status AS ENUM (
    'trial', 'active', 'past_due', 'cancelled', 'expired'
);

CREATE TABLE subscription_plans (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    price_cents INTEGER NOT NULL, -- R29 = 2900 cents
    currency VARCHAR(3) NOT NULL DEFAULT 'ZAR',
    billing_period VARCHAR(20) NOT NULL, -- 'monthly', 'yearly'
    
    -- Features
    max_contacts INTEGER DEFAULT 5,
    max_geofences INTEGER DEFAULT 3,
    includes_dispatch BOOLEAN DEFAULT FALSE,
    includes_family_circle BOOLEAN DEFAULT FALSE,
    
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE subscriptions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    plan_id UUID NOT NULL REFERENCES subscription_plans(id),
    
    status subscription_status NOT NULL DEFAULT 'trial',
    
    -- Billing
    current_period_start TIMESTAMP WITH TIME ZONE NOT NULL,
    current_period_end TIMESTAMP WITH TIME ZONE NOT NULL,
    
    -- External payment provider
    external_subscription_id VARCHAR(100),
    payment_provider VARCHAR(50), -- 'payfast', 'stripe', 'paystack'
    
    -- Trial
    trial_ends_at TIMESTAMP WITH TIME ZONE,
    
    cancelled_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_subscriptions_user ON subscriptions(user_id);
CREATE INDEX idx_subscriptions_status ON subscriptions(status);

CREATE TABLE spot_fee_transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id),
    panic_event_id UUID REFERENCES panic_events(id),
    
    amount_cents INTEGER NOT NULL,
    currency VARCHAR(3) NOT NULL DEFAULT 'ZAR',
    
    -- Service details
    service_type VARCHAR(50) NOT NULL, -- 'dispatch', 'escort', 'patrol'
    provider_name VARCHAR(100),
    
    -- Payment
    payment_status VARCHAR(20) NOT NULL DEFAULT 'pending',
    payment_provider VARCHAR(50),
    external_transaction_id VARCHAR(100),
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    paid_at TIMESTAMP WITH TIME ZONE
);

-- ============================================
-- FAMILY CIRCLE (Phase 3)
-- ============================================

CREATE TABLE family_circles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL,
    owner_id UUID NOT NULL REFERENCES users(id),
    invite_code VARCHAR(20) UNIQUE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE family_circle_members (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    circle_id UUID NOT NULL REFERENCES family_circles(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    role VARCHAR(20) NOT NULL DEFAULT 'member', -- 'owner', 'admin', 'member'
    
    -- Privacy settings
    share_location BOOLEAN DEFAULT TRUE,
    share_battery BOOLEAN DEFAULT TRUE,
    
    joined_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(circle_id, user_id)
);

CREATE TABLE location_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    accuracy_meters DECIMAL(8, 2),
    
    battery_level INTEGER,
    is_charging BOOLEAN,
    
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Partition by month for performance
CREATE INDEX idx_location_history_user_time ON location_history(user_id, recorded_at DESC);

-- ============================================
-- AUDIT & ANALYTICS
-- ============================================

CREATE TABLE audit_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50),
    entity_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_audit_user ON audit_log(user_id);
CREATE INDEX idx_audit_time ON audit_log(created_at DESC);

-- ============================================
-- FUNCTIONS & TRIGGERS
-- ============================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER emergency_contacts_updated_at
    BEFORE UPDATE ON emergency_contacts
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER risk_zones_updated_at
    BEFORE UPDATE ON risk_zones
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER geofences_updated_at
    BEFORE UPDATE ON geofences
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER subscriptions_updated_at
    BEFORE UPDATE ON subscriptions
    FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Auto-generate PostGIS point from lat/lng
CREATE OR REPLACE FUNCTION set_location_point()
RETURNS TRIGGER AS $$
BEGIN
    NEW.location = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER panic_events_location
    BEFORE INSERT OR UPDATE ON panic_events
    FOR EACH ROW EXECUTE FUNCTION set_location_point();

CREATE TRIGGER incident_reports_location
    BEFORE INSERT OR UPDATE ON incident_reports
    FOR EACH ROW EXECUTE FUNCTION set_location_point();
```

## Entity Relationship Diagram

```
┌──────────────┐       ┌──────────────┐       ┌──────────────┐
│    users     │───────│   devices    │       │  auth_sessions│
└──────┬───────┘       └──────────────┘       └──────────────┘
       │
       ├───────────────┬───────────────┬───────────────┐
       │               │               │               │
       ▼               ▼               ▼               ▼
┌──────────────┐ ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│  emergency   │ │ panic_events │ │ subscriptions│ │  geofences   │
│  contacts    │ └──────┬───────┘ └──────────────┘ └──────────────┘
└──────────────┘        │
                        │
                        ▼
                 ┌──────────────┐
                 │panic_notifs  │
                 └──────────────┘

┌──────────────┐       ┌──────────────┐
│  risk_zones  │       │  incidents   │
└──────────────┘       └──────────────┘

┌──────────────┐       ┌──────────────┐
│family_circles│───────│   members    │
└──────────────┘       └──────────────┘
```
