-- V10 Migration: Enterprise 7-Module Full-Stack Enhancements
-- Strictly additive & idempotent. Does NOT modify V1, V3, V6, V7, V8, or V9.

-- Module 1: Early departure tracking on attendance records
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS early_departure_minutes INTEGER NOT NULL DEFAULT 0;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS check_out_latitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS check_out_longitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS check_out_within_geofence BOOLEAN;

-- Module 3: Notification templates & retry tracking on alert logs
CREATE TABLE IF NOT EXISTS alert_templates (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    event_type VARCHAR(60) NOT NULL,
    channel VARCHAR(20) NOT NULL DEFAULT 'IN_APP',
    subject_template VARCHAR(200) NOT NULL,
    body_template VARCHAR(1000) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE alert_logs ADD COLUMN IF NOT EXISTS retry_count INTEGER NOT NULL DEFAULT 0;
ALTER TABLE alert_logs ADD COLUMN IF NOT EXISTS last_attempt_at TIMESTAMPTZ;

-- Module 4: API key rate limits & usage request logs
ALTER TABLE api_keys ADD COLUMN IF NOT EXISTS rate_limit_per_min INTEGER NOT NULL DEFAULT 60;
ALTER TABLE api_keys ADD COLUMN IF NOT EXISTS usage_count BIGINT NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS api_request_logs (
    id VARCHAR(64) PRIMARY KEY,
    api_key_id VARCHAR(64) REFERENCES api_keys(id) ON DELETE SET NULL,
    http_method VARCHAR(10) NOT NULL,
    endpoint VARCHAR(255) NOT NULL,
    status_code INTEGER NOT NULL,
    response_time_ms BIGINT NOT NULL DEFAULT 0,
    ip_address VARCHAR(64),
    requested_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 4: Calendar integration sync error details
ALTER TABLE calendar_integrations ADD COLUMN IF NOT EXISTS last_error VARCHAR(400);

-- Module 6: Backup storage & SLA configuration
CREATE TABLE IF NOT EXISTS sla_configurations (
    id VARCHAR(64) PRIMARY KEY,
    target_uptime_percent NUMERIC(5,2) NOT NULL DEFAULT 99.50,
    check_interval_seconds INTEGER NOT NULL DEFAULT 300,
    storage_provider VARCHAR(40) NOT NULL DEFAULT 'POSTGRES_SNAPSHOT',
    storage_bucket VARCHAR(180),
    retention_days INTEGER NOT NULL DEFAULT 30,
    auto_backup_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    alert_on_downtime BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by VARCHAR(100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 7: Subscription cancellation metadata & invoice notes
ALTER TABLE company_subscriptions ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMPTZ;
ALTER TABLE company_subscriptions ADD COLUMN IF NOT EXISTS cancellation_reason VARCHAR(300);
ALTER TABLE billing_invoices ADD COLUMN IF NOT EXISTS payment_method_label VARCHAR(60);
ALTER TABLE billing_invoices ADD COLUMN IF NOT EXISTS notes VARCHAR(300);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_alert_templates_event ON alert_templates(event_type, channel);
CREATE INDEX IF NOT EXISTS idx_api_request_logs_key ON api_request_logs(api_key_id, requested_at DESC);
