-- SPDX-License-Identifier: Apache-2.0

-- Compute SHA-256 hash chain on every insert into asset_audit_trail
CREATE OR REPLACE FUNCTION fn_audit_trail_compute_hash()
RETURNS TRIGGER AS $$
DECLARE
    v_last_hash VARCHAR(64);
    v_canonical_payload TEXT;
BEGIN
    -- Serialize concurrent inserts so the hash chain remains strictly linear
    PERFORM pg_advisory_xact_lock(hashtext('asset_audit_trail_hash_chain'));

    SELECT current_hash
      INTO v_last_hash
      FROM asset_audit_trail
     ORDER BY id DESC
     LIMIT 1;

    NEW.prev_hash := COALESCE(v_last_hash, 'GENESIS');
    NEW.event_id := COALESCE(NEW.event_id, gen_random_uuid());
    NEW.created_at := COALESCE(NEW.created_at, NOW());
    NEW.entity_type := COALESCE(NEW.entity_type, 'asset');
    NEW.payload := COALESCE(NEW.payload, '{}'::jsonb);

    v_canonical_payload := CONCAT_WS(
        '|',
        COALESCE(NEW.prev_hash, 'GENESIS'),
        COALESCE(NEW.event_id::TEXT, ''),
        COALESCE(NEW.asset_id::TEXT, ''),
        COALESCE(NEW.actor_id::TEXT, ''),
        COALESCE(NEW.actor_username, ''),
        COALESCE(NEW.action, ''),
        COALESCE(NEW.entity_type, ''),
        COALESCE(NEW.entity_id, ''),
        COALESCE(NEW.payload::TEXT, '{}'),
        COALESCE(TO_CHAR(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'), '')
    );

    NEW.current_hash := ENCODE(DIGEST(v_canonical_payload, 'sha256'), 'hex');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_audit_trail_compute_hash ON asset_audit_trail;
CREATE TRIGGER trg_audit_trail_compute_hash
    BEFORE INSERT ON asset_audit_trail
    FOR EACH ROW
    EXECUTE FUNCTION fn_audit_trail_compute_hash();

-- Enforce append-only immutability by blocking UPDATE and DELETE statements
CREATE OR REPLACE FUNCTION fn_audit_trail_immutable()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'asset_audit_trail is append-only and immutable: % operations are forbidden', TG_OP
        USING ERRCODE = 'insufficient_privilege';
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_audit_trail_immutable ON asset_audit_trail;
CREATE TRIGGER trg_audit_trail_immutable
    BEFORE UPDATE OR DELETE ON asset_audit_trail
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_audit_trail_immutable();
