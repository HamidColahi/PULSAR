-- FUNCTION: pulsar.fn_sync_data_model(character varying, bigint)

CREATE OR REPLACE FUNCTION pulsar.fn_sync_data_model(
	p_schema_name character varying,
	p_pb_id bigint)
    RETURNS jsonb
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_table record;
    v_column record;
    v_data_model_id uuid;
    v_table_count integer := 0;
    v_field_count integer := 0;
    v_schema_exists boolean;
BEGIN
    -- Validate schema.
    SELECT EXISTS
    (
        SELECT 1
        FROM information_schema.schemata
        WHERE schema_name = p_schema_name
    )
    INTO v_schema_exists;

    IF NOT v_schema_exists THEN
        RAISE EXCEPTION 'Schema "%" does not exist.', p_schema_name;
    END IF;

    IF p_pb_id IS NULL THEN
        RAISE EXCEPTION 'Product Backlog ID cannot be NULL.';
    END IF;

    /*
     * Step 1: Register or refresh every table in the target schema.
     * Complete this set-based upsert before synchronizing any fields.
     */
    INSERT INTO pulsar.t_data_model
    (
        c_model_name,
        c_model_type,
        c_schema_name,
        c_object_name,
        c_title,
        c_description,
        c_state,
        c_pb_id
    )
    SELECT
        n.nspname || '.' || c.relname,
        'TABLE',
        n.nspname,
        c.relname,
        obj_description(c.oid, 'pg_class'),
        NULL,
        'ACTIVE',
        p_pb_id
    FROM pg_class c
    JOIN pg_namespace n
        ON n.oid = c.relnamespace
    WHERE n.nspname = p_schema_name
      AND c.relkind IN ('r', 'p')
    ORDER BY c.relname
    ON CONFLICT (c_schema_name, c_object_name)
    DO UPDATE SET
        c_model_name = EXCLUDED.c_model_name,
        c_model_type = EXCLUDED.c_model_type,
        c_title = COALESCE(
            EXCLUDED.c_title,
            pulsar.t_data_model.c_title
        ),
        c_state = 'ACTIVE',
        c_pb_id = EXCLUDED.c_pb_id,
        c_updated_at = CURRENT_TIMESTAMP;

    GET DIAGNOSTICS v_table_count = ROW_COUNT;

    /*
     * Step 1A: Verify that every physical table now has a Data Model record.
     * Fail explicitly rather than silently skipping fields in Step 2.
     */
    SELECT COUNT(*)
    INTO v_table_count
    FROM pg_class c
    JOIN pg_namespace n
        ON n.oid = c.relnamespace
    WHERE n.nspname = p_schema_name
      AND c.relkind IN ('r', 'p')
      AND NOT EXISTS
      (
          SELECT 1
          FROM pulsar.t_data_model dm
          WHERE dm.c_schema_name = n.nspname
            AND dm.c_object_name = c.relname
      );

    IF v_table_count > 0 THEN
        RAISE EXCEPTION
            'Data Model registration incomplete: % table(s) in schema "%" are not registered.',
            v_table_count,
            p_schema_name;
    END IF;

    SELECT COUNT(*)
    INTO v_table_count
    FROM pg_class c
    JOIN pg_namespace n
        ON n.oid = c.relnamespace
    WHERE n.nspname = p_schema_name
      AND c.relkind IN ('r', 'p');

    /*
     * Step 2: Synchronize table fields.
     */
    FOR v_table IN
        SELECT
            c.oid AS table_oid,
            n.nspname AS schema_name,
            c.relname AS table_name,
            dm.c_data_model_id
        FROM pg_class c
        JOIN pg_namespace n
            ON n.oid = c.relnamespace
        JOIN pulsar.t_data_model dm
            ON dm.c_schema_name = n.nspname
           AND dm.c_object_name = c.relname
        WHERE n.nspname = p_schema_name
          AND c.relkind IN ('r', 'p')
        ORDER BY c.relname
    LOOP
        FOR v_column IN
            SELECT
                a.attname AS field_name,
                a.attnum AS field_order,
                format_type(a.atttypid, a.atttypmod) AS data_type,

                ic.character_maximum_length AS field_length,
                ic.numeric_precision AS field_precision,
                ic.numeric_scale AS field_scale,

                NOT a.attnotnull AS nullable,

                EXISTS
                (
                    SELECT 1
                    FROM pg_constraint pk
                    WHERE pk.conrelid = a.attrelid
                      AND pk.contype = 'p'
                      AND a.attnum = ANY(pk.conkey)
                ) AS primary_key,

                (
                    EXISTS
                    (
                        SELECT 1
                        FROM pg_constraint uq
                        WHERE uq.conrelid = a.attrelid
                          AND uq.contype = 'u'
                          AND cardinality(uq.conkey) = 1
                          AND a.attnum = ANY(uq.conkey)
                    )
                    OR
                    EXISTS
                    (
                        SELECT 1
                        FROM pg_index ix
                        WHERE ix.indrelid = a.attrelid
                          AND ix.indisunique
                          AND NOT ix.indisprimary
                          AND ix.indpred IS NULL
                          AND ix.indexprs IS NULL
                          AND ix.indnkeyatts = 1
                          AND ix.indkey[0] = a.attnum
                    )
                ) AS unique_field,

                pg_get_expr(ad.adbin, ad.adrelid) AS default_value,

                (
                    a.attidentity <> ''
                    OR COALESCE(
                        pg_get_expr(ad.adbin, ad.adrelid),
                        ''
                    ) LIKE 'nextval(%'
                ) AS identity_field,

                col_description(a.attrelid, a.attnum) AS field_comment,

                fk.reference_schema,
                fk.reference_table,
                fk.reference_field,
                ref_dm.c_data_model_id AS fk_data_model_id

            FROM pg_attribute a

            LEFT JOIN pg_attrdef ad
                ON ad.adrelid = a.attrelid
               AND ad.adnum = a.attnum

            LEFT JOIN information_schema.columns ic
                ON ic.table_schema = v_table.schema_name
               AND ic.table_name = v_table.table_name
               AND ic.column_name = a.attname

            LEFT JOIN LATERAL
            (
                SELECT
                    rn.nspname AS reference_schema,
                    rc.relname AS reference_table,
                    ra.attname AS reference_field
                FROM pg_constraint fc

                JOIN LATERAL
                    unnest(fc.conkey)
                    WITH ORDINALITY AS src(attnum, ord)
                    ON TRUE

                JOIN pg_namespace rn
                    ON TRUE

                JOIN pg_class rc
                    ON rc.oid = fc.confrelid
                   AND rc.relnamespace = rn.oid

                JOIN pg_attribute ra
                    ON ra.attrelid = fc.confrelid
                   AND ra.attnum = fc.confkey[src.ord::integer]

                WHERE fc.conrelid = a.attrelid
                  AND fc.contype = 'f'
                  AND src.attnum = a.attnum

                ORDER BY fc.oid
                LIMIT 1
            ) fk ON TRUE

            LEFT JOIN pulsar.t_data_model ref_dm
                ON ref_dm.c_schema_name = fk.reference_schema
               AND ref_dm.c_object_name = fk.reference_table

            WHERE a.attrelid = v_table.table_oid
              AND a.attnum > 0
              AND NOT a.attisdropped

            ORDER BY a.attnum
        LOOP
            INSERT INTO pulsar.t_data_struct
            (
                c_data_model_id,
                c_field_name,
                c_field_order,
                c_data_type,
                c_length,
                c_precision,
                c_scale,
                c_nullable,
                c_primary_key,
                c_unique,
                c_default_value,
                c_identity,
                c_fk_data_model_id,
                c_fk_field_name,
                c_title,
                c_state
            )
            VALUES
            (
                v_table.c_data_model_id,
                v_column.field_name,
                v_column.field_order,
                v_column.data_type,
                v_column.field_length,
                v_column.field_precision,
                v_column.field_scale,
                v_column.nullable,
                v_column.primary_key,
                v_column.unique_field,
                v_column.default_value,
                v_column.identity_field,

                CASE
                    WHEN v_column.fk_data_model_id IS NOT NULL
                    THEN v_column.fk_data_model_id
                    ELSE NULL
                END,

                CASE
                    WHEN v_column.fk_data_model_id IS NOT NULL
                    THEN v_column.reference_field
                    ELSE NULL
                END,

                v_column.field_comment,
                'ACTIVE'
            )
            ON CONFLICT (c_data_model_id, c_field_name)
            DO UPDATE SET
                c_field_order = EXCLUDED.c_field_order,
                c_data_type = EXCLUDED.c_data_type,
                c_length = EXCLUDED.c_length,
                c_precision = EXCLUDED.c_precision,
                c_scale = EXCLUDED.c_scale,
                c_nullable = EXCLUDED.c_nullable,
                c_primary_key = EXCLUDED.c_primary_key,
                c_unique = EXCLUDED.c_unique,
                c_default_value = EXCLUDED.c_default_value,
                c_identity = EXCLUDED.c_identity,
                c_fk_data_model_id = EXCLUDED.c_fk_data_model_id,
                c_fk_field_name = EXCLUDED.c_fk_field_name,
                c_title = COALESCE(
                    EXCLUDED.c_title,
                    pulsar.t_data_struct.c_title
                ),
                c_state = 'ACTIVE',
                c_updated_at = CURRENT_TIMESTAMP;

            v_field_count := v_field_count + 1;
        END LOOP;
    END LOOP;

    RETURN jsonb_build_object
    (
        'status', 'SUCCESS',
        'schema_name', p_schema_name,
        'pb_id', p_pb_id,
        'tables_synced', v_table_count,
        'fields_synced', v_field_count,
        'message', 'Data model synchronization completed successfully.'
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_sync_data_model(character varying, bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_sync_data_model(character varying, bigint)
    IS 'Synchronizes PostgreSQL table metadata and field structures with PULSAR Data Model.';
