-- Module 08: Geo-fenced / biometric attendance
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS ip_address VARCHAR(64);
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS geofence_valid BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS punch_method VARCHAR(30) NOT NULL DEFAULT 'MANUAL';
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS biometric_device_id VARCHAR(100);

-- Module 09: advanced leave policies
CREATE TABLE IF NOT EXISTS leave_policies (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    leave_type VARCHAR(40) NOT NULL,
    annual_quota NUMERIC(6,2) NOT NULL DEFAULT 0,
    monthly_accrual NUMERIC(6,2) NOT NULL DEFAULT 0,
    carry_forward_limit NUMERIC(6,2) NOT NULL DEFAULT 0,
    encashable BOOLEAN NOT NULL DEFAULT FALSE,
    sandwich_rule BOOLEAN NOT NULL DEFAULT FALSE,
    unpaid BOOLEAN NOT NULL DEFAULT FALSE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_leave_policies_office ON leave_policies(office_id, leave_type);

ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS policy_id VARCHAR(64);
ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS accrual_applied NUMERIC(6,2) NOT NULL DEFAULT 0;

-- Module 10: document versions and acknowledgements
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS version_number INTEGER NOT NULL DEFAULT 1;
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS root_media_id VARCHAR(64);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS signed_by VARCHAR(150);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS signed_at TIMESTAMPTZ;
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS acknowledgement_required BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS acknowledgement_count INTEGER NOT NULL DEFAULT 0;

-- Module 11: configurable channel alerts
CREATE TABLE IF NOT EXISTS notification_rules (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64),
    name VARCHAR(150) NOT NULL,
    event_type VARCHAR(80) NOT NULL,
    channels VARCHAR(150) NOT NULL DEFAULT 'IN_APP',
    role_scope VARCHAR(60) NOT NULL DEFAULT 'ALL',
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    template TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 12: workforce analytics snapshots
CREATE TABLE IF NOT EXISTS workforce_analytics (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64),
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    metric_key VARCHAR(80) NOT NULL,
    metric_value NUMERIC(14,4) NOT NULL DEFAULT 0,
    department VARCHAR(100),
    metadata TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_workforce_analytics_period
    ON workforce_analytics(office_id, period_start, period_end, metric_key);

-- Module 13: external integrations
CREATE TABLE IF NOT EXISTS integration_configs (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64),
    provider VARCHAR(60) NOT NULL,
    enabled BOOLEAN NOT NULL DEFAULT FALSE,
    config_json TEXT,
    webhook_secret VARCHAR(255),
    last_sync_at TIMESTAMPTZ,
    sync_status VARCHAR(30) NOT NULL DEFAULT 'NOT_CONFIGURED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_integration_office_provider UNIQUE (office_id, provider)
);

-- Module 14: security sessions and 2FA
ALTER TABLE users ADD COLUMN IF NOT EXISTS two_factor_enabled BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS two_factor_secret VARCHAR(255);
ALTER TABLE users ADD COLUMN IF NOT EXISTS ip_allowlist TEXT;

CREATE TABLE IF NOT EXISTS login_sessions (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    ip_address VARCHAR(64),
    user_agent VARCHAR(500),
    active BOOLEAN NOT NULL DEFAULT TRUE,
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ,
    revoked_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_login_sessions_user ON login_sessions(user_id, active, last_seen_at DESC);

-- Module 16: mobile push devices
CREATE TABLE IF NOT EXISTS push_devices (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    platform VARCHAR(20) NOT NULL,
    device_token VARCHAR(500) NOT NULL,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    last_seen_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_push_device_user_token UNIQUE (user_id, device_token)
);
