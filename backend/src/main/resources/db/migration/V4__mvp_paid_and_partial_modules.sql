CREATE TABLE IF NOT EXISTS module_records (
    id VARCHAR(64) PRIMARY KEY,
    module_key VARCHAR(80) NOT NULL,
    module_name VARCHAR(150) NOT NULL,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(2000),
    status VARCHAR(40) NOT NULL DEFAULT 'Open',
    priority VARCHAR(30) NOT NULL DEFAULT 'Medium',
    office_id VARCHAR(64),
    assignee VARCHAR(150),
    owner VARCHAR(150),
    due_date DATE,
    metadata TEXT,
    created_by VARCHAR(150),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_module_records_module ON module_records(module_key, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_module_records_office ON module_records(office_id, status);

CREATE TABLE IF NOT EXISTS audit_events (
    id VARCHAR(64) PRIMARY KEY,
    entity_type VARCHAR(80) NOT NULL,
    entity_id VARCHAR(64),
    action VARCHAR(40) NOT NULL,
    actor VARCHAR(150),
    office_id VARCHAR(64),
    details TEXT,
    ip_address VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_audit_events_created ON audit_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_events_entity ON audit_events(entity_type, entity_id);

ALTER TABLE users ADD COLUMN IF NOT EXISTS two_factor_enabled BOOLEAN NOT NULL DEFAULT FALSE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS ip_allowlist TEXT;

ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS leave_policy VARCHAR(40) NOT NULL DEFAULT 'Casual';
ALTER TABLE leave_requests ADD COLUMN IF NOT EXISTS accrual_amount NUMERIC(10,2) NOT NULL DEFAULT 0;
