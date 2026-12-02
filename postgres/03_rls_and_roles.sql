-- SPDX-License-Identifier: Apache-2.0

-- Create read-only role for Metabase BI analytics
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'readonly_user') THEN
        CREATE ROLE readonly_user LOGIN PASSWORD 'changeme_postgres_readonly_password';
    END IF;
END
$$;

GRANT USAGE ON SCHEMA public TO readonly_user;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO readonly_user;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO readonly_user;

REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON ALL TABLES IN SCHEMA public FROM readonly_user;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM readonly_user;
REVOKE CREATE ON SCHEMA public FROM readonly_user;

-- Create non-superuser application role enforced by Row-Level Security (RLS)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_user') THEN
        CREATE ROLE app_user
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOBYPASSRLS
            LOGIN
            PASSWORD 'changeme_postgres_app_password';
    ELSE
        ALTER ROLE app_user
            WITH NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
    END IF;
END
$$;

GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON
    departments,
    users,
    assets,
    asset_requests,
    telemetry_metrics,
    cloud_pricing,
    finops_recommendations
TO app_user;

-- Immutable ledger: app_user can only SELECT and INSERT (no UPDATE/DELETE/TRUNCATE)
GRANT SELECT, INSERT ON asset_audit_trail TO app_user;
REVOKE UPDATE, DELETE, TRUNCATE ON asset_audit_trail FROM app_user;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;

-- Enable Row-Level Security (RLS) by department_id on assets and asset_requests
-- Backend request sessions must set:
--   SELECT set_config('app.current_role', '<Staff|Lead|IT_Admin|FinOps|System>', true);
--   SELECT set_config('app.current_department_id', '<department-uuid>', true);
-- Fail-closed for app_user when session GUCs are unset.
ALTER TABLE assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE assets FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS assets_department_isolation ON assets;
CREATE POLICY assets_department_isolation ON assets
    FOR ALL
    USING (
        current_user IN ('postgres', 'dxos_admin', 'itasset_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            current_setting('app.current_role', true) IN ('Staff', 'Lead')
            AND department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
        )
    )
    WITH CHECK (
        current_user IN ('postgres', 'dxos_admin', 'itasset_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            current_setting('app.current_role', true) IN ('Staff', 'Lead')
            AND department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
        )
    );

DROP POLICY IF EXISTS assets_readonly_bi_select ON assets;
CREATE POLICY assets_readonly_bi_select ON assets
    FOR SELECT
    TO readonly_user
    USING (TRUE);

ALTER TABLE asset_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE asset_requests FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS asset_requests_department_isolation ON asset_requests;
CREATE POLICY asset_requests_department_isolation ON asset_requests
    FOR ALL
    USING (
        current_user IN ('postgres', 'dxos_admin', 'itasset_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            current_setting('app.current_role', true) IN ('Staff', 'Lead')
            AND department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
        )
    )
    WITH CHECK (
        current_user IN ('postgres', 'dxos_admin', 'itasset_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            current_setting('app.current_role', true) IN ('Staff', 'Lead')
            AND department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
        )
    );

DROP POLICY IF EXISTS asset_requests_readonly_bi_select ON asset_requests;
CREATE POLICY asset_requests_readonly_bi_select ON asset_requests
    FOR SELECT
    TO readonly_user
    USING (TRUE);
