-- FUNCTION: pulsar.fn_build_component(text, text, text, boolean, boolean, jsonb)

CREATE OR REPLACE FUNCTION pulsar.fn_build_component(
	p_schema_name text,
	p_table_name text,
	p_mode text DEFAULT 'ANALYZE'::text,
	p_developer_approved boolean DEFAULT true,
	p_allow_obsolete boolean DEFAULT true,
	p_approved_changes jsonb DEFAULT NULL::jsonb)
    RETURNS TABLE(report_no integer, section text, item_type text, object_type text, object_key text, action text, status text, severity text, risk_level text, risk_score integer, approval_required boolean, details text) 
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE PARALLEL UNSAFE
    ROWS 1000

AS $BODY$
DECLARE
    v_mode text;

    v_design_result jsonb;
    v_design jsonb;
    v_physical jsonb;

    v_grid_name text;
    v_form_name text;
    v_component_name text;

    v_grid_metadata jsonb;
    v_form_metadata jsonb;

    v_current_components_base jsonb;
    v_current_dynamic_components jsonb;
    v_current_components_config jsonb;
    v_current_dynamic_page jsonb;
    v_current_translation_dictionary jsonb;

    v_current jsonb;
    v_changes jsonb;
    v_validation jsonb;
    v_design_validation jsonb;
    v_domain_validation jsonb;
    v_apply_results jsonb;
    v_risk jsonb;
    v_post_validation jsonb;

    v_normalized_changes jsonb;
    v_normalized_approved_changes jsonb;

    v_real_change_count integer := 0;
    v_actionable_change_count integer := 0;
    v_post_failed boolean := false;
    v_error_state text;
    v_error_detail text;

	v_page_name text;

	v_primary_key text;

	v_apply_changes jsonb;
    v_skipped_obsolete jsonb;
    v_generated_security jsonb;
    v_translation_source text;
    v_translation_context text;
    v_translation_owner text;
    v_translation_page_type text;

BEGIN
    /*
     * Normalize and validate execution mode.
     */
    v_mode := upper(trim(coalesce(p_mode, 'ANALYZE')));

    IF v_mode NOT IN ('ANALYZE', 'APPLY') THEN
        RAISE EXCEPTION
            'Invalid build mode "%". Allowed values are ANALYZE or APPLY.',
            p_mode;
    END IF;

    /*
     * Build the Design Contract.
     */
    SELECT to_jsonb(d)
    INTO v_design_result
    FROM pulsar.fn_ccu_get_design(
        p_schema_name,
        p_table_name
    ) d;

    IF v_design_result IS NULL THEN
        RAISE EXCEPTION
            'Unable to build Design Contract for %.%.',
            p_schema_name,
            p_table_name;
    END IF;

    /*
     * fn_ccu_get_design returns a result row containing
     * desired_state. Normalize it for downstream CCU functions.
     */
    v_design :=
        CASE
            WHEN jsonb_typeof(v_design_result -> 'desired_state') = 'object'
                THEN v_design_result -> 'desired_state'
            ELSE v_design_result
        END;

    v_design := v_design - 'panel_relations';

	SELECT
	    n.grid_component_name,
	    n.form_component_name,
	    n.page_key
	INTO
	    v_grid_name,
	    v_form_name,
	    v_page_name
	FROM pulsar.fn_ccu_get_component_names(p_table_name) AS n;
	
	IF v_grid_name IS NULL
	   OR v_form_name IS NULL
	   OR v_page_name IS NULL
	THEN
	    RAISE EXCEPTION
	        'Unable to resolve canonical component names for table: %',
	        p_table_name;
	END IF;
	
	v_component_name := v_grid_name;

    IF nullif(v_grid_name, '') IS NULL THEN
        RAISE EXCEPTION
            'Design Contract does not contain grid_name.';
    END IF;

    IF nullif(v_form_name, '') IS NULL THEN
        RAISE EXCEPTION
            'Design Contract does not contain form_name.';
    END IF;

    /*
     * Collect design validation findings without treating repairable
     * metadata issues as a global build gate.
     */
    SELECT coalesce(
        jsonb_agg(to_jsonb(v) ORDER BY v.check_no),
        '[]'::jsonb
    )
    INTO v_design_validation
    FROM pulsar.fn_ccu_validate_design(v_design) v
    WHERE upper(coalesce(v.check_code, '')) NOT IN (
        'FIELD_DOMAIN_CONFIG',
        'C_STATE'
    );

    /*
     * Read physical structure.
     */
    SELECT to_jsonb(p)
    INTO v_physical
    FROM pulsar.fn_ccu_get_physical_structure(
        p_schema_name,
        p_table_name
    ) p;

    IF v_physical IS NULL THEN
        RAISE EXCEPTION
            'Unable to read physical structure for %.%.',
            p_schema_name,
            p_table_name;
    END IF;

    /*
     * Read metadata for both members of the component family.
     *
     * The grid and form are separate components in components_base,
     * therefore both must participate in Current State construction.
     */
    SELECT to_jsonb(m)
    INTO v_grid_metadata
    FROM pulsar.fn_ccu_get_metadata(v_grid_name) m;

    SELECT to_jsonb(m)
    INTO v_form_metadata
    FROM pulsar.fn_ccu_get_metadata(v_form_name) m;

    v_grid_metadata := coalesce(v_grid_metadata, '{}'::jsonb);
    v_form_metadata := coalesce(v_form_metadata, '{}'::jsonb);

    /*
     * Current components_base.
     */
    SELECT coalesce(
        jsonb_agg(
            e
            ORDER BY e::text
        ),
        '[]'::jsonb
    )
    INTO v_current_components_base
    FROM
    (
        SELECT DISTINCT e
        FROM jsonb_array_elements(
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_grid_metadata -> 'components_base') = 'array'
                        THEN v_grid_metadata -> 'components_base'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
            ||
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_form_metadata -> 'components_base') = 'array'
                        THEN v_form_metadata -> 'components_base'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
        ) e
    ) q;

    /*
     * Current dynamic_components.
     */
    SELECT coalesce(
        jsonb_agg(
            e
            ORDER BY e::text
        ),
        '[]'::jsonb
    )
    INTO v_current_dynamic_components
    FROM
    (
        SELECT DISTINCT e
        FROM jsonb_array_elements(
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_grid_metadata -> 'dynamic_components') = 'array'
                        THEN v_grid_metadata -> 'dynamic_components'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
            ||
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_form_metadata -> 'dynamic_components') = 'array'
                        THEN v_form_metadata -> 'dynamic_components'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
        ) e
    ) q;

    /*
     * Current components_config.
     */
    SELECT coalesce(
        jsonb_agg(
            e
            ORDER BY e::text
        ),
        '[]'::jsonb
    )
    INTO v_current_components_config
    FROM
    (
        SELECT DISTINCT e
        FROM jsonb_array_elements(
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_grid_metadata -> 'components_config') = 'array'
                        THEN v_grid_metadata -> 'components_config'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
            ||
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_form_metadata -> 'components_config') = 'array'
                        THEN v_form_metadata -> 'components_config'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
        ) e
    ) q;

    /*
     * Current dynamic_page.
     */
    SELECT coalesce(
        jsonb_agg(
            e
            ORDER BY e::text
        ),
        '[]'::jsonb
    )
    INTO v_current_dynamic_page
    FROM
    (
        SELECT DISTINCT e
        FROM jsonb_array_elements(
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_grid_metadata -> 'dynamic_page') = 'array'
                        THEN v_grid_metadata -> 'dynamic_page'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
            ||
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_form_metadata -> 'dynamic_page') = 'array'
                        THEN v_form_metadata -> 'dynamic_page'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
        ) e
    ) q;

    /*
     * Current translation dictionary.
     */
    SELECT coalesce(
        jsonb_agg(
            e
            ORDER BY e::text
        ),
        '[]'::jsonb
    )
    INTO v_current_translation_dictionary
    FROM
    (
        SELECT DISTINCT e
        FROM jsonb_array_elements(
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_grid_metadata -> 'translation_dictionary') = 'array'
                        THEN v_grid_metadata -> 'translation_dictionary'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
            ||
            coalesce(
                CASE
                    WHEN jsonb_typeof(v_form_metadata -> 'translation_dictionary') = 'array'
                        THEN v_form_metadata -> 'translation_dictionary'
                    ELSE '[]'::jsonb
                END,
                '[]'::jsonb
            )
        ) e
    ) q;

    /*
     * Construct the complete Current State.
     */
    v_current := jsonb_build_object(
        'physical',
        coalesce(v_physical, '{}'::jsonb),
        'components_base',
        v_current_components_base,
        'dynamic_components',
        v_current_dynamic_components,
        'components_config',
        v_current_components_config,
        'dynamic_page',
        v_current_dynamic_page,
        'translation_dictionary',
        v_current_translation_dictionary
    );

    /*
     * Calculate Change Set.
     */
    SELECT coalesce(
        jsonb_agg(
            to_jsonb(c)
            ORDER BY
                c.object_type,
                c.object_key,
                c.change_type,
                c.change_no
        ),
        '[]'::jsonb
    )
    INTO v_changes
    FROM pulsar.fn_ccu_diff(
        v_current,
        v_design
    ) c;

    /*
     * Validate Change Set.
     */
    SELECT coalesce(
        jsonb_agg(
            to_jsonb(v)
            ORDER BY v.check_no
        ),
        '[]'::jsonb
    )
    INTO v_validation
    FROM pulsar.fn_ccu_validate_changes(v_changes) v;

    /*
     * Calculate Change Risk.
     */
    SELECT coalesce(
        jsonb_agg(
            to_jsonb(r)
            ORDER BY r.change_no
        ),
        '[]'::jsonb
    )
    INTO v_risk
    FROM pulsar.fn_ccu_change_risk(v_changes) r;

    /*
     * Count actual changes.
     */
    SELECT
        count(*) FILTER (
            WHERE upper(coalesce(x ->> 'change_type', '')) <> 'UNCHANGED'
        ),
        count(*) FILTER (
            WHERE upper(coalesce(x ->> 'change_type', '')) <> 'UNCHANGED'
              AND coalesce(x ->> 'object_type', '') <> 'translation_dictionary'
        )
    INTO
        v_real_change_count,
        v_actionable_change_count
    FROM jsonb_array_elements(v_changes) x;

    /*
     * Domain validation is independent from CCU metadata synchronization.
     */
    SELECT coalesce(
        jsonb_agg(to_jsonb(d) ORDER BY d.check_no),
        '[]'::jsonb
    )
    INTO v_domain_validation
    FROM pulsar.fn_ccu_validate_field_domains(
        p_schema_name,
        p_table_name
    ) d;

    /*
     * ANALYZE is read-only and returns only actionable differences and
     * non-healthy checks. Unchanged and successful checks are suppressed.
     */
    IF v_mode = 'ANALYZE' THEN
        RETURN QUERY
        SELECT
            r.report_no, r.section, r.item_type, r.object_type, r.object_key,
            r.action, r.status, r.severity, r.risk_level, r.risk_score,
            r.approval_required,
            CASE
                WHEN r.object_type = 'components_base'
                 AND r.action = 'CREATE'
                THEN r.details ||
                     ' If where_clause is not supplied, APPLY will generate the default predicate "p_key: ${parm[1]}". Review and adjust this predicate according to the required security scope.'
                ELSE r.details
            END

		FROM pulsar.fn_ccu_build_report(
            v_component_name, v_changes, v_validation, v_risk
        ) r
        WHERE
            (r.section = 'CHANGES' AND r.action <> 'UNCHANGED')
            OR
            (r.section = 'VALIDATION'
             AND r.item_type = 'CHECK'
             AND upper(coalesce(r.status, '')) NOT IN ('PASS', 'UNCHANGED'))
            OR
            (r.section = 'SUMMARY'
             AND (v_real_change_count > 0
                  OR EXISTS (
                      SELECT 1 FROM jsonb_array_elements(v_validation) x
                      WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO')
                  )));

        RETURN QUERY
        SELECT
            960000 + coalesce((x ->> 'check_no')::integer, 0),
            'DESIGN_VALIDATION', 'CHECK', 'DESIGN',
            coalesce(x ->> 'check_code', ''), 'VALIDATE',
            coalesce(x ->> 'status', 'WARN'),
            coalesce(x ->> 'severity', 'WARNING'),
            NULL::text, NULL::integer, false,
            concat_ws(' | ', nullif(x ->> 'expected_value', ''),
                nullif(x ->> 'actual_value', ''), nullif(x ->> 'details', ''))
        FROM jsonb_array_elements(v_design_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

        RETURN QUERY
        SELECT
            970000 + coalesce((x ->> 'check_no')::integer, 0),
            'DOMAIN_VALIDATION', 'CHECK', 'FIELD_DOMAIN',
            concat_ws('|', x ->> 'schema_name', x ->> 'table_name', x ->> 'field_name'),
            'VALIDATE', coalesce(x ->> 'status', 'WARN'),
            coalesce(x ->> 'severity', 'WARNING'),
            NULL::text, NULL::integer, false,
            concat_ws(' | ', x ->> 'check_code', x ->> 'actual_value', x ->> 'details')
        FROM jsonb_array_elements(v_domain_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

        RETURN;
    END IF;

    /*
     * No actionable metadata changes. Translation differences remain
     * report-only and do not require APPLY approval.
     */
    IF v_actionable_change_count = 0 THEN



        SELECT coalesce(
            jsonb_agg(to_jsonb(p) ORDER BY p.check_no),
            '[]'::jsonb
        )
        INTO v_post_validation
		FROM pulsar.fn_ccu_validate_post_build(
			v_design || jsonb_build_object(
				'grid_name', v_grid_name,
				'form_name', v_form_name,
				'page_key', v_page_name,
				'schema_name', p_schema_name,
				'table_name', p_table_name,
				'primary_key', v_primary_key
			)
		) p        
		WHERE upper(coalesce(p.check_code, '')) NOT IN (
            'FIELD_DOMAIN_CONFIG', 'C_STATE', 'TRANSLATION_DICTIONARY'
        );

        SELECT EXISTS (
            SELECT 1
            FROM jsonb_array_elements(v_post_validation) x
            WHERE upper(coalesce(x ->> 'status', '')) IN ('FAIL', 'ERROR', 'BLOCKED')
        )
        INTO v_post_failed;

    /*
     * Register the English title using the explicit dynamic_page type.
     *
     * page_key is intentionally polymorphic:
     * - page_type = 'F': panel-executable function; title comes from
     *   t_function_definition.description.
     * - every other page_type: dynamic page; title comes from the English
     *   portion of the source table/view comment.
     *
     * A matching t_function_definition row alone does not make a page a
     * function. The dynamic_page.page_type is the authoritative discriminator.
     * Existing English entries and all non-English translations are preserved.
     */
    SELECT dp.page_type
    INTO v_translation_page_type
    FROM pulsar.dynamic_page dp
    WHERE dp.page_key = v_page_name;

    v_translation_source := NULL;
    v_translation_context := NULL;
    v_translation_owner := NULL;

    IF upper(coalesce(v_translation_page_type, '')) = 'F' THEN
        SELECT nullif(btrim(fd.description), '')
        INTO v_translation_source
        FROM pulsar.t_function_definition fd
        WHERE fd.function_name = v_page_name;

        v_translation_context := 'FUNCTION_TITLE';
        v_translation_owner := 't_function_definition';
    ELSIF v_translation_page_type IS NOT NULL THEN
        v_translation_source := nullif(
            btrim(split_part(
                coalesce(
                    obj_description(
                        to_regclass(format('%I.%I', p_schema_name, p_table_name)),
                        'pg_class'
                    ),
                    ''
                ),
                ' / ',
                1
            )),
            ''
        );

        v_translation_context := 'PAGE_TITLE';
        v_translation_owner := left(p_schema_name || '.' || p_table_name, 50);
    END IF;

    IF NOT v_post_failed
       AND NOT EXISTS (
           SELECT 1
           FROM jsonb_array_elements(coalesce(v_apply_results, '[]'::jsonb)) result
           WHERE upper(coalesce(result ->> 'status', '')) IN ('BLOCKED', 'SKIPPED', 'ERROR', 'FAIL')
       )
       AND v_translation_source IS NOT NULL THEN
        INSERT INTO pulsar.translation_dictionary
        (
            item_code,
            language_code,
            translated_text,
            context_type,
            owner_column_table,
            form_name
        )
        VALUES
        (
            v_page_name,
            'en',
            v_translation_source,
            v_translation_context,
            v_translation_owner,
            left(v_page_name, 100)
        )
        ON CONFLICT (item_code, language_code)
        DO NOTHING;
    END IF;

        RETURN QUERY
        SELECT
            900000, 'APPLY', 'SUMMARY', 'COMPONENT', v_component_name,
            'NOOP',
            CASE
                WHEN v_post_failed
                  OR EXISTS (
                      SELECT 1 FROM jsonb_array_elements(v_validation) x
                      WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO')
                  )
                THEN 'PARTIAL'
                ELSE 'UNCHANGED'
            END,
            CASE WHEN v_post_failed THEN 'WARNING' ELSE 'INFO' END,
            NULL::text, NULL::integer, false,
            CASE
                WHEN v_post_failed THEN
                    'No metadata changes were applied, but post-build verification found remaining issues.'
                ELSE
                    'No actionable CCU metadata changes are required.'
            END;

        RETURN QUERY
        SELECT
            925000 + coalesce((x ->> 'change_no')::integer, 0),
            'APPLY_CHANGE', 'CHANGE', 'translation_dictionary',
            x ->> 'object_key', 'REPORT_ONLY', 'REPORT_ONLY', 'INFO',
            NULL::text, NULL::integer, false,
            'Translation dictionary differences are report-only. No translation row was modified.'
        FROM jsonb_array_elements(v_changes) x
        WHERE x ->> 'object_type' = 'translation_dictionary'
          AND upper(coalesce(x ->> 'change_type', '')) <> 'UNCHANGED';

        RETURN QUERY
        SELECT
            960000 + coalesce((x ->> 'check_no')::integer, 0),
            'DESIGN_VALIDATION', 'CHECK', 'DESIGN',
            coalesce(x ->> 'check_code', ''), 'VALIDATE',
            coalesce(x ->> 'status', 'WARN'),
            coalesce(x ->> 'severity', 'WARNING'),
            NULL::text, NULL::integer, false,
            concat_ws(' | ', x ->> 'expected_value', x ->> 'actual_value', x ->> 'details')
        FROM jsonb_array_elements(v_design_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

        RETURN QUERY
        SELECT
            980000 + coalesce((x ->> 'check_no')::integer, 0),
            'VALIDATION', 'CHECK', 'CHANGE_SET',
            coalesce(x ->> 'check_code', ''), 'VALIDATE',
            coalesce(x ->> 'status', 'WARN'),
            coalesce(x ->> 'severity', 'WARNING'),
            NULL::text, NULL::integer, false,
            concat_ws(' | ', x ->> 'check_code', x ->> 'details')
        FROM jsonb_array_elements(v_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

        RETURN QUERY
        SELECT
            930000 + coalesce((x ->> 'check_no')::integer, 0),
            'POST_VALIDATE', 'CHECK', 'POST_BUILD',
            coalesce(x ->> 'check_code', ''), 'VALIDATE',
            coalesce(x ->> 'status', 'WARN'),
            coalesce(x ->> 'severity', 'WARNING'),
            NULL::text, NULL::integer, false,
            concat_ws(' | ', x ->> 'expected_value', x ->> 'actual_value', x ->> 'details')
        FROM jsonb_array_elements(v_post_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

        RETURN QUERY
        SELECT
            970000 + x.check_no, 'DOMAIN_VALIDATION', 'CHECK', 'FIELD_DOMAIN',
            concat_ws('|', x.schema_name, x.table_name, x.field_name),
            'VALIDATE', x.status, x.severity,
            NULL::text, NULL::integer, false,
            concat_ws(' | ', x.check_code, x.actual_value, x.details)
        FROM jsonb_array_elements(v_domain_validation) j
        CROSS JOIN LATERAL jsonb_to_record(j) AS x(
            check_no integer,
            schema_name text,
            table_name text,
            field_name text,
            control_type text,
            check_code text,
            status text,
            severity text,
            actual_value text,
            details text
        )
        WHERE upper(coalesce(x.status, '')) NOT IN ('PASS', 'INFO')
        ORDER BY x.check_no;

        RETURN;
    END IF;

    /*
     * The exact Change Set generated during ANALYZE must be supplied.
     */
    
IF p_approved_changes IS NULL THEN
    IF p_developer_approved IS TRUE THEN
        p_approved_changes := v_changes;
    ELSE
        RAISE EXCEPTION
            'p_approved_changes is required for APPLY unless p_developer_approved = true.';
    END IF;
END IF;

    IF jsonb_typeof(p_approved_changes) <> 'array' THEN
        RAISE EXCEPTION
            'p_approved_changes must be a JSON array.';
    END IF;

    /*
     * Normalize both Change Sets before comparison.
     */
    SELECT coalesce(
        jsonb_agg(
            CASE
                WHEN e ->> 'object_type' = 'components_base' THEN
                    jsonb_set(
                        jsonb_set(
                            e,
                            '{current_value}',
                            CASE WHEN jsonb_typeof(e -> 'current_value') = 'object'
                                 THEN (e -> 'current_value') - 'where_clause'
                                 ELSE e -> 'current_value' END,
                            true
                        ),
                        '{desired_value}',
                        CASE WHEN jsonb_typeof(e -> 'desired_value') = 'object'
                             THEN (e -> 'desired_value') - 'where_clause'
                             ELSE e -> 'desired_value' END,
                        true
                    )
                ELSE e
            END
            ORDER BY e ->> 'object_type', e ->> 'object_key',
                     e ->> 'change_type', e ->> 'change_no'
        ),
        '[]'::jsonb
    )
    INTO v_normalized_changes
    FROM jsonb_array_elements(v_changes) e;

    SELECT coalesce(
        jsonb_agg(
            CASE
                WHEN e ->> 'object_type' = 'components_base' THEN
                    jsonb_set(
                        jsonb_set(
                            e,
                            '{current_value}',
                            CASE WHEN jsonb_typeof(e -> 'current_value') = 'object'
                                 THEN (e -> 'current_value') - 'where_clause'
                                 ELSE e -> 'current_value' END,
                            true
                        ),
                        '{desired_value}',
                        CASE WHEN jsonb_typeof(e -> 'desired_value') = 'object'
                             THEN (e -> 'desired_value') - 'where_clause'
                             ELSE e -> 'desired_value' END,
                        true
                    )
                ELSE e
            END
            ORDER BY e ->> 'object_type', e ->> 'object_key',
                     e ->> 'change_type', e ->> 'change_no'
        ),
        '[]'::jsonb
    )
    INTO v_normalized_approved_changes
    FROM jsonb_array_elements(p_approved_changes) e;

    IF v_normalized_changes <> v_normalized_approved_changes THEN
        RAISE EXCEPTION
            'Approved Change Set does not match the current analysis. Run ANALYZE again and approve the current Change Set.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(p_approved_changes) x
        WHERE x ->> 'object_type' = 'components_base'
          AND x ->> 'change_type' = 'UPDATE'
          AND x -> 'desired_value' ->> 'where_clause'
              IS DISTINCT FROM
              x -> 'current_value' ->> 'where_clause'
    ) THEN
        RAISE EXCEPTION
            'CCU cannot change components_base.where_clause. Security predicates must be preserved exactly.';
    END IF;

    /*
     * Generate a default security predicate for new components_base
     * entries when the approved Change Set does not provide one.
     *
     * Existing predicates are never overwritten.
     */
    SELECT
        coalesce(
            jsonb_agg(
                CASE
                    WHEN upper(coalesce(e ->> 'object_type', '')) = 'components_base'
                     AND upper(coalesce(e ->> 'change_type', '')) = 'CREATE'
                     AND nullif(
                            trim(e -> 'desired_value' ->> 'where_clause'),
                            ''
                         ) IS NULL
                    THEN
                        jsonb_set(
                            e,
                            '{desired_value}',
                            jsonb_set(
                                coalesce(e -> 'desired_value', '{}'::jsonb),
                                '{where_clause}',
                                to_jsonb('p_key: ${parm[1]}'::text),
                                true
                            ),
                            true
                        )
                    ELSE e
                END
                ORDER BY ord
            ),
            '[]'::jsonb
        )
    INTO v_apply_changes
    FROM jsonb_array_elements(p_approved_changes)
         WITH ORDINALITY AS changes(e, ord);

    /*
     * Identify predicates generated by CCU for developer notification.
     */
    SELECT coalesce(
        jsonb_agg(
            jsonb_build_object(
                'object_key', applied ->> 'object_key',
                'where_clause',
                    applied -> 'desired_value' ->> 'where_clause'
            )
            ORDER BY applied ->> 'object_key'
        ),
        '[]'::jsonb
    )
    INTO v_generated_security
    FROM jsonb_array_elements(v_apply_changes) applied
    WHERE applied ->> 'object_type' = 'components_base'
      AND applied ->> 'change_type' = 'CREATE'
      AND applied -> 'desired_value' ->> 'where_clause'
          = 'p_key: ${parm[1]}'
      AND EXISTS (
          SELECT 1
          FROM jsonb_array_elements(p_approved_changes) original
          WHERE original ->> 'object_key' = applied ->> 'object_key'
            AND original ->> 'object_type' = 'components_base'
            AND original ->> 'change_type' = 'CREATE'
            AND nullif(
                trim(original -> 'desired_value' ->> 'where_clause'),
                ''
            ) IS NULL
      );

    /*
     * Validate the approved Change Set independently.
     */
    SELECT coalesce(
        jsonb_agg(
            to_jsonb(v)
            ORDER BY v.check_no
        ),
        '[]'::jsonb
    )
    INTO v_validation
    FROM pulsar.fn_ccu_validate_changes(
        v_apply_changes
    ) v;
    
	/*
     * Validation findings are reported, not used as a global APPLY gate.
     * fn_ccu_apply_changes enforces operation-specific safety constraints
     * inside each change's isolated subtransaction.
     */

    /*
     * Apply the approved Change Set after generating required defaults.
     */
    SELECT coalesce(
        jsonb_agg(to_jsonb(a) ORDER BY a.change_no),
        '[]'::jsonb
    )
    INTO v_apply_results
    FROM pulsar.fn_ccu_apply_changes(
        v_apply_changes
    ) a;



    /*
     * Mandatory post-build validation.
     *
     * Validate the normalized Desired State, not the outer
     * fn_ccu_get_design result row.
     */
    SELECT coalesce(
        jsonb_agg(
            to_jsonb(v)
            ORDER BY v.check_no
        ),
        '[]'::jsonb
    )
    INTO v_post_validation
	FROM pulsar.fn_ccu_validate_post_build(
	    v_design || jsonb_build_object(
	        'grid_name', v_grid_name,
	        'form_name', v_form_name,
	        'page_key', v_page_name,
	        'schema_name', p_schema_name,
	        'table_name', p_table_name,
	        'primary_key', v_primary_key
	    )
	) v    
    WHERE upper(coalesce(v.check_code, '')) NOT IN (
        'FIELD_DOMAIN_CONFIG', 'C_STATE', 'TRANSLATION_DICTIONARY'
    );

    SELECT EXISTS
    (
        SELECT 1
        FROM jsonb_array_elements(v_post_validation) x
        WHERE upper(coalesce(x ->> 'status', '')) IN
        (
            'FAIL',
            'ERROR',
            'BLOCKED'
        )
    )
    INTO v_post_failed;

    /*
     * Register the English title using the explicit dynamic_page type.
     *
     * page_key is intentionally polymorphic:
     * - page_type = 'F': panel-executable function; title comes from
     *   t_function_definition.description.
     * - every other page_type: dynamic page; title comes from the English
     *   portion of the source table/view comment.
     *
     * A matching t_function_definition row alone does not make a page a
     * function. The dynamic_page.page_type is the authoritative discriminator.
     * Existing English entries and all non-English translations are preserved.
     */
    SELECT dp.page_type
    INTO v_translation_page_type
    FROM pulsar.dynamic_page dp
    WHERE dp.page_key = v_page_name;

    v_translation_source := NULL;
    v_translation_context := NULL;
    v_translation_owner := NULL;

    IF upper(coalesce(v_translation_page_type, '')) = 'F' THEN
        SELECT nullif(btrim(fd.description), '')
        INTO v_translation_source
        FROM pulsar.t_function_definition fd
        WHERE fd.function_name = v_page_name;

        v_translation_context := 'FUNCTION_TITLE';
        v_translation_owner := 't_function_definition';
    ELSIF v_translation_page_type IS NOT NULL THEN
        v_translation_source := nullif(
            btrim(split_part(
                coalesce(
                    obj_description(
                        to_regclass(format('%I.%I', p_schema_name, p_table_name)),
                        'pg_class'
                    ),
                    ''
                ),
                ' / ',
                1
            )),
            ''
        );

        v_translation_context := 'PAGE_TITLE';
        v_translation_owner := left(p_schema_name || '.' || p_table_name, 50);
    END IF;

    IF NOT v_post_failed
       AND NOT EXISTS (
           SELECT 1
           FROM jsonb_array_elements(coalesce(v_apply_results, '[]'::jsonb)) result
           WHERE upper(coalesce(result ->> 'status', '')) IN ('BLOCKED', 'SKIPPED', 'ERROR', 'FAIL')
       )
       AND v_translation_source IS NOT NULL THEN
        INSERT INTO pulsar.translation_dictionary
        (
            item_code,
            language_code,
            translated_text,
            context_type,
            owner_column_table,
            form_name
        )
        VALUES
        (
            v_page_name,
            'en',
            v_translation_source,
            v_translation_context,
            v_translation_owner,
            left(v_page_name, 100)
        )
        ON CONFLICT (item_code, language_code)
        DO NOTHING;
    END IF;

    /*
     * Remaining post-build issues are reported instead of aborting the
     * caller transaction. Each metadata change has its own subtransaction.
     */

    /*
     * Return the original build report.
     */
    RETURN QUERY
    SELECT
        r.report_no, r.section, r.item_type, r.object_type, r.object_key,
        r.action, r.status, r.severity, r.risk_level, r.risk_score,
        r.approval_required, r.details
    FROM pulsar.fn_ccu_build_report(
        v_component_name, v_changes, v_validation, v_risk
    ) r
    WHERE
        (r.section = 'CHANGES' AND r.action <> 'UNCHANGED')
        OR
        (r.section = 'VALIDATION'
         AND r.item_type = 'CHECK'
         AND upper(coalesce(r.status, '')) NOT IN ('PASS', 'UNCHANGED'));

    /*
     * Return isolated per-change APPLY outcomes.
     */
    RETURN QUERY
    SELECT
        920000 + coalesce((x ->> 'change_no')::integer, 0),
        'APPLY_CHANGE',
        'CHANGE',
        x ->> 'object_type',
        x ->> 'object_key',
        x ->> 'action',
        x ->> 'status',
        CASE
            WHEN upper(coalesce(x ->> 'status', ''))
                 IN ('BLOCKED', 'WARNING', 'SKIPPED')
              OR upper(coalesce(x ->> 'action', '')) = 'SKIP_APPROVAL'
            THEN 'WARNING'
            ELSE 'INFO'
        END,
        NULL::text,
        NULL::integer,
        upper(coalesce(x ->> 'action', '')) = 'SKIP_APPROVAL',
        x ->> 'details'
    FROM jsonb_array_elements(
        coalesce(v_apply_results, '[]'::jsonb)
    ) x;

    /*
     * Report automatically generated security predicates.
     */
    RETURN QUERY
    SELECT
        940000 + x.ordinality::integer,
        'SECURITY_DEFAULT',
        'REVIEW',
        'components_base',
        x.item ->> 'object_key',
        'GENERATE_DEFAULT',
        'REVIEW_REQUIRED',
        'WARNING',
        NULL::text,
        NULL::integer,
        false,
        'CCU generated a default where_clause. Developer review and adjustment may be required: ' ||
        coalesce(x.item ->> 'where_clause', '')
    FROM jsonb_array_elements(
        coalesce(v_generated_security, '[]'::jsonb)
    ) WITH ORDINALITY AS x(item, ordinality);

    /*
     * Return Change Set validation findings without suppressing independent
     * operations that passed their own safety checks.
     */
    RETURN QUERY
    SELECT
        980000 + coalesce((x ->> 'check_no')::integer, 0),
        'VALIDATION',
        'CHECK',
        'CHANGE_SET',
        coalesce(x ->> 'check_code', ''),
        'VALIDATE',
        coalesce(x ->> 'status', 'WARN'),
        coalesce(x ->> 'severity', 'WARNING'),
        NULL::text,
        NULL::integer,
        false,
        concat_ws(' | ', x ->> 'check_code', x ->> 'details')
    FROM jsonb_array_elements(v_validation) x
    WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

    /*
     * Return unresolved design validation findings.
     */
    RETURN QUERY
    SELECT
        960000 + coalesce((x ->> 'check_no')::integer, 0),
        'DESIGN_VALIDATION',
        'CHECK',
        'DESIGN',
        coalesce(x ->> 'check_code', ''),
        'VALIDATE',
        coalesce(x ->> 'status', 'WARN'),
        coalesce(x ->> 'severity', 'WARNING'),
        NULL::text,
        NULL::integer,
        false,
        concat_ws(
            ' | ',
            nullif(x ->> 'expected_value', ''),
            nullif(x ->> 'actual_value', ''),
            nullif(x ->> 'details', '')
        )
    FROM jsonb_array_elements(v_design_validation) x
    WHERE upper(coalesce(x ->> 'status', '')) NOT IN ('PASS', 'INFO');

    /*
     * Return successful APPLY summary.
     */
    RETURN QUERY
    SELECT
        900000,
        'APPLY',
        'SUMMARY',
        'COMPONENT',
        v_component_name,
        'APPLY',
        CASE
            WHEN v_post_failed
              OR EXISTS (
                  SELECT 1
                  FROM jsonb_array_elements(
                      coalesce(v_apply_results, '[]'::jsonb)
                  ) x
                  WHERE upper(coalesce(x ->> 'status', ''))
                        IN ('BLOCKED', 'SKIPPED')
              )
              OR EXISTS (
                  SELECT 1
                  FROM jsonb_array_elements(
                      coalesce(v_validation, '[]'::jsonb)
                  ) x
                  WHERE upper(coalesce(x ->> 'status', ''))
                        IN ('FAIL', 'ERROR', 'BLOCKED')
              )
            THEN 'PARTIAL'
            ELSE 'PASS'
        END,
        CASE
            WHEN v_post_failed THEN 'WARNING'
            ELSE 'INFO'
        END,
        NULL::text,
        NULL::integer,
        false,
        CASE
            WHEN v_post_failed THEN
                'Apply completed with remaining post-build validation issues.'
            WHEN EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    coalesce(v_apply_results, '[]'::jsonb)
                ) x
                WHERE upper(coalesce(x ->> 'status', '')) = 'BLOCKED'
            ) OR EXISTS (
                SELECT 1
                FROM jsonb_array_elements(
                    coalesce(v_validation, '[]'::jsonb)
                ) x
                WHERE upper(coalesce(x ->> 'status', ''))
                      IN ('FAIL', 'ERROR', 'BLOCKED')
            ) THEN
                'Apply completed partially. Validation findings or blocked changes were reported; inspect each result.'
            ELSE
                'All applicable changes were processed. Review individual APPLY_CHANGE results and post-build validation findings.'
        END;

    /*
     * Return successful POST_VALIDATE checks.
     */
    RETURN QUERY
    SELECT
        910000 + x.check_no,
        'POST_VALIDATE',
        'CHECK',
        'POST_BUILD',
        x.check_code,
        'VALIDATE',
        x.status,
        x.severity,
        NULL::text,
        NULL::integer,
        false,
        concat_ws(
            ' | ',
            nullif(x.expected_value, ''),
            nullif(x.actual_value, ''),
            nullif(x.details, '')
        )
    FROM jsonb_array_elements(v_post_validation) j
    CROSS JOIN LATERAL jsonb_to_record(j) AS x(
        check_no integer,
        check_code text,
        status text,
        severity text,
        expected_value text,
        actual_value text,
        details text
    )
    WHERE upper(coalesce(x.status, '')) NOT IN ('PASS', 'INFO')
    ORDER BY x.check_no;

    /*
     * Return domain validation findings.
     */
    RETURN QUERY
    SELECT
        970000 + x.check_no,
        'DOMAIN_VALIDATION',
        'CHECK',
        'FIELD_DOMAIN',
        concat_ws('|', x.schema_name, x.table_name, x.field_name),
        'VALIDATE',
        x.status,
        x.severity,
        NULL::text,
        NULL::integer,
        false,
        concat_ws(' | ', x.check_code, x.actual_value, x.details)
    FROM jsonb_array_elements(v_domain_validation) j
    CROSS JOIN LATERAL jsonb_to_record(j) AS x(
        check_no integer,
        schema_name text,
        table_name text,
        field_name text,
        control_type text,
        check_code text,
        status text,
        severity text,
        actual_value text,
        details text
    )
    WHERE upper(coalesce(x.status, '')) NOT IN ('PASS', 'INFO')
    ORDER BY x.check_no;

    RETURN;

EXCEPTION
    WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS
            v_error_state = RETURNED_SQLSTATE,
            v_error_detail = PG_EXCEPTION_DETAIL;

        report_no := 999999;
        section := 'ERROR';
        item_type := 'COMPONENT';
        object_type := 'COMPONENT';
        object_key := coalesce(v_component_name, p_schema_name || '.' || p_table_name);
        action := 'ABORT_COMPONENT';
        status := 'ERROR';
        severity := 'CRITICAL';
        risk_level := NULL;
        risk_score := NULL;
        approval_required := false;
        details := concat_ws(
            ' | ',
            'SQLSTATE=' || coalesce(v_error_state, ''),
            SQLERRM,
            nullif(v_error_detail, '')
        );
        RETURN NEXT;
        RETURN;
END;
$BODY$;

ALTER FUNCTION pulsar.fn_build_component(text, text, text, boolean, boolean, jsonb)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_build_component(text, text, text, boolean, boolean, jsonb)
    IS 'Analyzes and applies metadata-driven component builds, including authoring-time English title synchronization for dynamic pages and panel-executable functions.';
