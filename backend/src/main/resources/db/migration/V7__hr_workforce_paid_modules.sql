-- V7 Migration: HR & Workforce Paid Modules (17-26)

-- Module 17: Geo-Fenced & Biometric Attendance
CREATE TABLE IF NOT EXISTS office_geofences (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    latitude DOUBLE PRECISION NOT NULL,
    longitude DOUBLE PRECISION NOT NULL,
    radius_meters INTEGER NOT NULL DEFAULT 150,
    is_enforced BOOLEAN NOT NULL DEFAULT TRUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS biometric_devices (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    device_name VARCHAR(120) NOT NULL,
    serial_number VARCHAR(100) NOT NULL UNIQUE,
    vendor VARCHAR(80) NOT NULL,
    endpoint_url VARCHAR(255),
    status VARCHAR(30) NOT NULL DEFAULT 'OFFLINE',
    last_sync_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS biometric_logs (
    id VARCHAR(64) PRIMARY KEY,
    device_id VARCHAR(64) REFERENCES biometric_devices(id) ON DELETE SET NULL,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    employee_code VARCHAR(40) NOT NULL,
    punch_type VARCHAR(20) NOT NULL,
    punch_time TIMESTAMPTZ NOT NULL,
    verification_mode VARCHAR(30) NOT NULL DEFAULT 'FINGERPRINT',
    sync_status VARCHAR(20) NOT NULL DEFAULT 'RECEIVED',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 18: Hybrid & Remote Work Management
CREATE TABLE IF NOT EXISTS work_mode_policies (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    default_mode VARCHAR(20) NOT NULL DEFAULT 'HYBRID',
    max_remote_days_per_week INTEGER NOT NULL DEFAULT 2,
    requires_approval BOOLEAN NOT NULL DEFAULT TRUE,
    core_office_days VARCHAR(60) DEFAULT 'TUE,WED',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS remote_work_requests (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    work_mode VARCHAR(20) NOT NULL DEFAULT 'REMOTE',
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    days_count INTEGER NOT NULL DEFAULT 1,
    reason VARCHAR(400) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    reviewed_by VARCHAR(100),
    reviewer_remarks VARCHAR(300),
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 19: Advanced Leave Policies & Accruals
CREATE TABLE IF NOT EXISTS leave_policies (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    leave_type_name VARCHAR(60) NOT NULL,
    annual_quota NUMERIC(6,2) NOT NULL DEFAULT 12.00,
    accrual_frequency VARCHAR(20) NOT NULL DEFAULT 'MONTHLY',
    accrual_rate NUMERIC(6,2) NOT NULL DEFAULT 1.00,
    max_carry_forward NUMERIC(6,2) NOT NULL DEFAULT 5.00,
    min_tenure_days INTEGER NOT NULL DEFAULT 0,
    max_consecutive_days INTEGER NOT NULL DEFAULT 15,
    encashable BOOLEAN NOT NULL DEFAULT FALSE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS leave_accruals (
    id VARCHAR(64) PRIMARY KEY,
    policy_id VARCHAR(64) NOT NULL REFERENCES leave_policies(id) ON DELETE CASCADE,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    period_label VARCHAR(20) NOT NULL,
    accrued_days NUMERIC(6,2) NOT NULL DEFAULT 0.00,
    carried_forward_days NUMERIC(6,2) NOT NULL DEFAULT 0.00,
    notes VARCHAR(255),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_leave_accrual_user_policy_period UNIQUE (policy_id, user_id, period_label)
);

-- Module 20: Project & Sprint Workspace
CREATE TABLE IF NOT EXISTS projects (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    description VARCHAR(500),
    lead_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    team_members VARCHAR(1000),
    status VARCHAR(30) NOT NULL DEFAULT 'Active',
    start_date DATE,
    target_end_date DATE,
    progress_percent INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS sprints (
    id VARCHAR(64) PRIMARY KEY,
    project_id VARCHAR(64) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    goal VARCHAR(400),
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status VARCHAR(25) NOT NULL DEFAULT 'Planned',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS project_tasks (
    id VARCHAR(64) PRIMARY KEY,
    project_id VARCHAR(64) NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    sprint_id VARCHAR(64) REFERENCES sprints(id) ON DELETE SET NULL,
    assignee_user_id VARCHAR(64) REFERENCES users(id) ON DELETE SET NULL,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(500),
    priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
    status VARCHAR(25) NOT NULL DEFAULT 'Todo',
    story_points INTEGER NOT NULL DEFAULT 1,
    due_date DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 21: Timesheets & Work-Hour Logging
CREATE TABLE IF NOT EXISTS timesheets (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    project_id VARCHAR(64) REFERENCES projects(id) ON DELETE SET NULL,
    work_date DATE NOT NULL,
    hours_logged NUMERIC(5,2) NOT NULL,
    billable BOOLEAN NOT NULL DEFAULT TRUE,
    description VARCHAR(400) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Draft',
    approved_by VARCHAR(100),
    reviewer_remarks VARCHAR(300),
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 22: Employee Onboarding & Offboarding
CREATE TABLE IF NOT EXISTS onboarding_workflows (
    id VARCHAR(64) PRIMARY KEY,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    workflow_type VARCHAR(20) NOT NULL DEFAULT 'ONBOARDING',
    target_date DATE NOT NULL,
    owner_username VARCHAR(100),
    status VARCHAR(25) NOT NULL DEFAULT 'In Progress',
    progress_percent INTEGER NOT NULL DEFAULT 0,
    notes VARCHAR(500),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS onboarding_tasks (
    id VARCHAR(64) PRIMARY KEY,
    workflow_id VARCHAR(64) NOT NULL REFERENCES onboarding_workflows(id) ON DELETE CASCADE,
    title VARCHAR(180) NOT NULL,
    category VARCHAR(40) NOT NULL DEFAULT 'HR',
    assigned_to VARCHAR(120),
    due_date DATE,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    completed_by VARCHAR(100),
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS offboarding_records (
    id VARCHAR(64) PRIMARY KEY,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    resignation_date DATE NOT NULL,
    last_working_day DATE NOT NULL,
    reason VARCHAR(400),
    exit_interview_notes VARCHAR(600),
    asset_clearance_done BOOLEAN NOT NULL DEFAULT FALSE,
    it_access_revoked BOOLEAN NOT NULL DEFAULT FALSE,
    final_settlement_done BOOLEAN NOT NULL DEFAULT FALSE,
    status VARCHAR(25) NOT NULL DEFAULT 'Initiated',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 23: Performance Appraisals & OKRs
CREATE TABLE IF NOT EXISTS performance_reviews (
    id VARCHAR(64) PRIMARY KEY,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    reviewer_username VARCHAR(100) NOT NULL,
    cycle_name VARCHAR(80) NOT NULL,
    self_rating NUMERIC(3,2),
    manager_rating NUMERIC(3,2),
    final_rating NUMERIC(3,2),
    strengths VARCHAR(500),
    improvement_areas VARCHAR(500),
    comments VARCHAR(600),
    status VARCHAR(25) NOT NULL DEFAULT 'Draft',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS okr_objectives (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    employee_id VARCHAR(64) REFERENCES employees(id) ON DELETE SET NULL,
    title VARCHAR(200) NOT NULL,
    description VARCHAR(500),
    period_label VARCHAR(40) NOT NULL,
    progress_percent INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(25) NOT NULL DEFAULT 'On Track',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS okr_key_results (
    id VARCHAR(64) PRIMARY KEY,
    objective_id VARCHAR(64) NOT NULL REFERENCES okr_objectives(id) ON DELETE CASCADE,
    title VARCHAR(200) NOT NULL,
    target_value NUMERIC(12,2) NOT NULL DEFAULT 100.00,
    current_value NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    unit VARCHAR(30) NOT NULL DEFAULT '%',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 24: Training & Compliance Learning
CREATE TABLE IF NOT EXISTS training_courses (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    code VARCHAR(30) NOT NULL UNIQUE,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(500),
    category VARCHAR(60) NOT NULL DEFAULT 'Compliance',
    duration_hours NUMERIC(5,2) NOT NULL DEFAULT 1.00,
    is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
    pass_score INTEGER NOT NULL DEFAULT 70,
    content_url TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS training_enrollments (
    id VARCHAR(64) PRIMARY KEY,
    course_id VARCHAR(64) NOT NULL REFERENCES training_courses(id) ON DELETE CASCADE,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    status VARCHAR(25) NOT NULL DEFAULT 'Enrolled',
    progress_percent INTEGER NOT NULL DEFAULT 0,
    assessment_score INTEGER,
    due_date DATE,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_training_course_employee UNIQUE (course_id, employee_id)
);

-- Module 25: Payroll Processing & Salary Structures
CREATE TABLE IF NOT EXISTS salary_structures (
    id VARCHAR(64) PRIMARY KEY,
    employee_id VARCHAR(64) NOT NULL UNIQUE REFERENCES employees(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    basic_salary NUMERIC(14,2) NOT NULL,
    hra NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    special_allowance NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    transport_allowance NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    pf_deduction NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    tax_deduction NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    other_deductions NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    effective_from DATE NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS payroll_runs (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    payroll_month VARCHAR(7) NOT NULL,
    total_employees INTEGER NOT NULL DEFAULT 0,
    total_gross NUMERIC(16,2) NOT NULL DEFAULT 0.00,
    total_deductions NUMERIC(16,2) NOT NULL DEFAULT 0.00,
    total_net NUMERIC(16,2) NOT NULL DEFAULT 0.00,
    status VARCHAR(25) NOT NULL DEFAULT 'Draft',
    processed_by VARCHAR(100),
    finalized_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_payroll_office_month UNIQUE (office_id, payroll_month)
);

CREATE TABLE IF NOT EXISTS payslips (
    id VARCHAR(64) PRIMARY KEY,
    payroll_run_id VARCHAR(64) NOT NULL REFERENCES payroll_runs(id) ON DELETE CASCADE,
    employee_id VARCHAR(64) NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    payroll_month VARCHAR(7) NOT NULL,
    basic_salary NUMERIC(14,2) NOT NULL,
    allowances NUMERIC(14,2) NOT NULL,
    gross_salary NUMERIC(14,2) NOT NULL,
    deductions NUMERIC(14,2) NOT NULL,
    net_salary NUMERIC(14,2) NOT NULL,
    unpaid_leave_days INTEGER NOT NULL DEFAULT 0,
    leave_deduction NUMERIC(14,2) NOT NULL DEFAULT 0.00,
    status VARCHAR(25) NOT NULL DEFAULT 'Generated',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_payslip_run_employee UNIQUE (payroll_run_id, employee_id)
);

-- Module 26: Employee Expense & Reimbursement
CREATE TABLE IF NOT EXISTS expense_claims (
    id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    category VARCHAR(60) NOT NULL,
    title VARCHAR(180) NOT NULL,
    description VARCHAR(500),
    amount NUMERIC(12,2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    expense_date DATE NOT NULL,
    receipt_url TEXT,
    receipt_public_id VARCHAR(255),
    status VARCHAR(25) NOT NULL DEFAULT 'Pending',
    reviewed_by VARCHAR(100),
    reviewer_remarks VARCHAR(300),
    reviewed_at TIMESTAMPTZ,
    reimbursed_at TIMESTAMPTZ,
    payment_reference VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_geofences_office ON office_geofences(office_id);
CREATE INDEX IF NOT EXISTS idx_biometric_logs_office ON biometric_logs(office_id, punch_time DESC);
CREATE INDEX IF NOT EXISTS idx_remote_work_user ON remote_work_requests(user_id, start_date DESC);
CREATE INDEX IF NOT EXISTS idx_project_tasks_project ON project_tasks(project_id, status);
CREATE INDEX IF NOT EXISTS idx_timesheets_user_date ON timesheets(user_id, work_date DESC);
CREATE INDEX IF NOT EXISTS idx_onboarding_emp ON onboarding_workflows(employee_id);
CREATE INDEX IF NOT EXISTS idx_perf_reviews_emp ON performance_reviews(employee_id);
CREATE INDEX IF NOT EXISTS idx_payslips_emp ON payslips(employee_id, payroll_month DESC);
CREATE INDEX IF NOT EXISTS idx_expenses_user ON expense_claims(user_id, status);
