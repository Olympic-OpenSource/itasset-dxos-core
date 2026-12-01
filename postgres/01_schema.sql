-- SPDX-License-Identifier: Apache-2.0

-- Enable cryptographic functions (digest, gen_random_uuid)
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Dedicated schema for Keycloak to keep domain tables isolated in public
CREATE SCHEMA IF NOT EXISTS keycloak;

-- 1. Departments
CREATE TABLE IF NOT EXISTS departments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    budget_limit NUMERIC(14, 2) NOT NULL DEFAULT 0.00,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Users
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    keycloak_sub VARCHAR(128) UNIQUE,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    full_name VARCHAR(200),
    role VARCHAR(50) NOT NULL CHECK (role IN ('Staff', 'Lead', 'IT_Admin', 'FinOps')),
    department_id UUID REFERENCES departments(id) ON DELETE SET NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Assets
CREATE TABLE IF NOT EXISTS assets (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    asset_tag VARCHAR(64) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    asset_type VARCHAR(50) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'available',
    serial_or_external_id VARCHAR(200),
    department_id UUID REFERENCES departments(id) ON DELETE SET NULL,
    assigned_to UUID REFERENCES users(id) ON DELETE SET NULL,
    specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    monthly_cost NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    currency VARCHAR(10) NOT NULL DEFAULT 'USD',
    purchased_at DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Asset Requests
CREATE TABLE IF NOT EXISTS asset_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    department_id UUID REFERENCES departments(id) ON DELETE SET NULL,
    asset_id UUID REFERENCES assets(id) ON DELETE SET NULL,
    request_type VARCHAR(50) NOT NULL,
    requested_specs JSONB NOT NULL DEFAULT '{}'::jsonb,
    justification TEXT,
    status VARCHAR(50) NOT NULL DEFAULT 'pending',
    approver_id UUID REFERENCES users(id) ON DELETE SET NULL,
    approved_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 5. Telemetry Metrics
CREATE TABLE IF NOT EXISTS telemetry_metrics (
    id BIGSERIAL PRIMARY KEY,
    asset_id UUID NOT NULL REFERENCES assets(id) ON DELETE CASCADE,
    metric_name VARCHAR(100) NOT NULL,
    metric_value DOUBLE PRECISION NOT NULL,
    unit VARCHAR(32),
    labels JSONB NOT NULL DEFAULT '{}'::jsonb,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. Cloud Pricing Catalog
CREATE TABLE IF NOT EXISTS cloud_pricing (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    provider VARCHAR(50) NOT NULL,
    region VARCHAR(80) NOT NULL,
    instance_type VARCHAR(100) NOT NULL,
    vcpu INTEGER,
    memory_gb NUMERIC(8, 2),
    hourly_price NUMERIC(12, 6) NOT NULL,
    monthly_price NUMERIC(12, 2) NOT NULL,
    currency VARCHAR(10) NOT NULL DEFAULT 'USD',
    effective_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    UNIQUE (provider, region, instance_type)
);

-- 7. FinOps Recommendations
CREATE TABLE IF NOT EXISTS finops_recommendations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    asset_id UUID REFERENCES assets(id) ON DELETE CASCADE,
    recommendation_type VARCHAR(80) NOT NULL,
    current_monthly_cost NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    estimated_monthly_savings NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    confidence_score NUMERIC(4, 3),
    rationale TEXT,
    ai_model VARCHAR(100),
    status VARCHAR(50) NOT NULL DEFAULT 'open',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ
);

-- 8. Immutable SHA-256 Chained Asset Audit Trail
CREATE TABLE IF NOT EXISTS asset_audit_trail (
    id BIGSERIAL PRIMARY KEY,
    event_id UUID NOT NULL DEFAULT gen_random_uuid(),
    asset_id UUID REFERENCES assets(id) ON DELETE SET NULL,
    actor_id UUID REFERENCES users(id) ON DELETE SET NULL,
    actor_username VARCHAR(100),
    action VARCHAR(80) NOT NULL,
    entity_type VARCHAR(80) NOT NULL DEFAULT 'asset',
    entity_id VARCHAR(128),
    payload JSONB NOT NULL DEFAULT '{}'::jsonb,
    prev_hash VARCHAR(64) NOT NULL,
    current_hash VARCHAR(64) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Operational indexes
CREATE INDEX IF NOT EXISTS idx_users_department ON users(department_id);
CREATE INDEX IF NOT EXISTS idx_assets_department ON assets(department_id);
CREATE INDEX IF NOT EXISTS idx_assets_assigned_to ON assets(assigned_to);
CREATE INDEX IF NOT EXISTS idx_asset_requests_department ON asset_requests(department_id);
CREATE INDEX IF NOT EXISTS idx_asset_requests_status ON asset_requests(status);
CREATE INDEX IF NOT EXISTS idx_telemetry_asset_time ON telemetry_metrics(asset_id, recorded_at DESC);
CREATE INDEX IF NOT EXISTS idx_finops_rec_asset_status ON finops_recommendations(asset_id, status);
CREATE INDEX IF NOT EXISTS idx_audit_trail_asset_time ON asset_audit_trail(asset_id, created_at DESC);
