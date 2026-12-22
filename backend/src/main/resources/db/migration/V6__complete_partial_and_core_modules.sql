-- V6 Migration: Complete Partial Free & Core Modules (01-16, 40, 43-47)
-- Strictly additive & idempotent. Preserves all V1 and V3 tables and records.

-- Module 05: Attendance working hours & manual correction metadata
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS work_minutes INTEGER NOT NULL DEFAULT 0;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS corrected_by VARCHAR(100);
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS correction_reason VARCHAR(255);
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS latitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS longitude DOUBLE PRECISION;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS within_geofence BOOLEAN;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS work_mode VARCHAR(20) NOT NULL DEFAULT 'OFFICE';

-- Module 07: Leave request reviewer metadata
ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS reviewed_by VARCHAR(100);
ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS reviewer_remarks VARCHAR(400);
ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ;

-- Module 07: Configurable Leave Types
CREATE TABLE IF NOT EXISTS leave_types (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(60) NOT NULL,
    code VARCHAR(20) NOT NULL,
    default_days_per_year INTEGER NOT NULL DEFAULT 10,
    is_paid BOOLEAN NOT NULL DEFAULT TRUE,
    carry_forward_allowed BOOLEAN NOT NULL DEFAULT FALSE,
    max_carry_forward_days INTEGER NOT NULL DEFAULT 0,
    requires_attachment BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 08: Task metadata & history
ALTER TABLE office_tasks ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();
ALTER TABLE office_tasks ADD COLUMN IF NOT EXISTS completed_at TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS task_history (
    id VARCHAR(64) PRIMARY KEY,
    task_id VARCHAR(64) NOT NULL REFERENCES office_tasks(id) ON DELETE CASCADE,
    changed_by VARCHAR(120) NOT NULL,
    field_name VARCHAR(60) NOT NULL,
    old_value VARCHAR(400),
    new_value VARCHAR(400),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 09: Meeting rooms & structured scheduling
CREATE TABLE IF NOT EXISTS meeting_rooms (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    floor_or_wing VARCHAR(80),
    capacity INTEGER NOT NULL DEFAULT 8,
    amenities VARCHAR(300),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_meeting_room_office_name UNIQUE (office_id, name)
);

ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS room_id VARCHAR(64);
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS start_time VARCHAR(10);
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS end_time VARCHAR(10);
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS status VARCHAR(20) NOT NULL DEFAULT 'Scheduled';
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS organizer_username VARCHAR(100);

-- Module 10: Notice expiration, pinning & publish status
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS status VARCHAR(20) NOT NULL DEFAULT 'Published';
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS is_pinned BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ;
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS visibility VARCHAR(30) NOT NULL DEFAULT 'ALL';
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS created_by VARCHAR(100);
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- Module 11: Document repository access metadata
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS office_id VARCHAR(64);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS department VARCHAR(100);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS visibility VARCHAR(30) NOT NULL DEFAULT 'OFFICE';
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS allowed_roles VARCHAR(200);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS description VARCHAR(400);
ALTER TABLE media_files ADD COLUMN IF NOT EXISTS version_number INTEGER NOT NULL DEFAULT 1;

-- Module 16: Custom RBAC Roles Registry
CREATE TABLE IF NOT EXISTS rbac_roles (
    id VARCHAR(64) PRIMARY KEY,
    role_name VARCHAR(60) NOT NULL UNIQUE,
    description VARCHAR(255),
    is_system BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 43: REST API Keys & Calendar Integrations
CREATE TABLE IF NOT EXISTS api_keys (
    id VARCHAR(64) PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    key_prefix VARCHAR(20) NOT NULL,
    key_hash VARCHAR(128) NOT NULL UNIQUE,
    scopes VARCHAR(300) NOT NULL DEFAULT 'READ',
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    created_by VARCHAR(100) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    expires_at TIMESTAMPTZ,
    last_used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS calendar_integrations (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    user_id VARCHAR(64) REFERENCES users(id) ON DELETE CASCADE,
    provider VARCHAR(40) NOT NULL,
    calendar_id VARCHAR(180),
    sync_direction VARCHAR(20) NOT NULL DEFAULT 'TWO_WAY',
    is_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    last_synced_at TIMESTAMPTZ,
    sync_status VARCHAR(30) NOT NULL DEFAULT 'PENDING_CREDENTIALS',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 44: Immutable Audit Trail & Compliance Logs
CREATE TABLE IF NOT EXISTS audit_logs (
    id VARCHAR(64) PRIMARY KEY,
    actor_username VARCHAR(100) NOT NULL,
    actor_role VARCHAR(40),
    office_id VARCHAR(64),
    module_name VARCHAR(60) NOT NULL,
    action VARCHAR(60) NOT NULL,
    entity_type VARCHAR(60),
    entity_id VARCHAR(64),
    severity VARCHAR(20) NOT NULL DEFAULT 'INFO',
    summary VARCHAR(500) NOT NULL,
    old_value TEXT,
    new_value TEXT,
    ip_address VARCHAR(64),
    user_agent VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 45: Enterprise Security, SSO, Sessions, Login Attempts & Password Reset Tokens
CREATE TABLE IF NOT EXISTS security_policies (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    min_password_length INTEGER NOT NULL DEFAULT 8,
    require_special_char BOOLEAN NOT NULL DEFAULT TRUE,
    password_expiry_days INTEGER NOT NULL DEFAULT 90,
    max_login_attempts INTEGER NOT NULL DEFAULT 5,
    lockout_minutes INTEGER NOT NULL DEFAULT 15,
    session_timeout_minutes INTEGER NOT NULL DEFAULT 1440,
    mfa_required BOOLEAN NOT NULL DEFAULT FALSE,
    ip_allowlist VARCHAR(500),
    updated_by VARCHAR(100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS sso_providers (
    id VARCHAR(64) PRIMARY KEY,
    name VARCHAR(120) NOT NULL,
    provider_type VARCHAR(30) NOT NULL,
    issuer_url VARCHAR(300),
    client_id VARCHAR(200),
    callback_url VARCHAR(300),
    domain_restriction VARCHAR(150),
    is_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(30) NOT NULL DEFAULT 'PENDING_CREDENTIALS',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS user_sessions (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_jti VARCHAR(100) NOT NULL UNIQUE,
    device_info VARCHAR(200),
    ip_address VARCHAR(64),
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    last_active_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS login_attempts (
    id VARCHAR(64) PRIMARY KEY,
    username VARCHAR(150) NOT NULL,
    success BOOLEAN NOT NULL,
    failure_reason VARCHAR(200),
    ip_address VARCHAR(64),
    user_agent VARCHAR(255),
    attempted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS password_reset_tokens (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(128) NOT NULL UNIQUE,
    expires_at TIMESTAMPTZ NOT NULL,
    used_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 46: Uptime Checks & SLA History
CREATE TABLE IF NOT EXISTS uptime_checks (
    id VARCHAR(64) PRIMARY KEY,
    component VARCHAR(60) NOT NULL,
    status VARCHAR(20) NOT NULL,
    response_time_ms BIGINT NOT NULL DEFAULT 0,
    details VARCHAR(300),
    checked_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 47: Offline Check-In Sync Logs
CREATE TABLE IF NOT EXISTS offline_sync_logs (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    device_id VARCHAR(120),
    total_punches INTEGER NOT NULL DEFAULT 0,
    synced_count INTEGER NOT NULL DEFAULT 0,
    duplicate_count INTEGER NOT NULL DEFAULT 0,
    conflict_count INTEGER NOT NULL DEFAULT 0,
    details_json TEXT,
    synced_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes
CREATE INDEX IF NOT EXISTS idx_leave_types_office ON leave_types(office_id);
CREATE INDEX IF NOT EXISTS idx_task_history_task ON task_history(task_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_meeting_rooms_office ON meeting_rooms(office_id);
CREATE INDEX IF NOT EXISTS idx_office_notices_status_exp ON office_notices(status, expires_at);
CREATE INDEX IF NOT EXISTS idx_media_files_office ON media_files(office_id, visibility);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON audit_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_module ON audit_logs(module_name, action);
CREATE INDEX IF NOT EXISTS idx_audit_logs_actor ON audit_logs(actor_username);
CREATE INDEX IF NOT EXISTS idx_user_sessions_user ON user_sessions(user_id, status);
CREATE INDEX IF NOT EXISTS idx_login_attempts_user ON login_attempts(username, attempted_at DESC);
CREATE INDEX IF NOT EXISTS idx_uptime_checks_checked ON uptime_checks(checked_at DESC);
CREATE INDEX IF NOT EXISTS idx_offline_sync_logs_user ON offline_sync_logs(user_id, synced_at DESC);
CREATE INDEX IF NOT EXISTS idx_attendance_client_punch ON attendance_records(user_id, client_punch_id);
