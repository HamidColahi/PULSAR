-- FUNCTION: pulsar.sync_column_comments_to_dictionary(text, text)

-- DROP FUNCTION IF EXISTS pulsar.sync_column_comments_to_dictionary(text, text);

CREATE OR REPLACE FUNCTION pulsar.sync_column_comments_to_dictionary(
	p_schema_name text,
	p_table_name text)
    RETURNS TABLE(item_code text, language_code text, translated_text text, operation text, source_type text, reason text) 
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
    ROWS 1000

AS $BODY$
#variable_conflict use_column
DECLARE
    rec RECORD;

    v_table_oid OID;
    v_table_comment TEXT;

    v_component_names TEXT[];

    v_segment TEXT;
    v_item_code TEXT;
    v_comment TEXT;
    v_existing_text TEXT;
    v_language_code TEXT;
    v_source_type TEXT;

    v_has_english BOOLEAN;
    v_has_persian BOOLEAN;

    v_rows INTEGER;

    v_inserted INTEGER := 0;
    v_unchanged INTEGER := 0;
    v_skipped INTEGER := 0;
    v_conflicts INTEGER := 0;
    v_total INTEGER := 0;

    v_summary TEXT;

BEGIN
    ----------------------------------------------------------------
    -- 1. Validate input
    ----------------------------------------------------------------

    IF NULLIF(btrim(p_schema_name), '') IS NULL
       OR NULLIF(btrim(p_table_name), '') IS NULL THEN

        RAISE EXCEPTION
            'Schema name and table name are required.';

    END IF;

    ----------------------------------------------------------------
    -- 2. Resolve table using explicit schema
    ----------------------------------------------------------------

    SELECT c.oid
    INTO v_table_oid
    FROM pg_class c
    JOIN pg_namespace n
      ON n.oid = c.relnamespace
    WHERE n.nspname = p_schema_name
      AND c.relname = p_table_name
      AND c.relkind IN ('r', 'p');

    IF v_table_oid IS NULL THEN

        RAISE EXCEPTION
            'Table "%.%" does not exist or is not a regular table.',
            p_schema_name,
            p_table_name;

    END IF;

    ----------------------------------------------------------------
    -- 3. Read table comment
    ----------------------------------------------------------------

    v_table_comment := obj_description(
        v_table_oid,
        'pg_class'
    );

    ----------------------------------------------------------------
    -- 4. Get generated component names
    ----------------------------------------------------------------

    SELECT ARRAY[
        component.grid_component_name,
        component.form_component_name,
        component.page_key
    ]
    INTO v_component_names
    FROM pulsar.fn_ccu_get_component_names(p_table_name) AS component;

    ----------------------------------------------------------------
    -- 5. Process column comments and generated components
    ----------------------------------------------------------------

    FOR rec IN

        -- Column comments
        SELECT
            a.attname::TEXT AS source_item_code,
            col_description(v_table_oid, a.attnum) AS source_comment,
            'COLUMN'::TEXT AS source_kind
        FROM pg_attribute a
        WHERE a.attrelid = v_table_oid
          AND a.attnum > 0
          AND NOT a.attisdropped
          AND col_description(v_table_oid, a.attnum) IS NOT NULL

        UNION ALL

        -- Table comment for generated components and page
        SELECT
            x.item_code AS source_item_code,
            v_table_comment AS source_comment,
            'TABLE_COMPONENT'::TEXT AS source_kind
        FROM unnest(
            COALESCE(v_component_names, ARRAY[]::TEXT[])
        ) AS x(item_code)

    LOOP

        v_item_code := rec.source_item_code;
        v_source_type := rec.source_kind;
        v_comment := rec.source_comment;

        ------------------------------------------------------------
        -- 6. Handle missing or empty comments
        ------------------------------------------------------------

        IF v_comment IS NULL
           OR btrim(v_comment) = '' THEN

            item_code := v_item_code;
            language_code := NULL;
            translated_text := NULL;
            operation := 'SKIPPED';
            source_type := v_source_type;
            reason := 'COMMENT_MISSING';

            v_skipped := v_skipped + 1;
            RETURN NEXT;

            CONTINUE;

        END IF;

        IF lower(btrim(v_comment))
           IN ('no comment', 'کامنت ندارد') THEN

            item_code := v_item_code;
            language_code := NULL;
            translated_text := NULL;
            operation := 'SKIPPED';
            source_type := v_source_type;
            reason := 'PLACEHOLDER_COMMENT';

            v_skipped := v_skipped + 1;
            RETURN NEXT;

            CONTINUE;

        END IF;

        ------------------------------------------------------------
        -- 7. Split comment into language segments
        ------------------------------------------------------------

        FOR v_segment IN

            SELECT btrim(segment)
            FROM regexp_split_to_table(
                v_comment,
                '/'
            ) AS t(segment)
            ORDER BY
                CASE
                    WHEN btrim(segment) ~ '[A-Za-z]'
                     AND btrim(segment) !~
                         U&'[\0621-\063A\0641-\064A\066E-\06D3\06FA-\06FC]'
                    THEN 0
                    ELSE 1
                END

        LOOP

            v_segment := btrim(
                regexp_replace(
                    v_segment,
                    '@ROOT@',
                    '',
                    'gi'
                )
            );

            IF v_segment = '' THEN
                CONTINUE;
            END IF;

            --------------------------------------------------------
            -- 8. Detect language
            --------------------------------------------------------

            v_has_english :=
                v_segment ~ '[A-Za-z]';

            v_has_persian :=
                v_segment ~
                U&'[\0621-\063A\0641-\064A\066E-\06D3\06FA-\06FC]';

            item_code := v_item_code;
            translated_text := v_segment;
            source_type := v_source_type;

            --------------------------------------------------------
            -- 9. Reject mixed-language segments
            --------------------------------------------------------

            IF v_has_english AND v_has_persian THEN

                language_code := NULL;
                operation := 'SKIPPED';
                reason := 'MIXED_LANGUAGE_SEGMENT';

                v_skipped := v_skipped + 1;
                RETURN NEXT;

                CONTINUE;

            END IF;

            --------------------------------------------------------
            -- 10. Determine language
            --------------------------------------------------------

            IF v_has_english THEN

                v_language_code := 'en';

            ELSIF v_has_persian THEN

                v_language_code := 'fa';

            ELSE

                language_code := NULL;
                operation := 'SKIPPED';
                reason := 'NO_SUPPORTED_LANGUAGE_CHARACTERS';

                v_skipped := v_skipped + 1;
                RETURN NEXT;

                CONTINUE;

            END IF;

            language_code := v_language_code;
            reason := NULL;

            --------------------------------------------------------
            -- 11. Enforce English source before registering translations
            --------------------------------------------------------

            IF v_language_code = 'fa'
               AND NOT EXISTS (
                   SELECT 1
                   FROM pulsar.translation_dictionary td
                   WHERE td.item_code = v_item_code
                     AND td.language_code = 'en'
               ) THEN

                operation := 'SKIPPED';
                reason := 'ENGLISH_SOURCE_MISSING';

                v_skipped := v_skipped + 1;
                RETURN NEXT;

                CONTINUE;

            END IF;

            --------------------------------------------------------
            -- 12. Try INSERT first
            --------------------------------------------------------

            INSERT INTO pulsar.translation_dictionary
            (
                item_code,
                language_code,
                translated_text
            )
            VALUES
            (
                v_item_code,
                v_language_code,
                v_segment
            )
            ON CONFLICT (item_code, language_code)
            DO NOTHING;

            GET DIAGNOSTICS v_rows = ROW_COUNT;

            IF v_rows > 0 THEN

                operation := 'INSERT';
                v_inserted := v_inserted + 1;

            ELSE

                ----------------------------------------------------
                -- 13. Preserve existing dictionary entries.
                --     Report differing source values for review.
                ----------------------------------------------------

                SELECT td.translated_text
                INTO v_existing_text
                FROM pulsar.translation_dictionary td
                WHERE td.item_code = v_item_code
                  AND td.language_code = v_language_code;

                IF v_existing_text IS DISTINCT FROM v_segment THEN

                    operation := 'CONFLICT';
                    reason := 'EXISTING_DICTIONARY_VALUE_PRESERVED';
                    v_conflicts := v_conflicts + 1;

                ELSE

                    operation := 'UNCHANGED';
                    reason := NULL;
                    v_unchanged := v_unchanged + 1;

                END IF;

            END IF;

            v_total := v_total + 1;

            --------------------------------------------------------
            -- 13. Return individual operation report
            --------------------------------------------------------

            RETURN NEXT;

        END LOOP;

    END LOOP;

    ----------------------------------------------------------------
    -- 14. Final summary
    ----------------------------------------------------------------

    v_summary := format(
        'Schema=%s | Table=%s | Total=%s | Inserted=%s | Conflicts=%s | Unchanged=%s | Skipped=%s',
        p_schema_name,
        p_table_name,
        v_total,
        v_inserted,
        v_conflicts,
        v_unchanged,
        v_skipped
    );

    item_code := NULL;
    language_code := NULL;
    translated_text := NULL;
    operation := 'SUMMARY';
    source_type := 'SUMMARY';
    reason := v_summary;

    RETURN NEXT;

END;
$BODY$;

ALTER FUNCTION pulsar.sync_column_comments_to_dictionary(text, text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.sync_column_comments_to_dictionary(text, text)
    IS 'Synchronize PostgreSQL table and column comments into the translation dictionary without overwriting existing entries. Registers English source entries before Persian translations and reports differing existing values as conflicts for review.';
