-- V3 Migration: Complete 14 Partially Built Free & Paid Modules

-- Module 04: Employee reporting manager mapping
ALTER TABLE employees ADD COLUMN IF NOT EXISTS reporting_manager_id VARCHAR(64);
ALTER TABLE employees ADD COLUMN IF NOT EXISTS reporting_manager_name VARCHAR(150);

-- Modules 05 & 47: Punctuality tracking & Offline sync metadata
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS late_minutes INTEGER NOT NULL DEFAULT 0;
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS sync_source VARCHAR(20) NOT NULL DEFAULT 'ONLINE';
ALTER TABLE attendance_records ADD COLUMN IF NOT EXISTS client_punch_id VARCHAR(100);

-- Module 09: Virtual video links, participants & reminders
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS meeting_type VARCHAR(20) NOT NULL DEFAULT 'In-Person';
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS video_link TEXT;
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS participants VARCHAR(500);
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS participant_count INTEGER NOT NULL DEFAULT 0;
ALTER TABLE office_meetings ADD COLUMN IF NOT EXISTS reminder_minutes INTEGER NOT NULL DEFAULT 15;

-- Module 10: Notice category tagging
ALTER TABLE office_notices ADD COLUMN IF NOT EXISTS category VARCHAR(40) NOT NULL DEFAULT 'General';

-- Module 12: Self-service profile, emergency contacts & password metadata
ALTER TABLE users ADD COLUMN IF NOT EXISTS phone VARCHAR(40);
ALTER TABLE users ADD COLUMN IF NOT EXISTS job_title VARCHAR(120);
ALTER TABLE users ADD COLUMN IF NOT EXISTS emergency_contact_name VARCHAR(150);
ALTER TABLE users ADD COLUMN IF NOT EXISTS emergency_contact_phone VARCHAR(40);
ALTER TABLE users ADD COLUMN IF NOT EXISTS password_updated_at TIMESTAMPTZ;

-- Module 02 & 46: Organization working calendar, weekend rules, defaults & retention
CREATE TABLE IF NOT EXISTS organization_settings (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    organization_name VARCHAR(150) NOT NULL DEFAULT 'OMS Enterprise',
    working_days VARCHAR(60) NOT NULL DEFAULT 'MON,TUE,WED,THU,FRI',
    weekend_days VARCHAR(40) NOT NULL DEFAULT 'SAT,SUN',
    default_shift_start VARCHAR(10) NOT NULL DEFAULT '09:00',
    default_shift_end VARCHAR(10) NOT NULL DEFAULT '17:30',
    grace_period_minutes INTEGER NOT NULL DEFAULT 15,
    half_day_threshold_minutes INTEGER NOT NULL DEFAULT 120,
    default_casual_leaves INTEGER NOT NULL DEFAULT 10,
    default_sick_leaves INTEGER NOT NULL DEFAULT 6,
    timezone VARCHAR(60) NOT NULL DEFAULT 'Asia/Kolkata',
    backup_retention_days INTEGER NOT NULL DEFAULT 30,
    auto_daily_backup BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by VARCHAR(100),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Modules 02 & 07: Holiday Calendar
CREATE TABLE IF NOT EXISTS holidays (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    holiday_date DATE NOT NULL,
    name VARCHAR(150) NOT NULL,
    holiday_type VARCHAR(40) NOT NULL DEFAULT 'Public',
    description VARCHAR(300),
    is_optional BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 06: Shift Definitions & Coverage Roster
CREATE TABLE IF NOT EXISTS shift_definitions (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL,
    shift_type VARCHAR(30) NOT NULL DEFAULT 'Standard',
    start_time VARCHAR(10) NOT NULL DEFAULT '09:00',
    end_time VARCHAR(10) NOT NULL DEFAULT '17:30',
    grace_period_minutes INTEGER NOT NULL DEFAULT 15,
    half_day_threshold_minutes INTEGER NOT NULL DEFAULT 120,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS shift_roster (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    shift_id VARCHAR(64) NOT NULL REFERENCES shift_definitions(id) ON DELETE CASCADE,
    roster_date DATE NOT NULL,
    coverage_status VARCHAR(30) NOT NULL DEFAULT 'Scheduled',
    notes VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 15 & 47: Real-time In-App Notifications
CREATE TABLE IF NOT EXISTS notifications (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    message VARCHAR(500) NOT NULL,
    category VARCHAR(40) NOT NULL DEFAULT 'SYSTEM',
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    reference_type VARCHAR(40),
    reference_id VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 16: Granular Roles & Permissions (RBAC)
CREATE TABLE IF NOT EXISTS role_permissions (
    id VARCHAR(64) PRIMARY KEY,
    role_name VARCHAR(60) NOT NULL,
    module_name VARCHAR(60) NOT NULL,
    can_view BOOLEAN NOT NULL DEFAULT TRUE,
    can_create BOOLEAN NOT NULL DEFAULT FALSE,
    can_edit BOOLEAN NOT NULL DEFAULT FALSE,
    can_approve BOOLEAN NOT NULL DEFAULT FALSE,
    can_delete BOOLEAN NOT NULL DEFAULT FALSE,
    branch_scoped BOOLEAN NOT NULL DEFAULT TRUE,
    is_custom BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_role_module UNIQUE (role_name, module_name)
);

-- Module 46: System Backup, Recovery & Retention
CREATE TABLE IF NOT EXISTS system_backups (
    id VARCHAR(64) PRIMARY KEY,
    backup_name VARCHAR(180) NOT NULL,
    backup_type VARCHAR(30) NOT NULL DEFAULT 'MANUAL',
    record_count INTEGER NOT NULL DEFAULT 0,
    size_bytes BIGINT NOT NULL DEFAULT 0,
    checksum VARCHAR(128) NOT NULL,
    snapshot_json TEXT NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'COMPLETED',
    created_by VARCHAR(100),
    retention_days INTEGER NOT NULL DEFAULT 30,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_holidays_date ON holidays(holiday_date);
CREATE INDEX IF NOT EXISTS idx_shift_roster_office_date ON shift_roster(office_id, roster_date);
CREATE INDEX IF NOT EXISTS idx_notifications_user_read ON notifications(user_id, is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_role_permissions_role ON role_permissions(role_name);
CREATE INDEX IF NOT EXISTS idx_system_backups_created ON system_backups(created_at DESC);
