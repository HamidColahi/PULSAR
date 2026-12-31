-- FUNCTION: pulsar.fn_ccu_get_component_names(text)

-- DROP FUNCTION IF EXISTS pulsar.fn_ccu_get_component_names(text);

CREATE OR REPLACE FUNCTION pulsar.fn_ccu_get_component_names(
	p_table_name text)
    RETURNS TABLE(grid_component_name text, form_component_name text, page_key text) 
    LANGUAGE 'plpgsql'
    COST 100
    IMMUTABLE PARALLEL SAFE 
    ROWS 1000

AS $BODY$
DECLARE
    v_table_name text;
BEGIN
    -------------------------------------------------------------------------
    -- Normalize and validate the table name.
    -------------------------------------------------------------------------

    v_table_name := lower(btrim(p_table_name));

    IF v_table_name IS NULL OR v_table_name = '' THEN
        RAISE EXCEPTION
            'Component naming: table name is required'
            USING ERRCODE = '22023';
    END IF;

    IF v_table_name LIKE '%.%'
       OR v_table_name ~ '[[:space:]]' THEN
        RAISE EXCEPTION
            'Component naming: provide an unqualified table name without whitespace'
            USING ERRCODE = '22023';
    END IF;

    -------------------------------------------------------------------------
    -- Generate standardized component and page names.
    -------------------------------------------------------------------------

    grid_component_name := 'dw_' || v_table_name || '_grid';
    form_component_name := 'dw_' || v_table_name || '_form';
    page_key := 'page_' || v_table_name || '_grid';

    RETURN NEXT;
END;
$BODY$;

ALTER FUNCTION pulsar.fn_ccu_get_component_names(text)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_ccu_get_component_names(text)
    IS 'Generate standardized component and page names for a source table. Normalizes and validates an unqualified table name, then returns the corresponding grid component, form component, and page key.';
