-- Table: pulsar.dynamic_page

CREATE TABLE IF NOT EXISTS pulsar.dynamic_page
(
    page_key text COLLATE pg_catalog."default" NOT NULL,
    page_type text COLLATE pg_catalog."default" NOT NULL DEFAULT 'O'::text,
    page_level text COLLATE pg_catalog."default" DEFAULT 'C'::text,
    "Page_desc" text COLLATE pg_catalog."default",
    c_auto_retrieve_default boolean NOT NULL DEFAULT TRUE,
    CONSTRAINT dynamic_page_pkey PRIMARY KEY (page_key)
)

TABLESPACE pg_default;

ALTER TABLE IF EXISTS pulsar.dynamic_page
    OWNER to postgres;

COMMENT ON TABLE pulsar.dynamic_page
    IS 'Dynamic page definitions / تعاریف صفحات پویا';

COMMENT ON COLUMN pulsar.dynamic_page.page_key
    IS 'Unique key identifying the dynamic page / کلید یکتای شناسایی صفحه پویا';

COMMENT ON COLUMN pulsar.dynamic_page.page_type
    IS 'Type of the dynamic page / نوع صفحه پویا';
COMMENT ON COLUMN pulsar.dynamic_page.c_auto_retrieve_default
    IS 'Developer-controlled default for automatic initial Grid data retrieval; user preferences may override this value.';
