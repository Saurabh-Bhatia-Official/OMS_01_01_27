-- V11 Migration: Configurable Statutory Rules for Payroll & Cross-Module Integrations

CREATE TABLE IF NOT EXISTS payroll_statutory_rules (
    id VARCHAR(64) PRIMARY KEY,
    office_id VARCHAR(64) REFERENCES offices(id) ON DELETE CASCADE,
    jurisdiction VARCHAR(80) NOT NULL,
    rule_name VARCHAR(120) NOT NULL,
    pf_rate_percent NUMERIC(6,2) NOT NULL DEFAULT 0.00,
    professional_tax_flat NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    tax_rate_percent NUMERIC(6,2) NOT NULL DEFAULT 0.00,
    overtime_hourly_rate NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    standard_work_days_per_month INTEGER NOT NULL DEFAULT 22,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE payslips ADD COLUMN IF NOT EXISTS overtime_hours NUMERIC(8,2) NOT NULL DEFAULT 0.00;
ALTER TABLE payslips ADD COLUMN IF NOT EXISTS overtime_pay NUMERIC(14,2) NOT NULL DEFAULT 0.00;
ALTER TABLE payslips ADD COLUMN IF NOT EXISTS bonus_amount NUMERIC(14,2) NOT NULL DEFAULT 0.00;
ALTER TABLE payslips ADD COLUMN IF NOT EXISTS statutory_rule_id VARCHAR(64);

ALTER TABLE helpdesk_tickets ADD COLUMN IF NOT EXISTS asset_id VARCHAR(64) REFERENCES office_assets(id) ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_statutory_rules_office ON payroll_statutory_rules(office_id, is_active);
CREATE INDEX IF NOT EXISTS idx_helpdesk_asset ON helpdesk_tickets(asset_id);
