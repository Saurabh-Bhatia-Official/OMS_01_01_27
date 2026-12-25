-- V12 Migration: Subscription, Licensing, Seat Billing & Provider-Independent Payment Transactions
-- Strictly additive & idempotent. Does NOT modify V1-V11 or any unrelated module schema.

-- 1. Enhance subscription_plans with description, duration, features, image_url & updated_at
ALTER TABLE subscription_plans ADD COLUMN IF NOT EXISTS description VARCHAR(500);
ALTER TABLE subscription_plans ADD COLUMN IF NOT EXISTS duration_days INTEGER NOT NULL DEFAULT 30;
ALTER TABLE subscription_plans ADD COLUMN IF NOT EXISTS features VARCHAR(1000);
ALTER TABLE subscription_plans ADD COLUMN IF NOT EXISTS image_url VARCHAR(500);
ALTER TABLE subscription_plans ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- 2. Enhance company_subscriptions with expiry_date, payment_status & created_at
ALTER TABLE company_subscriptions ADD COLUMN IF NOT EXISTS expiry_date DATE;
ALTER TABLE company_subscriptions ADD COLUMN IF NOT EXISTS payment_status VARCHAR(30) NOT NULL DEFAULT 'PENDING';
ALTER TABLE company_subscriptions ADD COLUMN IF NOT EXISTS created_at TIMESTAMPTZ NOT NULL DEFAULT NOW();

-- 3. Enhance billing_invoices with due_date, payment_transaction_id & pdf_url
ALTER TABLE billing_invoices ADD COLUMN IF NOT EXISTS due_date DATE;
ALTER TABLE billing_invoices ADD COLUMN IF NOT EXISTS payment_transaction_id VARCHAR(64);
ALTER TABLE billing_invoices ADD COLUMN IF NOT EXISTS pdf_url VARCHAR(500);

-- 4. Provider-independent payment transactions ledger
CREATE TABLE IF NOT EXISTS payment_transactions (
    id VARCHAR(64) PRIMARY KEY,
    subscription_id VARCHAR(64) REFERENCES company_subscriptions(id) ON DELETE SET NULL,
    invoice_id VARCHAR(64) REFERENCES billing_invoices(id) ON DELETE SET NULL,
    provider VARCHAR(40) NOT NULL,
    provider_order_id VARCHAR(150) NOT NULL UNIQUE,
    provider_payment_id VARCHAR(150) UNIQUE,
    provider_signature VARCHAR(300),
    amount NUMERIC(12,2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'INR',
    status VARCHAR(30) NOT NULL DEFAULT 'CREATED',
    payment_method VARCHAR(60),
    failure_code VARCHAR(80),
    failure_reason VARCHAR(500),
    receipt VARCHAR(80),
    idempotency_key VARCHAR(120) UNIQUE,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    metadata_json TEXT,
    created_by VARCHAR(100),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    verified_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Idempotent webhook events log (prevents duplicate webhook processing)
CREATE TABLE IF NOT EXISTS payment_webhook_events (
    id VARCHAR(64) PRIMARY KEY,
    provider VARCHAR(40) NOT NULL,
    event_id VARCHAR(150) NOT NULL,
    event_type VARCHAR(100) NOT NULL,
    processed BOOLEAN NOT NULL DEFAULT FALSE,
    payload_summary VARCHAR(500),
    received_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (provider, event_id)
);

-- 6. Indexes for efficient lookups & uniqueness checks
CREATE INDEX IF NOT EXISTS idx_subscription_plans_active ON subscription_plans(is_active, monthly_price ASC);
CREATE INDEX IF NOT EXISTS idx_company_subscriptions_status ON company_subscriptions(status, renewal_date);
CREATE INDEX IF NOT EXISTS idx_billing_invoices_status ON billing_invoices(status, issued_at DESC);
CREATE INDEX IF NOT EXISTS idx_billing_invoices_sub ON billing_invoices(subscription_id, issued_at DESC);
CREATE INDEX IF NOT EXISTS idx_payment_tx_subscription ON payment_transactions(subscription_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payment_tx_invoice ON payment_transactions(invoice_id);
CREATE INDEX IF NOT EXISTS idx_payment_tx_status ON payment_transactions(status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payment_webhook_provider_event ON payment_webhook_events(provider, event_id);
