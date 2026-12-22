-- V9 Migration: Enterprise Alerts, KPIs, Import, Forecasting, Billing & Multi-Company (39, 41, 42, 48-50)

-- Module 39: Automated Multi-Channel Alerts
CREATE TABLE IF NOT EXISTS alert_rules (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    event_type VARCHAR(60) NOT NULL,
    channel VARCHAR(20) NOT NULL DEFAULT 'IN_APP',
    recipient_role VARCHAR(50),
    recipient_address VARCHAR(180),
    schedule_cron VARCHAR(60),
    threshold_value INTEGER,
    is_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS alert_logs (
    id VARCHAR(64) PRIMARY KEY,
    rule_id VARCHAR(64) REFERENCES alert_rules(id) ON DELETE SET NULL,
    channel VARCHAR(20) NOT NULL,
    recipient VARCHAR(180) NOT NULL,
    subject VARCHAR(200) NOT NULL,
    body VARCHAR(600) NOT NULL,
    delivery_status VARCHAR(30) NOT NULL,
    error_message VARCHAR(300),
    sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 41: Custom Executive KPI Dashboards
CREATE TABLE IF NOT EXISTS kpi_definitions (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    name VARCHAR(150) NOT NULL,
    metric_key VARCHAR(60) NOT NULL,
    category VARCHAR(50) NOT NULL DEFAULT 'Workforce',
    target_value NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    unit VARCHAR(30) NOT NULL DEFAULT '%',
    period VARCHAR(30) NOT NULL DEFAULT 'This Month',
    is_pinned BOOLEAN NOT NULL DEFAULT TRUE,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 42: Bulk Data Import & Migration
CREATE TABLE IF NOT EXISTS data_import_jobs (
    id VARCHAR(64) PRIMARY KEY,
    entity_type VARCHAR(40) NOT NULL,
    file_name VARCHAR(255) NOT NULL,
    total_rows INTEGER NOT NULL DEFAULT 0,
    success_rows INTEGER NOT NULL DEFAULT 0,
    failed_rows INTEGER NOT NULL DEFAULT 0,
    duplicate_rows INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(25) NOT NULL DEFAULT 'COMPLETED',
    imported_by VARCHAR(100) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS data_import_errors (
    id VARCHAR(64) PRIMARY KEY,
    job_id VARCHAR(64) NOT NULL REFERENCES data_import_jobs(id) ON DELETE CASCADE,
    row_number INTEGER NOT NULL,
    raw_identifier VARCHAR(150),
    error_message VARCHAR(400) NOT NULL
);

-- Module 48: Shift & Workforce Capacity Forecasting
CREATE TABLE IF NOT EXISTS workforce_forecasts (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) NOT NULL REFERENCES offices(id) ON DELETE CASCADE,
    department VARCHAR(100) NOT NULL,
    forecast_date DATE NOT NULL,
    shift_name VARCHAR(80),
    required_headcount INTEGER NOT NULL,
    scheduled_headcount INTEGER NOT NULL DEFAULT 0,
    available_headcount INTEGER NOT NULL DEFAULT 0,
    gap_count INTEGER NOT NULL DEFAULT 0,
    notes VARCHAR(300),
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Module 49: Subscription, Licensing & Seat Billing
CREATE TABLE IF NOT EXISTS subscription_plans (
    id VARCHAR(64) PRIMARY KEY,
    plan_code VARCHAR(40) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    monthly_price NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    annual_price NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    max_seats INTEGER NOT NULL DEFAULT 25,
    max_offices INTEGER NOT NULL DEFAULT 1,
    modules_included VARCHAR(500) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS company_subscriptions (
    id VARCHAR(64) PRIMARY KEY,
    plan_id VARCHAR(64) NOT NULL REFERENCES subscription_plans(id),
    organization_name VARCHAR(150) NOT NULL,
    billing_cycle VARCHAR(20) NOT NULL DEFAULT 'MONTHLY',
    seats_purchased INTEGER NOT NULL DEFAULT 25,
    seats_used INTEGER NOT NULL DEFAULT 0,
    status VARCHAR(25) NOT NULL DEFAULT 'ACTIVE',
    start_date DATE NOT NULL,
    renewal_date DATE NOT NULL,
    payment_provider VARCHAR(40) DEFAULT 'STRIPE',
    external_subscription_id VARCHAR(150),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS billing_invoices (
    id VARCHAR(64) PRIMARY KEY,
    subscription_id VARCHAR(64) NOT NULL REFERENCES company_subscriptions(id) ON DELETE CASCADE,
    invoice_number VARCHAR(50) NOT NULL UNIQUE,
    amount NUMERIC(12,2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    billing_period VARCHAR(40) NOT NULL,
    status VARCHAR(25) NOT NULL DEFAULT 'PENDING',
    payment_reference VARCHAR(120),
    issued_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    paid_at TIMESTAMPTZ
);

-- Module 50: Multi-Company & Group Governance
CREATE TABLE IF NOT EXISTS company_groups (
    id VARCHAR(64) PRIMARY KEY,
    code VARCHAR(40) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    description VARCHAR(400),
    headquarters_location VARCHAR(150),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS companies (
    id VARCHAR(64) PRIMARY KEY,
    group_id VARCHAR(64) REFERENCES company_groups(id) ON DELETE SET NULL,
    code VARCHAR(40) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    legal_name VARCHAR(200),
    tax_id VARCHAR(80),
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    country VARCHAR(80) NOT NULL DEFAULT 'India',
    primary_office_id VARCHAR(64) REFERENCES offices(id) ON DELETE SET NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS company_user_assignments (
    id VARCHAR(64) PRIMARY KEY,
    company_id VARCHAR(64) NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    user_id VARCHAR(64) NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    role_in_company VARCHAR(50) NOT NULL DEFAULT 'Member',
    is_primary BOOLEAN NOT NULL DEFAULT FALSE,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_company_user UNIQUE (company_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_alert_logs_sent ON alert_logs(sent_at DESC);
CREATE INDEX IF NOT EXISTS idx_import_jobs_created ON data_import_jobs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_forecasts_office_date ON workforce_forecasts(office_id, forecast_date);
CREATE INDEX IF NOT EXISTS idx_companies_group ON companies(group_id);
CREATE INDEX IF NOT EXISTS idx_company_user_user ON company_user_assignments(user_id);
