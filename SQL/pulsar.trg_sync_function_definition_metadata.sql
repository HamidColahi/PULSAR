-- FUNCTION: pulsar.trg_sync_function_definition_metadata()

CREATE OR REPLACE FUNCTION pulsar.trg_sync_function_definition_metadata()
    RETURNS trigger
    LANGUAGE 'plpgsql'
    COST 100
    VOLATILE NOT LEAKPROOF
AS $BODY$
DECLARE
    v_parameter_result jsonb;
    v_output_result jsonb;
BEGIN
    IF TG_OP = 'UPDATE'
       AND NEW.source_code IS NOT DISTINCT FROM OLD.source_code
    THEN
        RETURN NEW;
    END IF;

    /*
     * The synchronization functions must return their metadata
     * without issuing UPDATE against t_function_definition.
     */
    v_parameter_result :=
        pulsar.fn_sync_function_parameters(NEW.function_name);

    v_output_result :=
        pulsar.fn_sync_function_output_definition(NEW.function_name);

    RETURN NEW;
END;
$BODY$;

ALTER FUNCTION pulsar.trg_sync_function_definition_metadata()
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.trg_sync_function_definition_metadata()
    IS 'Synchronizes function parameter and output metadata when a function definition is inserted or its source code changes.';
