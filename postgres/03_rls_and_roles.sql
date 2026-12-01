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

-- Enable Row-Level Security (RLS) by department_id on assets and asset_requests
-- Backend request sessions set:
--   SET LOCAL app.current_department_id = '<department-uuid>';
--   SET LOCAL app.current_role = '<Staff|Lead|IT_Admin|FinOps>';
-- Unset GUCs (both NULL/empty) or superuser/dxos_admin sessions allow migrations and seed scripts.
ALTER TABLE assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE assets FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS assets_department_isolation ON assets;
CREATE POLICY assets_department_isolation ON assets
    FOR ALL
    USING (
        current_user IN ('postgres', 'dxos_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            NULLIF(current_setting('app.current_role', true), '') IS NULL
            AND NULLIF(current_setting('app.current_department_id', true), '') IS NULL
        )
        OR department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
    )
    WITH CHECK (
        current_user IN ('postgres', 'dxos_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            NULLIF(current_setting('app.current_role', true), '') IS NULL
            AND NULLIF(current_setting('app.current_department_id', true), '') IS NULL
        )
        OR department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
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
        current_user IN ('postgres', 'dxos_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            NULLIF(current_setting('app.current_role', true), '') IS NULL
            AND NULLIF(current_setting('app.current_department_id', true), '') IS NULL
        )
        OR department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
    )
    WITH CHECK (
        current_user IN ('postgres', 'dxos_admin')
        OR current_setting('app.current_role', true) IN ('IT_Admin', 'FinOps', 'System')
        OR (
            NULLIF(current_setting('app.current_role', true), '') IS NULL
            AND NULLIF(current_setting('app.current_department_id', true), '') IS NULL
        )
        OR department_id = NULLIF(current_setting('app.current_department_id', true), '')::UUID
    );

DROP POLICY IF EXISTS asset_requests_readonly_bi_select ON asset_requests;
CREATE POLICY asset_requests_readonly_bi_select ON asset_requests
    FOR SELECT
    TO readonly_user
    USING (TRUE);
