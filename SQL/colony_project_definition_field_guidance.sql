/*
File: PULSAR/SQL/colony_project_definition_field_guidance.sql
Description: Four-language insert guidance for all fields of the Colony project component.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Date: 2026-12-30

The guidance is intentionally concise (KISS) and avoids repeated explanations (DRY).
System-managed fields explicitly tell the Analyst not to enter values manually.
*/

BEGIN;

WITH guidance AS (
    SELECT *
    FROM (VALUES
        ('c_project_id',
         'The project ID is generated automatically by the database. Do not enter or change it manually.',
         'شناسه پروژه به‌صورت خودکار توسط پایگاه داده تولید می‌شود. آن را دستی وارد یا تغییر ندهید.',
         'يُنشأ معرّف المشروع تلقائيًا بواسطة قاعدة البيانات. لا تُدخله أو تغيّره يدويًا.',
         'Die Projekt-ID wird automatisch von der Datenbank erzeugt. Geben oder ändern Sie sie nicht manuell.'),
        ('c_project_code',
         'Assign a short, meaningful code that is unique across all projects. Do not use spaces. Example: UAH-2026.',
         'یک کد کوتاه و معنادار تعیین کنید که در میان تمام پروژه‌ها یکتا باشد. از فاصله استفاده نکنید. مثال: UAH-2026.',
         'حدّد رمزًا قصيرًا وذا معنى وفريدًا بين جميع المشاريع. تجنّب المسافات. مثال: UAH-2026.',
         'Vergeben Sie einen kurzen, aussagekräftigen und projektweit eindeutigen Code. Verwenden Sie keine Leerzeichen. Beispiel: UAH-2026.'),
        ('c_project_name',
         'Ask the Product Owner: “What should this development project be called?” Enter a clear name for the project, not the product. Example: Universal Advertising Hub Development.',
         'از مالک محصول بپرسید: «این پروژه توسعه را با چه نامی معرفی کنیم؟» نام روشن پروژه را ثبت کنید، نه نام محصول. مثال: توسعه مرکز جامع تبلیغات.',
         'اسأل مالك المنتج: «ما الاسم الذي ينبغي إطلاقه على مشروع التطوير هذا؟» أدخل اسمًا واضحًا للمشروع، وليس اسم المنتج. مثال: تطوير المركز الشامل للإعلانات.',
         'Fragen Sie den Product Owner: „Wie soll dieses Entwicklungsprojekt heißen?“ Tragen Sie den eindeutigen Projektnamen ein, nicht den Produktnamen. Beispiel: Entwicklung Universal Advertising Hub.'),
        ('c_project_product_name',
         'Ask the Product Owner: “What will the final product be called?” Enter its official or commercial name. Example: AdHub.',
         'از مالک محصول بپرسید: «نام محصول نهایی چه خواهد بود؟» نام رسمی یا تجاری محصول را ثبت کنید. مثال: AdHub.',
         'اسأل مالك المنتج: «ما اسم المنتج النهائي؟» أدخل الاسم الرسمي أو التجاري للمنتج. مثال: AdHub.',
         'Fragen Sie den Product Owner: „Wie wird das fertige Produkt heißen?“ Tragen Sie den offiziellen oder kommerziellen Produktnamen ein. Beispiel: AdHub.'),
        ('c_project_description',
         'Ask the Product Owner: “What business problem or need led to this project? What does the current situation look like, and which broad business areas are in scope?” Briefly record the business context and overall scope. Keep the vision and product goal in their own fields.',
         'از مالک محصول بپرسید: «چه مسئله یا نیازی در کسب‌وکار باعث تعریف این پروژه شده است؟ وضعیت فعلی چیست و پروژه به‌طور کلی چه حوزه‌هایی را پوشش می‌دهد؟» زمینه کسب‌وکار و محدوده کلی را کوتاه ثبت کنید. چشم‌انداز و هدف محصول را در فیلدهای جداگانه بنویسید.',
         'اسأل مالك المنتج: «ما المشكلة أو الحاجة التجارية التي أدت إلى هذا المشروع؟ ما الوضع الحالي، وما المجالات العامة التي يشملها المشروع؟» سجّل سياق العمل والنطاق العام بإيجاز. خصّص الرؤية وهدف المنتج لحقلَيهما.',
         'Fragen Sie den Product Owner: „Welches Geschäftsproblem oder welcher Bedarf hat dieses Projekt ausgelöst? Wie ist die aktuelle Situation und welche Geschäftsbereiche umfasst das Projekt grundsätzlich?“ Beschreiben Sie Geschäftskontext und Umfang kurz. Vision und Produktziel gehören in die dafür vorgesehenen Felder.'),
        ('c_project_product_vision',
         'Ask the Product Owner: “What position should the product reach in the long term, and what lasting value should it create for customers and the market?” Record the desired future state, not a feature list.',
         'از مالک محصول بپرسید: «محصول در بلندمدت باید به چه جایگاهی برسد و چه ارزش پایداری برای مشتریان و بازار ایجاد کند؟» تصویر آینده مطلوب را ثبت کنید، نه فهرست قابلیت‌ها.',
         'اسأل مالك المنتج: «ما المكانة التي ينبغي أن يصل إليها المنتج على المدى الطويل، وما القيمة المستدامة التي سيقدمها للعملاء والسوق؟» سجّل الحالة المستقبلية المنشودة، وليس قائمة بالميزات.',
         'Fragen Sie den Product Owner: „Welche Position soll das Produkt langfristig erreichen und welchen nachhaltigen Wert soll es für Kunden und Markt schaffen?“ Beschreiben Sie den gewünschten Zukunftszustand, keine Funktionsliste.'),
        ('c_project_product_goal',
         'Ask the Product Owner: “What is the main outcome the product must achieve, and what value will that deliver?” Record one clear overarching Product Goal to guide Product Backlog planning. Do not list detailed backlog items.',
         'از مالک محصول بپرسید: «مهم‌ترین نتیجه‌ای که محصول باید به آن برسد چیست و چه ارزشی ایجاد می‌کند؟» یک هدف اصلی و روشن برای هدایت برنامه‌ریزی Product Backlog ثبت کنید؛ نه فهرست اقلام جزئی بک‌لاگ.',
         'اسأل مالك المنتج: «ما النتيجة الرئيسية التي يجب أن يحققها المنتج، وما القيمة التي ستنتج عنها؟» سجّل هدفًا عامًا واحدًا وواضحًا لتوجيه تخطيط Product Backlog، ولا تسرد عناصر تفصيلية منه.',
         'Fragen Sie den Product Owner: „Welches wichtigste Ergebnis soll das Produkt erreichen und welchen Nutzen bringt es?“ Erfassen Sie ein klares übergeordnetes Product Goal zur Steuerung der Product-Backlog-Planung, keine detaillierten Backlog-Einträge.'),
        ('c_project_team_name',
         'Enter the name of the development team responsible for the product. If the team has no established name, choose a short, meaningful one.',
         'نام تیم مسئول توسعه محصول را ثبت کنید. اگر تیم نام مشخصی ندارد، نامی کوتاه و معنادار برای آن انتخاب کنید.',
         'أدخل اسم فريق التطوير المسؤول عن المنتج. إذا لم يكن للفريق اسم معتمد، فاختر اسمًا قصيرًا وذا معنى.',
         'Tragen Sie den Namen des für das Produkt verantwortlichen Entwicklungsteams ein. Falls das Team noch keinen Namen hat, wählen Sie einen kurzen, aussagekräftigen Namen.'),
        ('c_project_product_owner_id',
         'Ask the project stakeholder: “Who will be accountable for maximizing product value and managing the Product Backlog?” Select that person from the system user list. Leave blank if not yet assigned.',
         'از مسئول پروژه بپرسید: «چه کسی مسئول بیشینه‌سازی ارزش محصول و مدیریت Product Backlog است؟» آن شخص را از فهرست کاربران سیستم انتخاب کنید. اگر هنوز تعیین نشده است، خالی بگذارید.',
         'اسأل الجهة المسؤولة عن المشروع: «من المسؤول عن تعظيم قيمة المنتج وإدارة Product Backlog؟» اختر هذا الشخص من قائمة مستخدمي النظام. اترك الحقل فارغًا إذا لم يُعيّن بعد.',
         'Fragen Sie die Projektverantwortlichen: „Wer ist für die Maximierung des Produktwerts und die Verwaltung des Product Backlogs verantwortlich?“ Wählen Sie diese Person aus der Benutzerliste. Lassen Sie das Feld leer, wenn noch niemand zugewiesen wurde.'),
        ('c_project_scrum_master_id',
         'Ask the project stakeholder: “Who will facilitate Scrum and help the team remove impediments?” Select that person from the system user list. Leave blank if not yet assigned.',
         'از مسئول پروژه بپرسید: «چه کسی اجرای Scrum را تسهیل می‌کند و به تیم در رفع موانع کمک می‌کند؟» آن شخص را از فهرست کاربران سیستم انتخاب کنید. اگر هنوز تعیین نشده است، خالی بگذارید.',
         'اسأل الجهة المسؤولة عن المشروع: «من سيسهّل تطبيق Scrum ويساعد الفريق على إزالة العوائق؟» اختر هذا الشخص من قائمة مستخدمي النظام. اترك الحقل فارغًا إذا لم يُعيّن بعد.',
         'Fragen Sie die Projektverantwortlichen: „Wer moderiert Scrum und unterstützt das Team beim Beseitigen von Hindernissen?“ Wählen Sie diese Person aus der Benutzerliste. Lassen Sie das Feld leer, wenn noch niemand zugewiesen wurde.'),
        ('c_project_status',
         'Select the project’s overall business status: DRAFT (not formally started), ACTIVE (in progress), ON_HOLD (temporarily paused), COMPLETED (finished), CANCELLED (stopped permanently), or ARCHIVED (kept for reference). This is not the Colony lifecycle phase.',
         'وضعیت کلی کسب‌وکار پروژه را انتخاب کنید: DRAFT (پیش‌نویس)، ACTIVE (در حال انجام)، ON_HOLD (متوقف موقت)، COMPLETED (تکمیل‌شده)، CANCELLED (لغوشده) یا ARCHIVED (بایگانی‌شده). این مقدار مرحله چرخه عمر Colony نیست.',
         'اختر الحالة العامة للمشروع: DRAFT (مسودة)، ACTIVE (قيد التنفيذ)، ON_HOLD (متوقف مؤقتًا)، COMPLETED (مكتمل)، CANCELLED (ملغى)، أو ARCHIVED (مؤرشف). هذه ليست مرحلة دورة حياة Colony.',
         'Wählen Sie den übergeordneten Projektstatus: DRAFT (Entwurf), ACTIVE (in Bearbeitung), ON_HOLD (vorübergehend pausiert), COMPLETED (abgeschlossen), CANCELLED (abgebrochen) oder ARCHIVED (archiviert). Dies ist keine Phase des Colony-Lebenszyklus.'),
        ('c_project_start_date',
         'Ask the Product Owner: “What is the planned official start date of the project?” Enter the project start date, not the record-creation date or a Sprint start date. Leave blank if undecided.',
         'از مالک محصول بپرسید: «تاریخ برنامه‌ریزی‌شده شروع رسمی پروژه چه روزی است؟» تاریخ شروع پروژه را ثبت کنید، نه تاریخ ایجاد رکورد یا شروع Sprint. اگر مشخص نیست، خالی بگذارید.',
         'اسأل مالك المنتج: «ما تاريخ البدء الرسمي المخطط للمشروع؟» أدخل تاريخ بدء المشروع، وليس تاريخ إنشاء السجل أو بدء Sprint. اتركه فارغًا إذا لم يُحدد بعد.',
         'Fragen Sie den Product Owner: „Wann soll das Projekt offiziell beginnen?“ Tragen Sie das Projektstartdatum ein, nicht das Erstellungsdatum des Datensatzes oder den Beginn eines Sprints. Bei noch offenem Termin leer lassen.'),
        ('c_project_target_date',
         'Ask the Product Owner: “By what date do you currently expect the project to be completed?” Enter the planned target date. It is an estimate, not a guaranteed delivery commitment. Leave blank if it cannot yet be estimated.',
         'از مالک محصول بپرسید: «در حال حاضر انتظار دارید پروژه تا چه تاریخی تکمیل شود؟» تاریخ هدف برنامه‌ریزی‌شده را ثبت کنید. این تاریخ برآورد است، نه تعهد قطعی تحویل. اگر قابل تخمین نیست، خالی بگذارید.',
         'اسأل مالك المنتج: «ما التاريخ المتوقع حاليًا لإكمال المشروع؟» أدخل التاريخ المستهدف المخطط. إنه تقدير وليس التزامًا مؤكدًا بالتسليم. اتركه فارغًا إذا تعذر تقديره حاليًا.',
         'Fragen Sie den Product Owner: „Bis zu welchem Datum soll das Projekt voraussichtlich abgeschlossen sein?“ Tragen Sie den geplanten Zieltermin ein. Er ist eine Schätzung, keine verbindliche Lieferzusage. Falls noch nicht abschätzbar, leer lassen.'),
        ('c_project_completed_date',
         'Enter the actual project completion date only after the project has been completed. Keep this field empty until then; do not enter the target date here.',
         'فقط پس از تکمیل پروژه، تاریخ واقعی پایان آن را ثبت کنید. تا آن زمان فیلد را خالی بگذارید؛ تاریخ هدف را در این فیلد وارد نکنید.',
         'أدخل تاريخ الإكمال الفعلي للمشروع بعد اكتماله فقط. اترك الحقل فارغًا حتى ذلك الحين، ولا تُدخل التاريخ المستهدف هنا.',
         'Tragen Sie das tatsächliche Abschlussdatum erst nach Projektabschluss ein. Lassen Sie das Feld bis dahin leer und verwenden Sie hier nicht den geplanten Zieltermin.'),
        ('c_project_target_version',
         'Agree on the target product release version with the Product Owner and development team, considering the release plan and delivery feasibility. Example: 1.0.0. Leave blank until agreed.',
         'نسخه هدف انتشار محصول را با هماهنگی مالک محصول و تیم توسعه و با توجه به برنامه انتشار و امکان‌پذیری تحویل تعیین کنید. مثال: 1.0.0. تا زمان توافق، خالی بگذارید.',
         'حدّد إصدار المنتج المستهدف بالتنسيق مع مالك المنتج وفريق التطوير، مع مراعاة خطة الإصدار وإمكانية التسليم. مثال: 1.0.0. اتركه فارغًا حتى الاتفاق عليه.',
         'Stimmen Sie die Zielversion mit Product Owner und Entwicklungsteam unter Berücksichtigung des Release-Plans und der Lieferbarkeit ab. Beispiel: 1.0.0. Bis zur Abstimmung leer lassen.'),
        ('c_project_is_active',
         'This is a technical record-activation flag, not the project business status. Keep the default value TRUE unless an authorized administrator has a specific reason to deactivate the record.',
         'این پرچم فنیِ فعال بودن رکورد است، نه وضعیت کسب‌وکار پروژه. مقدار پیش‌فرض TRUE را حفظ کنید، مگر اینکه مدیر مجاز دلیل مشخصی برای غیرفعال‌سازی رکورد داشته باشد.',
         'هذا مؤشر تقني لتفعيل السجل، وليس الحالة التجارية للمشروع. اترك القيمة الافتراضية TRUE ما لم يكن لدى مسؤول مخوّل سبب محدد لتعطيل السجل.',
         'Dies ist ein technisches Aktivierungskennzeichen des Datensatzes, nicht der geschäftliche Projektstatus. Belassen Sie den Standardwert TRUE, sofern kein autorisierter Administrator einen konkreten Grund zur Deaktivierung hat.'),
        ('c_project_created_at',
         'The system records the date and time when the project record is created. Do not enter or change this value manually.',
         'تاریخ و زمان ایجاد رکورد پروژه به‌صورت خودکار توسط سیستم ثبت می‌شود. آن را دستی وارد یا تغییر ندهید.',
         'يسجّل النظام تلقائيًا تاريخ ووقت إنشاء سجل المشروع. لا تُدخل هذه القيمة أو تغيّرها يدويًا.',
         'Datum und Uhrzeit der Erstellung des Projektdatensatzes werden automatisch vom System erfasst. Geben oder ändern Sie diesen Wert nicht manuell.'),
        ('c_project_updated_at',
         'The system updates this value automatically whenever the project record is updated. Do not enter or change it manually.',
         'این مقدار هر بار که رکورد پروژه به‌روزرسانی شود، به‌صورت خودکار توسط سیستم تغییر می‌کند. آن را دستی وارد یا تغییر ندهید.',
         'يحدّث النظام هذه القيمة تلقائيًا عند تحديث سجل المشروع. لا تُدخلها أو تغيّرها يدويًا.',
         'Dieser Wert wird bei jeder Aktualisierung des Projektdatensatzes automatisch vom System geändert. Geben oder ändern Sie ihn nicht manuell.'),
        ('log_user',
         'The logging mechanism records the user associated with the database operation automatically. Do not enter this value manually.',
         'سازوکار ثبت لاگ، شناسه کاربر مرتبط با عملیات پایگاه داده را به‌صورت خودکار ثبت می‌کند. این مقدار را دستی وارد نکنید.',
         'تسجّل آلية السجل تلقائيًا المستخدم المرتبط بعملية قاعدة البيانات. لا تُدخل هذه القيمة يدويًا.',
         'Der Protokollierungsmechanismus erfasst den Benutzer der Datenbankoperation automatisch. Geben Sie diesen Wert nicht manuell ein.'),
        ('log_time',
         'The logging mechanism records the date and time of the operation automatically. Do not enter this value manually.',
         'سازوکار ثبت لاگ، تاریخ و زمان عملیات را به‌صورت خودکار ثبت می‌کند. این مقدار را دستی وارد نکنید.',
         'تسجّل آلية السجل تاريخ العملية ووقتها تلقائيًا. لا تُدخل هذه القيمة يدويًا.',
         'Der Protokollierungsmechanismus erfasst Datum und Uhrzeit des Vorgangs automatisch. Geben Sie diesen Wert nicht manuell ein.'),
        ('log_ip',
         'The system records the source IP address of the request automatically. Do not enter this value manually.',
         'آدرس IP مبدأ درخواست به‌صورت خودکار توسط سیستم ثبت می‌شود. این مقدار را دستی وارد نکنید.',
         'يسجّل النظام عنوان IP لمصدر الطلب تلقائيًا. لا تُدخل هذه القيمة يدويًا.',
         'Die Quell-IP-Adresse der Anfrage wird automatisch vom System protokolliert. Geben Sie diesen Wert nicht manuell ein.'),
        ('log_state',
         'The logging mechanism records the operation type automatically, such as INSERT, UPDATE, or DELETE. Do not enter this value manually.',
         'سازوکار ثبت لاگ نوع عملیات مانند INSERT (ایجاد)، UPDATE (ویرایش) یا DELETE (حذف) را به‌صورت خودکار ثبت می‌کند. این مقدار را دستی وارد نکنید.',
         'تسجّل آلية السجل نوع العملية تلقائيًا، مثل INSERT (إضافة) أو UPDATE (تعديل) أو DELETE (حذف). لا تُدخل هذه القيمة يدويًا.',
         'Der Protokollierungsmechanismus erfasst den Vorgangstyp automatisch, z. B. INSERT (Anlegen), UPDATE (Ändern) oder DELETE (Löschen). Geben Sie diesen Wert nicht manuell ein.'),
        ('c_project_is_protected',
         'Enable this option only when the project record must be protected under an established system policy. Otherwise, leave it disabled. Its exact effect is governed by system security rules.',
         'این گزینه را فقط زمانی فعال کنید که طبق سیاست مشخص سیستم، رکورد پروژه باید محافظت شود؛ در غیر این صورت غیرفعال بماند. اثر دقیق آن تابع قواعد امنیتی سیستم است.',
         'فعّل هذا الخيار فقط عندما تتطلب سياسة النظام المعتمدة حماية سجل المشروع؛ وإلا فاتركه معطّلًا. ويُحدَّد تأثيره الدقيق وفق قواعد أمان النظام.',
         'Aktivieren Sie diese Option nur, wenn der Projektdatensatz gemäß einer festgelegten Systemrichtlinie geschützt werden muss. Andernfalls deaktiviert lassen. Die genaue Wirkung richtet sich nach den Sicherheitsregeln des Systems.'),
        ('c_state',
         'This record state is assigned or maintained by PULSAR according to its record-state rules. Do not ask the Product Owner for it or enter it manually.',
         'وضعیت این رکورد مطابق قواعد مدیریت وضعیت رکورد در PULSAR تعیین یا نگهداری می‌شود. آن را از مالک محصول نپرسید و دستی وارد نکنید.',
         'تُحدَّد حالة هذا السجل أو تُدار بواسطة PULSAR وفق قواعد حالات السجلات. لا تسأل مالك المنتج عنها ولا تُدخلها يدويًا.',
         'Dieser Datensatzstatus wird von PULSAR gemäß den Regeln für Datensatzstatus gesetzt oder verwaltet. Fragen Sie den Product Owner nicht danach und tragen Sie ihn nicht manuell ein.')
    ) AS v(field_name, en, fa, ar, de)
),
localized AS (
    SELECT
        'dw_t_cln_project_form.' || field_name || '.insert' AS item_code,
        language_code,
        translated_text
    FROM guidance
    CROSS JOIN LATERAL (
        VALUES ('en', en), ('fa', fa), ('ar', ar), ('de', de)
    ) AS lang(language_code, translated_text)
)
INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
SELECT item_code, language_code, translated_text
FROM localized
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
