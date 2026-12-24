-- Table: pulsar.table_1
-- Purpose: Align Activity Diagram ownership with Sprint Backlog creation
--          and keep Actor Introduction work in the Product Backlog.
-- Modified: 2026-12-24
-- Author: MHKolahi@gmail.com
-- In collaboration with GPT4 Chat Assistant: Bahram

BEGIN;

DO $$
DECLARE
    v_row_count integer;
BEGIN
    -- Validate the expected parent rules before changing methodology metadata.
    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.table_1
        WHERE row_no = 5
          AND upper(btrim(backlog)) = 'SB'
          AND upper(btrim(inquiry)) = 'SPRINT BACKLOG'
          AND upper(btrim(event)) = 'USECASE'
          AND upper(btrim(reaction)) = 'CREATE'
          AND upper(btrim(action)) = 'INSERT'
    ) THEN
        RAISE EXCEPTION
            'Table 1 correction aborted: expected Sprint Backlog rule (row 5) was not found.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pulsar.table_1
        WHERE row_no = 23
          AND upper(btrim(backlog)) = 'PB'
          AND upper(btrim(inquiry)) = 'ACTOR (PRODUCTS)'
          AND upper(btrim(event)) = 'OUTPUT'
          AND upper(btrim(reaction)) = 'CREATE'
          AND upper(btrim(action)) = 'INSERT'
    ) THEN
        RAISE EXCEPTION
            'Table 1 correction aborted: expected Actor (Products) rule (row 23) was not found.';
    END IF;

    -- Row 6: Activity Diagram belongs to the Sprint Backlog created by row 5.
    UPDATE pulsar.table_1
       SET event = 'Sprint Backlog',
           owner_row_no = 5
     WHERE row_no = 6
       AND upper(btrim(backlog)) = 'SB'
       AND upper(btrim(inquiry)) = 'ACTIVITY DIAGRAM'
       AND upper(btrim(reaction)) = 'CREATE'
       AND upper(btrim(action)) = 'INSERT';

    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    IF v_row_count <> 1 THEN
        RAISE EXCEPTION
            'Table 1 correction aborted: expected exactly one Activity Diagram rule (row 6), updated %.',
            v_row_count;
    END IF;

    -- Row 24: Actor Introduction is a PB-level Actor definition/update,
    -- not a Use Case-specific SB work product.
    UPDATE pulsar.table_1
       SET backlog = 'PB',
           owner_row_no = 23
     WHERE row_no = 24
       AND upper(btrim(backlog)) = 'SB'
       AND upper(btrim(inquiry)) = 'ACTOR (PRODUCTS)'
       AND upper(btrim(event)) = 'ACTOR (PRODUCTS)'
       AND upper(btrim(reaction)) = 'DESIGN'
       AND upper(btrim(action)) = 'UPDATE';

    GET DIAGNOSTICS v_row_count = ROW_COUNT;
    IF v_row_count <> 1 THEN
        RAISE EXCEPTION
            'Table 1 correction aborted: expected exactly one Actor Introduction rule (row 24), updated %.',
            v_row_count;
    END IF;

    -- Verify the resulting owner links and backlog classifications.
    IF NOT EXISTS (
        SELECT 1 FROM pulsar.table_1
        WHERE row_no = 6
          AND backlog = 'SB'
          AND event = 'Sprint Backlog'
          AND owner_row_no = 5
    ) THEN
        RAISE EXCEPTION
            'Table 1 correction failed verification for row 6.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pulsar.table_1
        WHERE row_no = 24
          AND backlog = 'PB'
          AND event = 'Actor (Products)'
          AND owner_row_no = 23
    ) THEN
        RAISE EXCEPTION
            'Table 1 correction failed verification for row 24.';
    END IF;
END;
$$;

COMMIT;

-- Verification query
SELECT row_no, pbi_sbi, rp, backlog, inquiry, reaction, event, owner_row_no
FROM pulsar.table_1
WHERE row_no IN (5, 6, 9, 10, 13, 15, 18, 20, 23, 24)
ORDER BY row_no;
