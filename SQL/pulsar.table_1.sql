-- Table: pulsar.table_1
-- Modified: 2026-12-11 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram

CREATE TABLE IF NOT EXISTS pulsar.table_1
(
    row_no integer NOT NULL,
    pbi_sbi text COLLATE pg_catalog."default",
    rp text COLLATE pg_catalog."default",
    backlog text COLLATE pg_catalog."default" NOT NULL,
    final_state text COLLATE pg_catalog."default",
    start_state text COLLATE pg_catalog."default",
    action text COLLATE pg_catalog."default",
    inquiry text COLLATE pg_catalog."default" NOT NULL,
    reaction text COLLATE pg_catalog."default" NOT NULL,
    event text COLLATE pg_catalog."default" NOT NULL,
    guidance_pdf bytea,
    guidance_md text COLLATE pg_catalog."default",
    owner_row_no integer,
    CONSTRAINT pk_table_1 PRIMARY KEY (row_no),
    CONSTRAINT ukey_tab_1 UNIQUE (backlog, inquiry, event, reaction),
    CONSTRAINT ck_table_1_row_no CHECK (row_no > 0)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.table_1
    ADD COLUMN IF NOT EXISTS guidance_md text COLLATE pg_catalog."default";

ALTER TABLE IF EXISTS pulsar.table_1
    ADD COLUMN IF NOT EXISTS guidance_md_fa text COLLATE pg_catalog."default";

ALTER TABLE IF EXISTS pulsar.table_1
    ADD COLUMN IF NOT EXISTS owner_row_no integer;

DO $
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_catalog.pg_constraint
        WHERE conrelid = 'pulsar.table_1'::regclass
          AND conname = 'fk_table_1_ref_table_1'
    ) THEN
        ALTER TABLE pulsar.table_1
            ADD CONSTRAINT fk_table_1_ref_table_1
            FOREIGN KEY (owner_row_no)
            REFERENCES pulsar.table_1 (row_no)
            MATCH SIMPLE ON UPDATE NO ACTION ON DELETE NO ACTION NOT VALID;
    END IF;
END;
$;

CREATE INDEX IF NOT EXISTS ix_table_1_owner_row_no
    ON pulsar.table_1 (owner_row_no);

ALTER TABLE IF EXISTS pulsar.table_1
    OWNER to postgres;

COMMENT ON TABLE pulsar.table_1
    IS 'table_1 @ROOT@';

COMMENT ON COLUMN pulsar.table_1.row_no
    IS 'Original methodology row number and primary key';

COMMENT ON COLUMN pulsar.table_1.pbi_sbi
    IS 'PBI or SBI work product name';

COMMENT ON COLUMN pulsar.table_1.rp
    IS 'Reference Point (RP) as defined in Colony Table 1';

COMMENT ON COLUMN pulsar.table_1.backlog
    IS 'Backlog classification, such as PB or SB';

COMMENT ON COLUMN pulsar.table_1.final_state
    IS 'Expected final state defined by the methodology';

COMMENT ON COLUMN pulsar.table_1.start_state
    IS 'Required starting state or starting condition';

COMMENT ON COLUMN pulsar.table_1.action
    IS 'Action to be performed';

COMMENT ON COLUMN pulsar.table_1.inquiry
    IS 'Inquiry associated with the action';

COMMENT ON COLUMN pulsar.table_1.reaction
    IS 'Reaction associated with the methodology event';

COMMENT ON COLUMN pulsar.table_1.event
    IS 'Event that activates the methodology rule';

COMMENT ON COLUMN pulsar.table_1.guidance_pdf
    IS 'PDF reference guide for the methodology rule/راهنمای مرجع پی دی اف برای قاعدهٔ متدلوژی';
-- Index: ix_table_1_event

-- DROP INDEX IF EXISTS pulsar.ix_table_1_event;

CREATE INDEX IF NOT EXISTS ix_table_1_event
    ON pulsar.table_1 USING btree
    (event COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default;
-- Index: ix_table_1_inquiry

-- DROP INDEX IF EXISTS pulsar.ix_table_1_inquiry;

CREATE INDEX IF NOT EXISTS ix_table_1_inquiry
    ON pulsar.table_1 USING btree
    (inquiry COLLATE pg_catalog."default" ASC NULLS LAST)
    TABLESPACE pg_default;

COMMENT ON COLUMN pulsar.table_1.guidance_md
    IS 'Canonical Markdown guidance for the Colony methodology rule';

COMMENT ON COLUMN pulsar.table_1.guidance_md_fa
    IS 'Persian Markdown guidance for the Colony methodology rule';

COMMENT ON COLUMN pulsar.table_1.owner_row_no
    IS 'References the methodological Owner rule in pulsar.table_1; it is not a developer ownership field';
