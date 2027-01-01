/*
File: PULSAR/SQL/dynamic_configuration_field_guidance.sql
Description: Bilingual Field Guidance for components_config and field_domain_config.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram

The script derives component/mode coverage from registered components_config metadata.
It writes only configured field/mode identities and is safe to execute repeatedly.
*/

BEGIN;

WITH field_meaning(field_name, en, fa, system_managed) AS (
    VALUES
    ('component_name', 'the registered dynamic component whose field behavior is being configured', 'نام مؤلفه پویای ثبت‌شده‌ای است که رفتار فیلدهای آن پیکربندی می‌شود', false),
    ('field_name', 'the physical column whose behavior is being configured; it must belong to the component backing table', 'ستون فیزیکی‌ای است که رفتار آن پیکربندی می‌شود؛ این ستون باید متعلق به جدول پشتیبان مؤلفه باشد', false),
    ('field_mode', 'the operation context for this configuration: list, view, insert, update, or delete', 'زمینه عملیاتی این پیکربندی است: list، view، insert، update یا delete', false),
    ('search_mode', 'the search behavior used for this field when it participates in the search interface', 'رفتار جستجوی این فیلد را هنگام حضور در رابط جستجو تعیین می‌کند', false),
    ('visible_in_form', 'whether the field is displayed in the Form for the configured mode', 'مشخص می‌کند فیلد در فرم و در حالت پیکربندی‌شده نمایش داده شود یا خیر', false),
    ('visible_in_grid', 'whether the field is displayed as a column in the Grid', 'مشخص می‌کند فیلد به‌عنوان ستون در Grid نمایش داده شود یا خیر', false),
    ('visible_in_search', 'whether the field is available in the search interface', 'مشخص می‌کند فیلد در رابط جستجو در دسترس باشد یا خیر', false),
    ('is_readonly', 'the legacy read-only flag used when field_edit_policy is DEFAULT', 'پرچم قدیمی فقط‌خواندنی بودن است که هنگام DEFAULT بودن field_edit_policy اعمال می‌شود', false),
    ('default_value', 'the configured constant value used only when default_value_source is CONSTANT', 'مقدار ثابت پیکربندی‌شده است که فقط در صورت CONSTANT بودن default_value_source استفاده می‌شود', false),
    ('label_color', 'the presentation color of the field label; use a valid UI-supported color value', 'رنگ نمایشی برچسب فیلد است؛ از مقداری استفاده کنید که رابط کاربری پشتیبانی می‌کند', false),
    ('control_type', 'the UI control used to render or edit the field; it must be compatible with the field data and any domain configuration', 'کنترل رابط کاربری برای نمایش یا ویرایش فیلد است؛ باید با نوع داده فیلد و تنظیمات Domain آن سازگار باشد', false),
    ('ordering_index', 'the field position within the Form or Grid configuration; use a deliberate sequence and avoid duplicate positions where ordering must be deterministic', 'جایگاه فیلد در ترتیب فرم یا Grid است؛ ترتیب مشخصی تعیین کنید و در موارد نیازمند ترتیب قطعی از شماره‌های تکراری پرهیز کنید', false),
    ('null_able', 'whether the field may be left NULL; this setting must agree with database constraints and business validation', 'مشخص می‌کند فیلد می‌تواند NULL باشد یا خیر؛ این تنظیم باید با محدودیت‌های پایگاه داده و اعتبارسنجی کسب‌وکار سازگار باشد', false),
    ('accepted_mime_types', 'the allowed MIME types or filename extensions for file-upload controls; specify only formats the application is prepared to validate and handle', 'نوع‌های MIME یا پسوندهای مجاز برای کنترل بارگذاری فایل را تعیین می‌کند؛ فقط قالب‌هایی را مجاز کنید که برنامه توان اعتبارسنجی و پردازش آن‌ها را دارد', false),
    ('max_file_size_bytes', 'the maximum upload size in bytes for this file field; choose a positive limit consistent with application and infrastructure limits', 'حداکثر اندازه فایل بارگذاری‌شده بر حسب بایت است؛ حد مثبت و سازگار با محدودیت‌های برنامه و زیرساخت تعیین کنید', false),
    ('field_sort', 'the sorting policy: 0 disabled, 1 user-controlled, 2 forced descending, or 3 forced ascending', 'سیاست مرتب‌سازی را تعیین می‌کند: صفر غیرفعال، یک انتخاب کاربر، دو نزولی اجباری و سه صعودی اجباری', false),
    ('field_sort_order', 'the priority of a forced sort within the component and mode; it is required for forced sorting and must be unique where the database constraint applies', 'اولویت مرتب‌سازی اجباری در مؤلفه و حالت را تعیین می‌کند؛ برای مرتب‌سازی اجباری لازم است و باید مطابق محدودیت پایگاه داده یکتا باشد', false),
    ('aggregate_enabled', 'whether aggregate operations are enabled for this Grid field; enable only for data types and operations that have meaningful aggregate semantics', 'مشخص می‌کند عملیات تجمیعی برای این فیلد در Grid فعال باشد یا خیر؛ فقط برای نوع داده و عملیات دارای معنای تجمیعی معتبر فعال کنید', false),
    ('grid_width_px', 'the preferred Grid column width in pixels; leave NULL to use the layout default', 'عرض ترجیحی ستون Grid بر حسب پیکسل است؛ برای استفاده از مقدار پیش‌فرض چیدمان، NULL باقی بگذارید', false),
    ('grid_min_width_px', 'the minimum Grid column width in pixels; keep it within the supported UI bounds and below or equal to the maximum width', 'حداقل عرض ستون Grid بر حسب پیکسل است؛ آن را در محدوده پشتیبانی‌شده رابط کاربری و کوچک‌تر یا مساوی حداکثر عرض قرار دهید', false),
    ('grid_max_width_px', 'the maximum Grid column width in pixels; keep it within the supported UI bounds and above or equal to the minimum width', 'حداکثر عرض ستون Grid بر حسب پیکسل است؛ آن را در محدوده پشتیبانی‌شده رابط کاربری و بزرگ‌تر یا مساوی حداقل عرض قرار دهید', false),
    ('content_format', 'the expected content format for the field, such as plain text or a supported structured format; use only formats recognized by the renderer', 'قالب محتوای مورد انتظار فیلد، مانند متن ساده یا قالب ساخت‌یافته پشتیبانی‌شده است؛ فقط قالب‌های شناخته‌شده توسط نمایشگر را انتخاب کنید', false),
    ('is_rtl', 'whether the field content should use right-to-left text direction; set according to the content language and presentation needs', 'مشخص می‌کند محتوای فیلد با جهت راست‌به‌چپ نمایش داده شود یا خیر؛ آن را متناسب با زبان محتوا و نیاز نمایشی تنظیم کنید', false),
    ('grid_editable', 'whether direct editing in the Grid is allowed, subject to page UPDATE authorization and backend validation', 'مشخص می‌کند ویرایش مستقیم در Grid مجاز باشد یا خیر؛ این قابلیت همچنان تابع مجوز UPDATE صفحه و اعتبارسنجی Backend است', false),
    ('field_edit_policy', 'the edit policy: DEFAULT follows ordinary metadata rules, FORCE_READONLY prevents editing, and FORCE_EDITABLE permits editing where valid; Grid-scope protection remains higher priority', 'سیاست ویرایش را تعیین می‌کند: DEFAULT تابع قواعد عادی فراداده، FORCE_READONLY مانع ویرایش و FORCE_EDITABLE مجازکننده ویرایش در شرایط معتبر است؛ حفاظت Grid Scope اولویت بالاتری دارد', false),
    ('default_value_source', 'the initialization source: NONE, GRID, SYSTEM, or CONSTANT; defaults fill empty values only and must not overwrite explicit input or later user edits', 'منبع مقداردهی اولیه را تعیین می‌کند: NONE، GRID، SYSTEM یا CONSTANT؛ مقدار پیش‌فرض فقط خانه خالی را پر می‌کند و نباید ورودی صریح یا ویرایش بعدی کاربر را بازنویسی کند', false),
    ('schema_name', 'the database schema containing the target table; select the exact schema that owns the physical table', 'نام Schema پایگاه داده‌ای است که جدول مقصد در آن قرار دارد؛ Schema مالک جدول فیزیکی را دقیق انتخاب کنید', false),
    ('table_name', 'the physical table containing the field for which a selectable control or domain is defined', 'نام جدول فیزیکی‌ای است که فیلد موردنظر برای آن کنترل انتخابی یا Domain تعریف می‌شود', false),
    ('dddw_select_sql', 'the SELECT statement used to retrieve selectable rows for a DDDW control; return the value and display columns expected by the domain-options service, use deterministic aliases, and never concatenate untrusted user input', 'دستور SELECT برای دریافت گزینه‌های کنترل DDDW است؛ ستون مقدار و ستون نمایشی مورد انتظار سرویس Domain Options را برگردانید، از Aliasهای قطعی استفاده کنید و هرگز ورودی غیرقابل‌اعتماد کاربر را به SQL متصل نکنید', false),
    ('c_project_id', 'the project scope to which this domain configuration belongs; leave NULL only when the domain is intentionally global according to the application rules', 'محدوده پروژه‌ای است که این پیکربندی Domain به آن تعلق دارد؛ فقط زمانی NULL بگذارید که طبق قواعد برنامه، Domain عمداً سراسری باشد', false),
    ('c_state', 'the PULSAR-managed lifecycle or record state; follow the established state-transition rules and do not invent state values', 'وضعیت رکورد یا چرخه عمر تحت مدیریت PULSAR است؛ از قواعد تثبیت‌شده تغییر وضعیت پیروی کنید و مقدار وضعیت جدیدی اختراع نکنید', true)
),
registered_fields AS (
    SELECT DISTINCT
        cb.component_name,
        cc.field_name,
        cc.field_mode
    FROM pulsar.components_base cb
    JOIN pulsar.components_config cc
      ON cc.component_name = cb.component_name
    WHERE (cb.schm_name, cb.tbl_name) IN (
        ('pulsar', 'components_config'),
        ('pulsar', 'field_domain_config')
    )
      AND cc.field_mode IN ('list', 'view', 'insert', 'update', 'delete')
),
localized AS (
    SELECT
        rf.component_name || '.' || rf.field_name || '.' || rf.field_mode AS item_code,
        lang.language_code,
        CASE rf.field_mode
            WHEN 'list' THEN
                CASE lang.language_code
                    WHEN 'en' THEN 'In the Grid, this field represents ' || fm.en || '. Use the displayed value to identify, compare, or review configured records. Check that its visibility and sorting behavior support the intended Grid workflow.'
                    ELSE 'در Grid، این فیلد بیانگر ' || fm.fa || ' است. از مقدار نمایش‌داده‌شده برای شناسایی، مقایسه یا بررسی رکوردهای پیکربندی استفاده کنید. اطمینان حاصل کنید نمایش و مرتب‌سازی آن با جریان کاری Grid سازگار است.'
                END
            WHEN 'insert' THEN
                CASE lang.language_code
                    WHEN 'en' THEN CASE WHEN fm.system_managed THEN 'This is a system-managed field representing ' || fm.en || '. Do not enter or invent its value manually; allow the established PULSAR lifecycle mechanism to manage it.' ELSE 'Configure this field to represent ' || fm.en || '. Before saving, verify the target component/table and the intended mode. Keep the value consistent with database constraints and related field settings.' END
                    ELSE CASE WHEN fm.system_managed THEN 'این فیلد سیستمی است و ' || fm.fa || '. مقدار آن را دستی وارد یا جعل نکنید؛ مدیریت آن را به سازوکار تثبیت‌شده چرخه عمر PULSAR واگذار کنید.' ELSE 'این فیلد را برای بیان ' || fm.fa || ' پیکربندی کنید. پیش از ذخیره، مؤلفه/جدول مقصد و حالت موردنظر را بررسی کنید. مقدار آن باید با محدودیت‌های پایگاه داده و تنظیمات فیلدهای مرتبط سازگار باشد.' END
                END
            WHEN 'update' THEN
                CASE lang.language_code
                    WHEN 'en' THEN CASE WHEN fm.system_managed THEN 'This field is system-managed and represents ' || fm.en || '. Review it when necessary, but do not change it manually. Use the authorized PULSAR state-management workflow.' ELSE 'Review whether this setting still correctly represents ' || fm.en || '. Change it only when the intended component behavior or domain definition changes. Check compatibility with related metadata and existing records before saving.' END
                    ELSE CASE WHEN fm.system_managed THEN 'این فیلد سیستمی است و ' || fm.fa || '. در صورت نیاز آن را بررسی کنید، اما دستی تغییر ندهید. از جریان کاری مجاز مدیریت وضعیت در PULSAR استفاده کنید.' ELSE 'بررسی کنید آیا این تنظیم همچنان ' || fm.fa || ' را به‌درستی بیان می‌کند. فقط هنگام تغییر رفتار موردنظر مؤلفه یا تعریف Domain آن را اصلاح کنید. پیش از ذخیره، سازگاری فراداده مرتبط و رکوردهای موجود را بررسی کنید.' END
                END
            WHEN 'view' THEN
                CASE lang.language_code
                    WHEN 'en' THEN 'This field represents ' || fm.en || '. Interpret the stored value in the context of this component and mode. For policy fields, distinguish configuration intent from backend authorization and validation.'
                    ELSE 'این فیلد بیانگر ' || fm.fa || ' است. مقدار ذخیره‌شده را در چارچوب همین مؤلفه و حالت تفسیر کنید. در فیلدهای سیاست‌گذاری، قصد پیکربندی را از مجوزدهی و اعتبارسنجی Backend متمایز بدانید.'
                END
            WHEN 'delete' THEN
                CASE lang.language_code
                    WHEN 'en' THEN 'This value represents ' || fm.en || '. Before deleting this configuration record, verify that the selected component, field, and mode are correct and that removing the metadata will not unintentionally change the Form, Grid, search, or domain-options behavior. Deleting this metadata does not itself delete the underlying business data.'
                    ELSE 'این مقدار بیانگر ' || fm.fa || ' است. پیش از حذف این رکورد پیکربندی، مؤلفه، فیلد و حالت انتخاب‌شده را بررسی کنید و مطمئن شوید حذف فراداده باعث تغییر ناخواسته رفتار فرم، Grid، جستجو یا گزینه‌های Domain نمی‌شود. حذف این فراداده به‌خودی‌خود داده کسب‌وکار را حذف نمی‌کند.'
                END
        END AS translated_text
    FROM registered_fields rf
    JOIN field_meaning fm ON fm.field_name = rf.field_name
    CROSS JOIN (VALUES ('en'), ('fa')) AS lang(language_code)
)
INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
SELECT item_code, language_code, translated_text
FROM localized
WHERE translated_text IS NOT NULL
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
