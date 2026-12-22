-- OMS PostgreSQL Schema (Neon PostgreSQL)

CREATE TABLE IF NOT EXISTS offices (
    id VARCHAR(64) PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    code VARCHAR(12) NOT NULL UNIQUE,
    location VARCHAR(150) NOT NULL,
    manager_name VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL,
    phone VARCHAR(40) NOT NULL,
    user_count INTEGER NOT NULL DEFAULT 0,
    employee_count INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    type VARCHAR(30) NOT NULL DEFAULT 'Branch',
    logo_url TEXT,
    logo_public_id VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(64) PRIMARY KEY,
    full_name VARCHAR(150) NOT NULL,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(30) NOT NULL,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    office_name VARCHAR(150) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    avatar_url TEXT,
    avatar_public_id VARCHAR(255),
    email_notifications BOOLEAN NOT NULL DEFAULT TRUE,
    auto_backup BOOLEAN NOT NULL DEFAULT TRUE,
    shift_reminders BOOLEAN NOT NULL DEFAULT TRUE,
    compact_mode BOOLEAN NOT NULL DEFAULT FALSE,
    last_login TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS employees (
    id VARCHAR(64) PRIMARY KEY,
    employee_code VARCHAR(30) NOT NULL UNIQUE,
    full_name VARCHAR(150) NOT NULL,
    designation VARCHAR(120) NOT NULL,
    department VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(40) NOT NULL,
    shift VARCHAR(80) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Active',
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    photo_url TEXT,
    photo_public_id VARCHAR(255),
    document_url TEXT,
    document_public_id VARCHAR(255),
    document_name VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS media_files (
    id VARCHAR(64) PRIMARY KEY,
    file_name VARCHAR(255) NOT NULL,
    file_type VARCHAR(20) NOT NULL,
    content_type VARCHAR(120) NOT NULL,
    file_size BIGINT NOT NULL,
    secure_url TEXT NOT NULL,
    public_id VARCHAR(255) NOT NULL UNIQUE,
    resource_type VARCHAR(30) NOT NULL,
    folder VARCHAR(120),
    entity_type VARCHAR(40),
    entity_id VARCHAR(64),
    uploaded_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS activities (
    id VARCHAR(64) PRIMARY KEY,
    title VARCHAR(180) NOT NULL,
    subtitle VARCHAR(400) NOT NULL,
    actor VARCHAR(120) NOT NULL,
    category VARCHAR(30) NOT NULL,
    scope VARCHAR(30) NOT NULL DEFAULT 'SUPER_ADMIN',
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS attendance_records (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    work_date DATE NOT NULL,
    check_in_time TIMESTAMPTZ,
    check_out_time TIMESTAMPTZ,
    status VARCHAR(30) NOT NULL DEFAULT 'Present',
    notes VARCHAR(255),
    CONSTRAINT uq_attendance_user_date UNIQUE (user_id, work_date)
);

CREATE TABLE IF NOT EXISTS leave_requests (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    leave_type VARCHAR(40) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    days_count INTEGER NOT NULL,
    reason VARCHAR(400) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    attachment_url TEXT,
    attachment_public_id VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS office_tasks (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    assigned_to_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(500),
    due_date DATE,
    priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS office_meetings (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    time_slot VARCHAR(80) NOT NULL,
    location_or_detail VARCHAR(180) NOT NULL,
    meeting_date DATE NOT NULL,
    is_highlighted BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS office_notices (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    detail VARCHAR(500) NOT NULL,
    attachment_url TEXT,
    attachment_public_id VARCHAR(255),
    published_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_offices_status ON offices(status);
CREATE INDEX IF NOT EXISTS idx_users_role_status ON users(role, status);
CREATE INDEX IF NOT EXISTS idx_users_office_id ON users(office_id);
CREATE INDEX IF NOT EXISTS idx_employees_office_id ON employees(office_id);
CREATE INDEX IF NOT EXISTS idx_employees_dept_status ON employees(department, status);
CREATE INDEX IF NOT EXISTS idx_activities_scope_created ON activities(scope, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_media_entity ON media_files(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_attendance_user_date ON attendance_records(user_id, work_date DESC);
CREATE INDEX IF NOT EXISTS idx_leaves_user ON leave_requests(user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_tasks_office ON office_tasks(office_id, status);
CREATE INDEX IF NOT EXISTS idx_meetings_office ON office_meetings(office_id, meeting_date);
CREATE INDEX IF NOT EXISTS idx_notices_office ON office_notices(office_id, published_at DESC);
