-- FUNCTION: pulsar.fn_colony_inception(bigint)
-- Purpose: Initialize the project Product Backlog and return actionable,
-- bilingual guidance for completing the new record and starting Table 1 row 2.
-- Change Date: 2026-12-18 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram

CREATE OR REPLACE FUNCTION pulsar.fn_colony_inception(
    p_c_project_id bigint)
RETURNS jsonb
LANGUAGE plpgsql
COST 100
VOLATILE
PARALLEL UNSAFE
AS $BODY$
DECLARE
    v_project pulsar.t_cln_project%ROWTYPE;
    v_rule pulsar.table_1%ROWTYPE;
    v_next_rule pulsar.table_1%ROWTYPE;
    v_existing pulsar.t_cln_product_backlog%ROWTYPE;

    v_pb_id bigint;
    v_pb_code varchar(50);
    v_pb_title varchar(500);
    v_description text;
    v_status text;
BEGIN
    -- Lock the project to prevent concurrent initialization.
    SELECT p.*
    INTO v_project
    FROM pulsar.t_cln_project AS p
    WHERE p.c_project_id = p_c_project_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Project % does not exist.', p_c_project_id;
    END IF;

    -- Table 1 row 1 is the authoritative Inception rule.
    SELECT t.*
    INTO v_rule
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 1;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Colony rule row 1 does not exist in pulsar.table_1.';
    END IF;

    IF upper(trim(v_rule.backlog)) <> 'PB'
       OR upper(trim(v_rule.event)) <> 'COLONY INCEPTION'
       OR upper(trim(v_rule.reaction)) <> 'START'
    THEN
        RAISE EXCEPTION 'Table 1 row 1 is not a valid Colony Inception rule.';
    END IF;

    -- Row 2 defines the next methodological action after PB initialization.
    SELECT t.*
    INTO v_next_rule
    FROM pulsar.table_1 AS t
    WHERE t.row_no = 2;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Colony next-step rule row 2 does not exist in pulsar.table_1.';
    END IF;

    IF upper(trim(v_next_rule.backlog)) <> 'PB'
       OR upper(trim(v_next_rule.inquiry)) <> 'USECASE'
       OR upper(trim(v_next_rule.reaction)) <> 'REQUEST'
    THEN
        RAISE EXCEPTION
            'Table 1 row 2 is not a valid Primary Use Case derivation rule.';
    END IF;

    -- Reuse the existing Inception record when the function is called again.
    SELECT b.*
    INTO v_existing
    FROM pulsar.t_cln_product_backlog AS b
    WHERE b.c_project_id = p_c_project_id
      AND b.c_pb_colony_backlog = v_rule.backlog
      AND b.c_pb_colony_inquiry = v_rule.inquiry
      AND b.c_pb_colony_event = v_rule.event
      AND b.c_pb_colony_reaction = v_rule.reaction
    LIMIT 1;

    IF FOUND THEN
        v_status := 'ALREADY_INITIALIZED';
        v_pb_id := v_existing.c_pb_id;
        v_pb_code := v_existing.c_pb_code;
        v_pb_title := v_existing.c_pb_title;
    ELSE
        -- Never initialize over unrelated PB records.
        IF EXISTS (
            SELECT 1
            FROM pulsar.t_cln_product_backlog AS b
            WHERE b.c_project_id = p_c_project_id
        ) THEN
            RAISE EXCEPTION
                'Project % already has PB records but no Inception record. Initialization was cancelled.',
                p_c_project_id;
        END IF;

        v_status := 'CREATED';
        v_pb_code := 'PB-' || p_c_project_id::text || '-INIT';

        -- The root backlog title is fixed; the actual product name is stored
        -- separately in c_pb_product.
        v_pb_title := 'Product Backlog';

        v_description := format(
            'Colony Inception. Event: %s; Reaction: %s; Inquiry: %s; Action: %s; Start State: %s; Final State: %s.',
            v_rule.event,
            v_rule.reaction,
            v_rule.inquiry,
            COALESCE(v_rule.action, ''),
            COALESCE(v_rule.start_state, ''),
            COALESCE(v_rule.final_state, '')
        );

        INSERT INTO pulsar.t_cln_product_backlog (
            c_pb_code,
            c_pb_title,
            c_pb_description,
            c_pb_type,
            c_pb_status,
            c_pb_source,
            c_project_id,
            c_pb_colony_backlog,
            c_pb_colony_inquiry,
            c_pb_colony_event,
            c_pb_colony_reaction
        )
        VALUES (
            v_pb_code,
            v_pb_title,
            v_description,
            'PRODUCT_BACKLOG',
            upper(trim(v_rule.final_state)),
            'COLONY',
            p_c_project_id,
            v_rule.backlog,
            v_rule.inquiry,
            v_rule.event,
            v_rule.reaction
        )
        RETURNING c_pb_id INTO v_pb_id;
    END IF;

    -- Both CREATED and ALREADY_INITIALIZED return the same actionable report.
    RETURN jsonb_build_object(
        'status', v_status,
        'project_id', p_c_project_id,
        'c_pb_id', v_pb_id,
        'c_pb_code', v_pb_code,
        'c_pb_title', v_pb_title,
        'message',
            CASE WHEN v_status = 'CREATED'
                THEN 'The project Product Backlog was created. Complete the fields listed in field_guidance.'
                ELSE 'The project Product Backlog already exists. Review and complete the fields listed in field_guidance.'
            END,
        'message_fa',
            CASE WHEN v_status = 'CREATED'
                THEN 'رکورد اصلی Product Backlog ایجاد شد. فیلدهای مشخص‌شده در راهنمای تکمیل را وارد و ذخیره کنید.'
                ELSE 'رکورد اصلی Product Backlog از قبل وجود دارد. فیلدهای مشخص‌شده در راهنمای تکمیل را بررسی و در صورت نیاز تکمیل کنید.'
            END,
        'current_rule', jsonb_build_object(
            'row_no', v_rule.row_no,
            'backlog', v_rule.backlog,
            'pbi_sbi', v_rule.pbi_sbi,
            'rp', v_rule.rp,
            'start_state', v_rule.start_state,
            'action', v_rule.action,
            'inquiry', v_rule.inquiry,
            'reaction', v_rule.reaction,
            'event', v_rule.event,
            'final_state', v_rule.final_state,
            'guidance_md', v_rule.guidance_md,
            'guidance_md_fa', v_rule.guidance_md_fa
        ),
        'record', jsonb_build_object(
            'c_pb_id', v_pb_id,
            'c_pb_code', v_pb_code,
            'c_pb_title', v_pb_title,
            'c_pb_type', CASE WHEN v_status = 'CREATED'
                THEN 'PRODUCT_BACKLOG' ELSE v_existing.c_pb_type END,
            'c_pb_status', CASE WHEN v_status = 'CREATED'
                THEN upper(trim(v_rule.final_state)) ELSE v_existing.c_pb_status END
        ),
        'how_to_complete',
            jsonb_build_object(
                'en', 'Open the PB Grid, select the Product Backlog record identified above, enter edit mode, complete the required fields below, and save the record.',
                'fa', 'در PB Grid رکورد Product Backlog با کد و شناسه بالا را انتخاب کنید، وارد حالت ویرایش شوید، فیلدهای ضروری زیر را تکمیل و رکورد را ذخیره کنید.'
            ),
        'field_guidance', jsonb_build_array(
            jsonb_build_object(
                'field', 'c_pb_product',
                'label_en', 'Product name',
                'label_fa', 'نام محصول',
                'required', true,
                'instructions_en', 'Enter the official or agreed name of the software product/system. This is the product name, not the Product Backlog title and not a Use Case name.',
                'instructions_fa', 'نام رسمی یا مورد توافق محصول/سیستم نرم‌افزاری را وارد کنید. این مقدار نام محصول است؛ نه عنوان Product Backlog و نه نام یک Use Case.'
            ),
            jsonb_build_object(
                'field', 'c_pb_description',
                'label_en', 'Product vision and scope',
                'label_fa', 'چشم‌انداز و محدوده محصول',
                'required', true,
                'instructions_en', 'Describe why the product is needed, its main goals and expected value, its principal users or beneficiaries, and the broad business/operational scope. Record important boundaries or exclusions when known. Do not try to enumerate all Use Cases here; those are identified as Primary Use Cases in the next step.',
                'instructions_fa', 'توضیح دهید محصول چرا موردنیاز است، اهداف اصلی و ارزش مورد انتظار آن چیست، کاربران یا بهره‌مندان اصلی چه کسانی هستند و محدوده کلی کسب‌وکار/عملیات آن چیست. در صورت مشخص‌بودن، مرزها و موارد خارج از محدوده را نیز ثبت کنید. در این فیلد فهرست کامل Use Caseها را ننویسید؛ شناسایی آن‌ها در گام بعد و در قالب Primary Use Case انجام می‌شود.'
            ),
            jsonb_build_object(
                'field', 'c_pb_owner_id',
                'label_en', 'Product Owner',
                'label_fa', 'مالک محصول',
                'required', false,
                'instructions_en', 'If the Product Owner has been identified and has a PULSAR user account, select that account using the appropriate user selector. Do not enter a display name or arbitrary UUID as text. If the role has not yet been assigned, leave this field empty and resolve it with the project stakeholders.',
                'instructions_fa', 'اگر Product Owner مشخص شده و در PULSAR حساب کاربری دارد، حساب او را از طریق انتخاب‌گر کاربر انتخاب کنید. نام نمایشی یا UUID دلخواه را به‌صورت متن وارد نکنید. اگر هنوز این مسئولیت تعیین نشده است، فیلد را خالی بگذارید و با ذی‌نفعان پروژه مشخص کنید.'
            ),
            jsonb_build_object(
                'field', 'c_pb_module',
                'label_en', 'Product module',
                'label_fa', 'ماژول محصول',
                'required', false,
                'instructions_en', 'Leave this field empty for the root Product Backlog. It is intended for backlog items that belong to a specific product module.',
                'instructions_fa', 'برای رکورد اصلی Product Backlog این فیلد را خالی بگذارید. این فیلد برای آیتم‌هایی است که به یک ماژول مشخص از محصول تعلق دارند.'
            ),
            jsonb_build_object(
                'field', 'c_pb_title',
                'label_en', 'Product Backlog title',
                'label_fa', 'عنوان Product Backlog',
                'required', false,
                'system_managed', true,
                'instructions_en', 'Keep the system-generated title "Product Backlog". The actual product name belongs in c_pb_product.',
                'instructions_fa', 'عنوان تولیدشده توسط سیستم یعنی «Product Backlog» را حفظ کنید. نام واقعی محصول باید در c_pb_product ثبت شود.'
            ),
            jsonb_build_object(
                'field', 'c_pb_code',
                'label_en', 'Backlog code',
                'label_fa', 'کد بک‌لاگ',
                'required', false,
                'system_managed', true,
                'instructions_en', 'Read-only identifier generated by the system; do not modify it.',
                'instructions_fa', 'شناسه‌ای است که سیستم تولید کرده است؛ آن را تغییر ندهید.'
            ),
            jsonb_build_object(
                'field', 'c_pb_type',
                'label_en', 'Backlog type',
                'label_fa', 'نوع بک‌لاگ',
                'required', false,
                'system_managed', true,
                'instructions_en', 'Keep PRODUCT_BACKLOG. This root record represents the project backlog, not an individual Use Case.',
                'instructions_fa', 'مقدار PRODUCT_BACKLOG را حفظ کنید. این رکورد ریشه، نماینده بک‌لاگ کل پروژه است، نه یک Use Case مستقل.'
            ),
            jsonb_build_object(
                'field', 'c_pb_status',
                'label_en', 'Backlog status',
                'label_fa', 'وضعیت بک‌لاگ',
                'required', false,
                'system_managed', true,
                'instructions_en', 'Keep the Table 1 row 1 final state Ready. Do not mark the project backlog Completed merely because the record was created.',
                'instructions_fa', 'وضعیت نهایی سطر ۱ جدول یعنی Ready را حفظ کنید. صرف ایجاد رکورد به معنی تکمیل Product Backlog یا تغییر وضعیت آن به Completed نیست.'
            ),
            jsonb_build_object(
                'field', 'c_pb_priority',
                'label_en', 'Priority',
                'label_fa', 'اولویت',
                'required', false,
                'instructions_en', 'Do not interpret the first-level priority of Primary Use Cases in Table 1 row 2 as a priority change for this root Product Backlog record. Keep the existing default unless a project-level policy explicitly requires otherwise.',
                'instructions_fa', 'اولویت سطح اول Primary Use Caseها در سطر ۲ جدول را با اولویت رکورد اصلی Product Backlog اشتباه نگیرید. مقدار پیش‌فرض را حفظ کنید، مگر اینکه سیاست مشخص پروژه چیز دیگری تعیین کرده باشد.'
            )
        ),
        'next_step', jsonb_build_object(
            'row_no', v_next_rule.row_no,
            'backlog', v_next_rule.backlog,
            'pbi_sbi', v_next_rule.pbi_sbi,
            'rp', v_next_rule.rp,
            'start_state', v_next_rule.start_state,
            'action', v_next_rule.action,
            'inquiry', v_next_rule.inquiry,
            'reaction', v_next_rule.reaction,
            'event', v_next_rule.event,
            'final_state', v_next_rule.final_state,
            'guidance_md', v_next_rule.guidance_md,
            'guidance_md_fa', v_next_rule.guidance_md_fa,
            'instruction_en', 'Work with the Product Owner and representatives of the most important organizational units. Identify their most important activities and express each high-value user goal as a Primary Use Case. Create one separate PB item for each selected Primary Use Case. Keep the initial set limited and assign the first-level priority according to the Colony rule.',
            'instruction_fa', 'با همکاری Product Owner و نمایندگان مهم‌ترین واحدهای سازمانی، فعالیت‌های کلیدی آن‌ها را شناسایی کنید. هر هدف باارزش کاربر را به‌صورت یک Primary Use Case تعریف کنید. برای هر PUC منتخب، یک آیتم مستقل در PB بسازید. تعداد موارد اولیه را محدود نگه دارید و اولویت سطح اول را مطابق قاعده Colony اعمال کنید.',
            'creation_note_en', 'The next-step guidance describes the work to perform; this function does not create Primary Use Case records automatically.',
            'creation_note_fa', 'این بخش فقط راهنمای گام بعدی است؛ این تابع به‌صورت خودکار رکورد Primary Use Case ایجاد نمی‌کند.'
        ),
        'completion_checklist', jsonb_build_object(
            'en', jsonb_build_array(
                'Product name is entered in c_pb_product.',
                'Product vision and broad scope are documented in c_pb_description.',
                'Product Owner is assigned when known.',
                'The root title, code, type, and Table 1 state remain system-managed.',
                'The record is saved in PB Grid.'
            ),
            'fa', jsonb_build_array(
                'نام محصول در c_pb_product ثبت شده است.',
                'چشم‌انداز و محدوده کلی محصول در c_pb_description مستند شده است.',
                'در صورت مشخص‌بودن Product Owner، مالک محصول تعیین شده است.',
                'عنوان، کد، نوع و وضعیت رکورد ریشه که تحت مدیریت سیستم هستند تغییر نکرده‌اند.',
                'رکورد در PB Grid ذخیره شده است.'
            )
        )
    );
END;
$BODY$;

ALTER FUNCTION pulsar.fn_colony_inception(bigint)
    OWNER TO postgres;

COMMENT ON FUNCTION pulsar.fn_colony_inception(bigint)
    IS 'Initializes the project Product Backlog and returns bilingual, Table 1-driven instructions for completing the root PB record and identifying Primary Use Cases.';
