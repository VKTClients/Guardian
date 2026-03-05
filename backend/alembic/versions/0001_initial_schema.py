"""Initial schema

Revision ID: 0001
Revises:
Create Date: 2026-03-05

"""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

revision = "0001"
down_revision = None
branch_labels = None
depends_on = None


def upgrade() -> None:
    # ── Extensions ────────────────────────────────────────────────────────────
    op.execute('CREATE EXTENSION IF NOT EXISTS "uuid-ossp"')
    op.execute('CREATE EXTENSION IF NOT EXISTS "postgis"')

    # ── users ─────────────────────────────────────────────────────────────────
    op.create_table(
        "users",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("phone_number", sa.String(20), nullable=False, unique=True),
        sa.Column("phone_country_code", sa.String(5), nullable=False, server_default="+27"),
        sa.Column("display_name", sa.String(100), nullable=True),
        sa.Column("profile_image_url", sa.Text, nullable=True),
        sa.Column("is_verified", sa.Boolean, server_default=sa.text("false")),
        sa.Column("is_active", sa.Boolean, server_default=sa.text("true")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("device_fingerprint_hash", sa.String(64), nullable=True),
        sa.Column("registration_ip", postgresql.INET, nullable=True),
        sa.Column("fraud_score", sa.Integer, server_default=sa.text("0")),
        sa.CheckConstraint(r"phone_number ~ '^\d{9,15}$'", name="valid_phone"),
    )
    op.create_index("idx_users_phone", "users", ["phone_number"])
    op.create_index("idx_users_active", "users", ["is_active"],
                    postgresql_where=sa.text("is_active = TRUE"))

    # ── devices ───────────────────────────────────────────────────────────────
    op.create_table(
        "devices",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("device_id", sa.String(255), nullable=False),
        sa.Column("device_name", sa.String(100), nullable=True),
        sa.Column("platform", sa.String(20), nullable=False),
        sa.Column("os_version", sa.String(20), nullable=True),
        sa.Column("app_version", sa.String(20), nullable=True),
        sa.Column("fcm_token", sa.Text, nullable=True),
        sa.Column("apns_token", sa.Text, nullable=True),
        sa.Column("device_key_hash", sa.String(64), nullable=False),
        sa.Column("is_primary", sa.Boolean, server_default=sa.text("false")),
        sa.Column("is_trusted", sa.Boolean, server_default=sa.text("true")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("last_active_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.UniqueConstraint("user_id", "device_id", name="uq_devices_user_device"),
    )
    op.create_index("idx_devices_user", "devices", ["user_id"])
    op.create_index("idx_devices_fcm", "devices", ["fcm_token"],
                    postgresql_where=sa.text("fcm_token IS NOT NULL"))

    # ── otp_requests ──────────────────────────────────────────────────────────
    op.create_table(
        "otp_requests",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("phone_number", sa.String(20), nullable=False),
        sa.Column("otp_hash", sa.String(64), nullable=False),
        sa.Column("purpose", sa.String(20), nullable=False, server_default="login"),
        sa.Column("attempts", sa.Integer, server_default=sa.text("0")),
        sa.Column("max_attempts", sa.Integer, server_default=sa.text("3")),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("verified_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.CheckConstraint("attempts <= max_attempts", name="valid_attempts"),
    )
    op.create_index("idx_otp_phone", "otp_requests", ["phone_number", "purpose"])
    op.create_index("idx_otp_expires", "otp_requests", ["expires_at"])

    # ── auth_sessions ─────────────────────────────────────────────────────────
    op.create_table(
        "auth_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("device_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("devices.id", ondelete="CASCADE"), nullable=False),
        sa.Column("refresh_token_hash", sa.String(64), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("expires_at > created_at", name="valid_expiry"),
    )
    op.create_index("idx_sessions_user", "auth_sessions", ["user_id"])
    op.create_index("idx_sessions_token", "auth_sessions", ["refresh_token_hash"])

    # ── emergency_contacts ────────────────────────────────────────────────────
    op.create_table(
        "emergency_contacts",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("contact_name", sa.String(100), nullable=False),
        sa.Column("phone_number", sa.String(20), nullable=False),
        sa.Column("phone_country_code", sa.String(5), nullable=False, server_default="+27"),
        sa.Column("relationship", sa.String(50), nullable=True),
        sa.Column("notify_via_sms", sa.Boolean, server_default=sa.text("true")),
        sa.Column("notify_via_whatsapp", sa.Boolean, server_default=sa.text("true")),
        sa.Column("notify_via_call", sa.Boolean, server_default=sa.text("false")),
        sa.Column("priority", sa.Integer, server_default=sa.text("1")),
        sa.Column("is_active", sa.Boolean, server_default=sa.text("true")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.CheckConstraint("priority BETWEEN 1 AND 10", name="valid_priority"),
    )
    op.create_index("idx_contacts_user", "emergency_contacts", ["user_id"])
    op.create_index("idx_contacts_active", "emergency_contacts", ["user_id", "is_active"],
                    postgresql_where=sa.text("is_active = TRUE"))

    # ── panic_events ──────────────────────────────────────────────────────────
    op.execute("""
        CREATE TYPE panic_status AS ENUM (
            'triggered', 'sms_sent', 'sms_delivered', 'contacts_notified',
            'acknowledged', 'escalated', 'resolved', 'false_alarm'
        )
    """)
    op.execute("""
        CREATE TYPE panic_trigger_type AS ENUM (
            'manual', 'timer', 'geofence', 'shake', 'voice'
        )
    """)
    op.create_table(
        "panic_events",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=False),
        sa.Column("device_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("devices.id"), nullable=True),
        sa.Column("latitude", sa.Numeric(10, 8), nullable=False),
        sa.Column("longitude", sa.Numeric(11, 8), nullable=False),
        sa.Column("accuracy_meters", sa.Numeric(8, 2), nullable=True),
        sa.Column("altitude_meters", sa.Numeric(8, 2), nullable=True),
        sa.Column("location_timestamp", sa.DateTime(timezone=True), nullable=True),
        sa.Column("location", sa.Text, nullable=True),  # GEOGRAPHY(POINT,4326) — managed by PostGIS
        sa.Column("trigger_type",
                  sa.Enum("manual", "timer", "geofence", "shake", "voice",
                          name="panic_trigger_type", create_type=False),
                  nullable=False, server_default="manual"),
        sa.Column("status",
                  sa.Enum("triggered", "sms_sent", "sms_delivered", "contacts_notified",
                          "acknowledged", "escalated", "resolved", "false_alarm",
                          name="panic_status", create_type=False),
                  nullable=False, server_default="triggered"),
        sa.Column("battery_level", sa.Integer, nullable=True),
        sa.Column("network_type", sa.String(20), nullable=True),
        sa.Column("encrypted_payload", sa.Text, nullable=True),
        sa.Column("payload_signature", sa.String(64), nullable=True),
        sa.Column("triggered_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("acknowledged_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("resolved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("resolution_notes", sa.Text, nullable=True),
        sa.Column("resolved_by", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=True),
    )
    op.create_index("idx_panic_user", "panic_events", ["user_id"])
    op.create_index("idx_panic_status", "panic_events", ["status"])
    op.create_index("idx_panic_time", "panic_events", ["triggered_at"])
    # PostGIS GIST index — alter location column type after table creation
    op.execute("""
        ALTER TABLE panic_events
        ALTER COLUMN location TYPE geography(POINT,4326)
        USING location::geography
    """)
    op.execute(
        "CREATE INDEX idx_panic_location ON panic_events USING GIST(location)"
    )

    # ── panic_notifications ───────────────────────────────────────────────────
    op.create_table(
        "panic_notifications",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("panic_event_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("panic_events.id", ondelete="CASCADE"), nullable=False),
        sa.Column("contact_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("emergency_contacts.id"), nullable=True),
        sa.Column("channel", sa.String(20), nullable=False),
        sa.Column("recipient_phone", sa.String(20), nullable=True),
        sa.Column("status", sa.String(20), nullable=False, server_default="pending"),
        sa.Column("external_id", sa.String(100), nullable=True),
        sa.Column("sent_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("delivered_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("failed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("failure_reason", sa.Text, nullable=True),
        sa.Column("retry_count", sa.Integer, server_default=sa.text("0")),
        sa.Column("max_retries", sa.Integer, server_default=sa.text("3")),
    )
    op.create_index("idx_panic_notif_event", "panic_notifications", ["panic_event_id"])
    op.create_index("idx_panic_notif_status", "panic_notifications", ["status"])

    # ── risk_zones ────────────────────────────────────────────────────────────
    op.execute("""
        CREATE TYPE zone_severity AS ENUM ('low', 'medium', 'high', 'critical')
    """)
    op.execute("""
        CREATE TYPE zone_source AS ENUM ('official', 'user_reported', 'aggregated', 'partner')
    """)
    op.create_table(
        "risk_zones",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("name", sa.String(200), nullable=True),
        sa.Column("description", sa.Text, nullable=True),
        sa.Column("boundary", sa.Text, nullable=False),   # geography — see below
        sa.Column("center_point", sa.Text, nullable=True),
        sa.Column("severity",
                  sa.Enum("low", "medium", "high", "critical",
                          name="zone_severity", create_type=False),
                  nullable=False, server_default="medium"),
        sa.Column("source",
                  sa.Enum("official", "user_reported", "aggregated", "partner",
                          name="zone_source", create_type=False),
                  nullable=False, server_default="official"),
        sa.Column("category", sa.String(50), nullable=True),
        sa.Column("is_time_sensitive", sa.Boolean, server_default=sa.text("false")),
        sa.Column("high_risk_start_hour", sa.Integer, nullable=True),
        sa.Column("high_risk_end_hour", sa.Integer, nullable=True),
        sa.Column("valid_from", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("valid_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("is_active", sa.Boolean, server_default=sa.text("true")),
        sa.Column("incident_count", sa.Integer, server_default=sa.text("0")),
        sa.Column("last_incident_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )
    op.execute("""
        ALTER TABLE risk_zones
        ALTER COLUMN boundary TYPE geography(GEOMETRY,4326) USING boundary::geography,
        ALTER COLUMN center_point TYPE geography(POINT,4326) USING center_point::geography
    """)
    op.execute("CREATE INDEX idx_zones_boundary ON risk_zones USING GIST(boundary)")
    op.create_index("idx_zones_active", "risk_zones", ["is_active"],
                    postgresql_where=sa.text("is_active = TRUE"))
    op.create_index("idx_zones_severity", "risk_zones", ["severity"])

    # ── incident_reports ──────────────────────────────────────────────────────
    op.create_table(
        "incident_reports",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=True),
        sa.Column("latitude", sa.Numeric(10, 8), nullable=False),
        sa.Column("longitude", sa.Numeric(11, 8), nullable=False),
        sa.Column("location", sa.Text, nullable=True),
        sa.Column("address", sa.Text, nullable=True),
        sa.Column("category", sa.String(50), nullable=False),
        sa.Column("severity",
                  sa.Enum("low", "medium", "high", "critical",
                          name="zone_severity", create_type=False),
                  nullable=False, server_default="medium"),
        sa.Column("description", sa.Text, nullable=True),
        sa.Column("is_verified", sa.Boolean, server_default=sa.text("false")),
        sa.Column("verified_by", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=True),
        sa.Column("verification_count", sa.Integer, server_default=sa.text("0")),
        sa.Column("media_urls", postgresql.ARRAY(sa.Text), nullable=True),
        sa.Column("incident_time", sa.DateTime(timezone=True), nullable=True),
        sa.Column("reported_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("is_approved", sa.Boolean, server_default=sa.text("true")),
        sa.Column("is_spam", sa.Boolean, server_default=sa.text("false")),
    )
    op.execute("""
        ALTER TABLE incident_reports
        ALTER COLUMN location TYPE geography(POINT,4326) USING location::geography
    """)
    op.execute("CREATE INDEX idx_incidents_location ON incident_reports USING GIST(location)")
    op.create_index("idx_incidents_time", "incident_reports", ["incident_time"])
    op.create_index("idx_incidents_category", "incident_reports", ["category"])

    # ── geofences ─────────────────────────────────────────────────────────────
    op.execute("""
        CREATE TYPE geofence_type AS ENUM ('safe_zone', 'danger_zone', 'custom')
    """)
    op.execute("""
        CREATE TYPE geofence_action AS ENUM ('notify', 'alert', 'panic')
    """)
    op.create_table(
        "geofences",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("center_latitude", sa.Numeric(10, 8), nullable=False),
        sa.Column("center_longitude", sa.Numeric(11, 8), nullable=False),
        sa.Column("radius_meters", sa.Integer, nullable=False),
        sa.Column("boundary", sa.Text, nullable=True),
        sa.Column("fence_type",
                  sa.Enum("safe_zone", "danger_zone", "custom",
                          name="geofence_type", create_type=False),
                  nullable=False, server_default="custom"),
        sa.Column("trigger_on_enter", sa.Boolean, server_default=sa.text("true")),
        sa.Column("trigger_on_exit", sa.Boolean, server_default=sa.text("false")),
        sa.Column("action_type",
                  sa.Enum("notify", "alert", "panic",
                          name="geofence_action", create_type=False),
                  nullable=False, server_default="notify"),
        sa.Column("active_days", postgresql.ARRAY(sa.Integer), nullable=True),
        sa.Column("active_start_time", sa.Time, nullable=True),
        sa.Column("active_end_time", sa.Time, nullable=True),
        sa.Column("is_active", sa.Boolean, server_default=sa.text("true")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )
    op.execute("""
        ALTER TABLE geofences
        ALTER COLUMN boundary TYPE geography(POLYGON,4326) USING boundary::geography
    """)
    op.create_index("idx_geofences_user", "geofences", ["user_id"])
    op.execute("CREATE INDEX idx_geofences_boundary ON geofences USING GIST(boundary)")

    # ── subscription_plans ────────────────────────────────────────────────────
    op.execute("""
        CREATE TYPE subscription_status AS ENUM (
            'trial', 'active', 'past_due', 'cancelled', 'expired'
        )
    """)
    op.create_table(
        "subscription_plans",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("description", sa.Text, nullable=True),
        sa.Column("price_cents", sa.Integer, nullable=False),
        sa.Column("currency", sa.String(3), nullable=False, server_default="ZAR"),
        sa.Column("billing_period", sa.String(20), nullable=False),
        sa.Column("max_contacts", sa.Integer, server_default=sa.text("5")),
        sa.Column("max_geofences", sa.Integer, server_default=sa.text("3")),
        sa.Column("includes_dispatch", sa.Boolean, server_default=sa.text("false")),
        sa.Column("includes_family_circle", sa.Boolean, server_default=sa.text("false")),
        sa.Column("is_active", sa.Boolean, server_default=sa.text("true")),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )

    # ── subscriptions ─────────────────────────────────────────────────────────
    op.create_table(
        "subscriptions",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("plan_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("subscription_plans.id"), nullable=False),
        sa.Column("status",
                  sa.Enum("trial", "active", "past_due", "cancelled", "expired",
                          name="subscription_status", create_type=False),
                  nullable=False, server_default="trial"),
        sa.Column("current_period_start", sa.DateTime(timezone=True), nullable=False),
        sa.Column("current_period_end", sa.DateTime(timezone=True), nullable=False),
        sa.Column("external_subscription_id", sa.String(100), nullable=True),
        sa.Column("payment_provider", sa.String(50), nullable=True),
        sa.Column("trial_ends_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("cancelled_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )
    op.create_index("idx_subscriptions_user", "subscriptions", ["user_id"])
    op.create_index("idx_subscriptions_status", "subscriptions", ["status"])

    # ── spot_fee_transactions ─────────────────────────────────────────────────
    op.create_table(
        "spot_fee_transactions",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=False),
        sa.Column("panic_event_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("panic_events.id"), nullable=True),
        sa.Column("amount_cents", sa.Integer, nullable=False),
        sa.Column("currency", sa.String(3), nullable=False, server_default="ZAR"),
        sa.Column("service_type", sa.String(50), nullable=False),
        sa.Column("provider_name", sa.String(100), nullable=True),
        sa.Column("payment_status", sa.String(20), nullable=False, server_default="pending"),
        sa.Column("payment_provider", sa.String(50), nullable=True),
        sa.Column("external_transaction_id", sa.String(100), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.Column("paid_at", sa.DateTime(timezone=True), nullable=True),
    )

    # ── family_circles ────────────────────────────────────────────────────────
    op.create_table(
        "family_circles",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("name", sa.String(100), nullable=False),
        sa.Column("owner_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=False),
        sa.Column("invite_code", sa.String(20), nullable=True, unique=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )

    op.create_table(
        "family_circle_members",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("circle_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("family_circles.id", ondelete="CASCADE"), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("role", sa.String(20), nullable=False, server_default="member"),
        sa.Column("share_location", sa.Boolean, server_default=sa.text("true")),
        sa.Column("share_battery", sa.Boolean, server_default=sa.text("true")),
        sa.Column("joined_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
        sa.UniqueConstraint("circle_id", "user_id", name="uq_circle_member"),
    )

    # ── location_history ──────────────────────────────────────────────────────
    op.create_table(
        "location_history",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("latitude", sa.Numeric(10, 8), nullable=False),
        sa.Column("longitude", sa.Numeric(11, 8), nullable=False),
        sa.Column("accuracy_meters", sa.Numeric(8, 2), nullable=True),
        sa.Column("battery_level", sa.Integer, nullable=True),
        sa.Column("is_charging", sa.Boolean, nullable=True),
        sa.Column("recorded_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )
    op.create_index("idx_location_history_user_time", "location_history",
                    ["user_id", "recorded_at"])

    # ── audit_log ─────────────────────────────────────────────────────────────
    op.create_table(
        "audit_log",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True,
                  server_default=sa.text("uuid_generate_v4()")),
        sa.Column("user_id", postgresql.UUID(as_uuid=True),
                  sa.ForeignKey("users.id"), nullable=True),
        sa.Column("action", sa.String(100), nullable=False),
        sa.Column("entity_type", sa.String(50), nullable=True),
        sa.Column("entity_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("old_values", postgresql.JSONB, nullable=True),
        sa.Column("new_values", postgresql.JSONB, nullable=True),
        sa.Column("ip_address", postgresql.INET, nullable=True),
        sa.Column("user_agent", sa.Text, nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("NOW()")),
    )
    op.create_index("idx_audit_user", "audit_log", ["user_id"])
    op.create_index("idx_audit_time", "audit_log", ["created_at"])

    # ── Triggers: updated_at ──────────────────────────────────────────────────
    op.execute("""
        CREATE OR REPLACE FUNCTION update_updated_at()
        RETURNS TRIGGER AS $$
        BEGIN
            NEW.updated_at = NOW();
            RETURN NEW;
        END;
        $$ LANGUAGE plpgsql
    """)
    for tbl in ("users", "emergency_contacts", "risk_zones", "geofences", "subscriptions"):
        op.execute(f"""
            CREATE TRIGGER {tbl}_updated_at
            BEFORE UPDATE ON {tbl}
            FOR EACH ROW EXECUTE FUNCTION update_updated_at()
        """)

    # ── Trigger: auto PostGIS point from lat/lng ──────────────────────────────
    op.execute("""
        CREATE OR REPLACE FUNCTION set_location_point()
        RETURNS TRIGGER AS $$
        BEGIN
            NEW.location = ST_SetSRID(
                ST_MakePoint(NEW.longitude, NEW.latitude), 4326
            )::geography;
            RETURN NEW;
        END;
        $$ LANGUAGE plpgsql
    """)
    for tbl in ("panic_events", "incident_reports"):
        op.execute(f"""
            CREATE TRIGGER {tbl}_location
            BEFORE INSERT OR UPDATE ON {tbl}
            FOR EACH ROW EXECUTE FUNCTION set_location_point()
        """)


def downgrade() -> None:
    # Drop triggers first
    for tbl in ("panic_events", "incident_reports"):
        op.execute(f"DROP TRIGGER IF EXISTS {tbl}_location ON {tbl}")
    for tbl in ("users", "emergency_contacts", "risk_zones", "geofences", "subscriptions"):
        op.execute(f"DROP TRIGGER IF EXISTS {tbl}_updated_at ON {tbl}")
    op.execute("DROP FUNCTION IF EXISTS set_location_point()")
    op.execute("DROP FUNCTION IF EXISTS update_updated_at()")

    for tbl in (
        "audit_log", "location_history", "family_circle_members", "family_circles",
        "spot_fee_transactions", "subscriptions", "subscription_plans",
        "geofences", "incident_reports", "risk_zones",
        "panic_notifications", "panic_events",
        "emergency_contacts", "auth_sessions", "otp_requests", "devices", "users",
    ):
        op.drop_table(tbl)

    for enum in (
        "geofence_action", "geofence_type", "subscription_status",
        "zone_source", "zone_severity", "panic_trigger_type", "panic_status",
    ):
        op.execute(f"DROP TYPE IF EXISTS {enum}")
