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

 
-- Independent guidance for update, view, and delete forms.
-- Each localized message is composed from a field-specific meaning and a mode-specific instruction.
BEGIN;

WITH field_meaning(field_name, en, fa, ar, de) AS (
    VALUES
        ('c_project_id', 'the database-generated identifier of this project', 'شناسه یکتای پروژه است که پایگاه داده تولید می‌کند', 'المعرّف الفريد للمشروع الذي تنشئه قاعدة البيانات', 'die von der Datenbank erzeugte eindeutige Projektkennung'),
        ('c_project_code', 'the short code that uniquely distinguishes this project across the system', 'کد کوتاهی است که این پروژه را در کل سیستم به‌صورت یکتا مشخص می‌کند', 'الرمز المختصر الذي يميّز هذا المشروع بشكل فريد في النظام', 'der Kurzcode, der dieses Projekt systemweit eindeutig kennzeichnet'),
        ('c_project_name', 'the name of the development project, not the name of the resulting product', 'نام پروژه توسعه است، نه نام محصول نهایی', 'اسم مشروع التطوير، وليس اسم المنتج الناتج', 'der Name des Entwicklungsprojekts, nicht des daraus entstehenden Produkts'),
        ('c_project_product_name', 'the official or commercial name of the product being developed', 'نام رسمی یا تجاری محصولی است که توسعه داده می‌شود', 'الاسم الرسمي أو التجاري للمنتج الجاري تطويره', 'der offizielle oder kommerzielle Name des zu entwickelnden Produkts'),
        ('c_project_description', 'the business context, underlying need, current situation, and overall project scope', 'زمینه کسب‌وکار، نیاز اصلی، وضعیت فعلی و محدوده کلی پروژه را بیان می‌کند', 'يوضح سياق العمل والحاجة الأساسية والوضع الحالي والنطاق العام للمشروع', 'beschreibt Geschäftskontext, Bedarf, aktuelle Situation und den allgemeinen Projektumfang'),
        ('c_project_product_vision', 'the desired long-term future position of the product and the lasting value it should create', 'جایگاه مطلوب بلندمدت محصول و ارزش پایداری را بیان می‌کند که باید ایجاد کند', 'توضح المكانة المستقبلية المنشودة للمنتج والقيمة المستدامة التي ينبغي أن يحققها', 'beschreibt die angestrebte langfristige Position des Produkts und seinen nachhaltigen Nutzen'),
        ('c_project_product_goal', 'the single overarching outcome that guides Product Backlog planning', 'نتیجه اصلی و فراگیری است که برنامه‌ریزی Product Backlog را هدایت می‌کند', 'النتيجة العامة الرئيسية التي توجه تخطيط Product Backlog', 'das übergeordnete Ergebnis, das die Planung des Product Backlogs steuert'),
        ('c_project_team_name', 'the name of the development team responsible for delivering the product', 'نام تیم توسعه مسئول ارائه محصول است', 'اسم فريق التطوير المسؤول عن إنجاز المنتج', 'der Name des Entwicklungsteams, das für die Umsetzung des Produkts verantwortlich ist'),
        ('c_project_product_owner_id', 'the system user assigned as Product Owner and accountable for product value and the Product Backlog', 'شناسه کاربری فردی است که به‌عنوان Product Owner مسئول ارزش محصول و Product Backlog است', 'معرّف المستخدم المعيّن بصفته Product Owner والمسؤول عن قيمة المنتج وProduct Backlog', 'die Benutzerkennung der Person, die als Product Owner für Produktwert und Product Backlog verantwortlich ist'),
        ('c_project_scrum_master_id', 'the system user assigned to facilitate Scrum and help the team remove impediments', 'شناسه کاربری فردی است که تسهیل‌گری Scrum و کمک به رفع موانع تیم را بر عهده دارد', 'معرّف المستخدم المكلّف بتيسير Scrum ومساعدة الفريق على إزالة العوائق', 'die Benutzerkennung der Person, die Scrum moderiert und das Team beim Beseitigen von Hindernissen unterstützt'),
        ('c_project_status', 'the overall business status of the project, independent of its Colony lifecycle phase', 'وضعیت کلی کسب‌وکار پروژه است و مستقل از مرحله چرخه عمر Colony است', 'الحالة التجارية العامة للمشروع، وهي مستقلة عن مرحلة دورة حياة Colony', 'der übergeordnete Geschäftsstatus des Projekts, unabhängig von seiner Colony-Lebenszyklusphase'),
        ('c_project_start_date', 'the planned official start date of the project, not the record creation or Sprint start date', 'تاریخ برنامه‌ریزی‌شده شروع رسمی پروژه است، نه تاریخ ایجاد رکورد یا شروع Sprint', 'تاريخ البدء الرسمي المخطط للمشروع، وليس تاريخ إنشاء السجل أو بدء Sprint', 'das geplante offizielle Projektstartdatum, nicht das Erstellungs- oder Sprint-Startdatum'),
        ('c_project_target_date', 'the currently estimated target date for project completion', 'تاریخ برآوردشده فعلی برای تکمیل پروژه است', 'التاريخ المستهدف المقدّر حاليًا لإكمال المشروع', 'der derzeit geschätzte Zieltermin für den Projektabschluss'),
        ('c_project_completed_date', 'the actual date on which the project was completed; it remains empty until completion', 'تاریخ واقعی تکمیل پروژه است و تا زمان تکمیل باید خالی بماند', 'تاريخ إكمال المشروع الفعلي، ويظل فارغًا حتى اكتمال المشروع', 'das tatsächliche Abschlussdatum des Projekts; bis zum Abschluss bleibt es leer'),
        ('c_project_target_version', 'the agreed target release version of the product', 'نسخه هدف انتشار محصول است که درباره آن توافق شده است', 'إصدار المنتج المستهدف المتفق عليه', 'die vereinbarte Zielversion für die Produktveröffentlichung'),
        ('c_project_is_active', 'the technical activation flag of the record, not the project''s business status', 'پرچم فنی فعال بودن رکورد است، نه وضعیت کسب‌وکار پروژه', 'مؤشر التفعيل التقني للسجل، وليس الحالة التجارية للمشروع', 'das technische Aktivierungskennzeichen des Datensatzes, nicht der Geschäftsstatus des Projekts'),
        ('c_project_created_at', 'the system-maintained timestamp when the project record was created', 'زمان ایجاد رکورد پروژه است که سیستم آن را نگهداری می‌کند', 'وقت إنشاء سجل المشروع الذي يحتفظ به النظام', 'der vom System gepflegte Zeitstempel der Erstellung des Projektdatensatzes'),
        ('c_project_updated_at', 'the system-maintained timestamp of the most recent project-record update', 'زمان آخرین به‌روزرسانی رکورد پروژه است که سیستم آن را نگهداری می‌کند', 'وقت آخر تحديث لسجل المشروع الذي يحتفظ به النظام', 'der vom System gepflegte Zeitstempel der letzten Aktualisierung des Projektdatensatzes'),
        ('log_user', 'the user recorded by the audit mechanism for the database operation', 'کاربری است که سازوکار ثبت رویداد برای عملیات پایگاه داده ثبت می‌کند', 'المستخدم الذي تسجله آلية التدقيق لعملية قاعدة البيانات', 'der Benutzer, den der Audit-Mechanismus für die Datenbankoperation protokolliert'),
        ('log_time', 'the date and time recorded by the audit mechanism for the operation', 'تاریخ و زمان عملیات است که سازوکار ثبت رویداد ثبت می‌کند', 'تاريخ ووقت العملية اللذان تسجلهما آلية التدقيق', 'Datum und Uhrzeit des Vorgangs, die der Audit-Mechanismus protokolliert'),
        ('log_ip', 'the source IP address recorded automatically for the request', 'آدرس IP مبدأ درخواست است که به‌صورت خودکار ثبت می‌شود', 'عنوان IP لمصدر الطلب الذي يُسجّل تلقائيًا', 'die Quell-IP-Adresse der Anfrage, die automatisch protokolliert wird'),
        ('log_state', 'the operation type recorded by the audit mechanism, such as INSERT, UPDATE, or DELETE', 'نوع عملیات ثبت‌شده توسط سازوکار لاگ مانند INSERT، UPDATE یا DELETE است', 'نوع العملية التي تسجلها آلية التدقيق، مثل INSERT أو UPDATE أو DELETE', 'der vom Audit-Mechanismus protokollierte Vorgangstyp, z. B. INSERT, UPDATE oder DELETE'),
        ('c_project_is_protected', 'the record-protection flag whose effect is governed by PULSAR security rules', 'پرچم محافظت از رکورد است که اثر آن را قواعد امنیتی PULSAR تعیین می‌کنند', 'مؤشر حماية السجل الذي تحدد قواعد أمان PULSAR تأثيره', 'das Kennzeichen zum Schutz des Datensatzes, dessen Wirkung durch die PULSAR-Sicherheitsregeln bestimmt wird'),
        ('c_state', 'the PULSAR-managed record state, distinct from the project''s business status', 'وضعیت رکورد تحت مدیریت PULSAR است و با وضعیت کسب‌وکار پروژه تفاوت دارد', 'حالة السجل التي يديرها PULSAR، وهي مختلفة عن الحالة التجارية للمشروع', 'der von PULSAR verwaltete Datensatzstatus, der sich vom Geschäftsstatus des Projekts unterscheidet')
),
localized AS (
    SELECT
        'dw_t_cln_project_form.' || field_name || '.' || mode_name AS item_code,
        lang.language_code,
        CASE mode_name
            WHEN 'update' THEN
                CASE lang.language_code
                    WHEN 'en' THEN CASE WHEN field_name IN ('c_project_id','c_project_created_at','c_project_updated_at','log_user','log_time','log_ip','log_state','c_state') THEN 'This is a system-managed value representing ' || meaning || '. Review it if needed, but do not enter or change it manually.' WHEN field_name = 'c_project_is_active' THEN 'This is a technical activation flag representing ' || meaning || '. Change it only when an authorized administrator has a specific operational reason; do not use it as a substitute for the project business status.' WHEN field_name = 'c_project_is_protected' THEN 'This is a protection control representing ' || meaning || '. Change it only under the established PULSAR security policy.' ELSE 'Before changing this value, verify that it still accurately represents ' || meaning || '. Update it only when the underlying project information has changed; preserve consistency with related project fields.' END
                    WHEN 'fa' THEN CASE WHEN field_name IN ('c_project_id','c_project_created_at','c_project_updated_at','log_user','log_time','log_ip','log_state','c_state') THEN 'این مقدار سیستمی است و ' || meaning || ' را نشان می‌دهد. در صورت نیاز آن را بررسی کنید، اما دستی وارد یا تغییر ندهید.' WHEN field_name = 'c_project_is_active' THEN 'این پرچم فنی ' || meaning || ' را نشان می‌دهد. فقط مدیر مجاز و در صورت وجود دلیل عملیاتی مشخص می‌تواند آن را تغییر دهد؛ آن را جایگزین وضعیت کسب‌وکار پروژه نکنید.' WHEN field_name = 'c_project_is_protected' THEN 'این کنترل محافظت، ' || meaning || ' را نشان می‌دهد. آن را فقط مطابق سیاست امنیتی تعیین‌شده PULSAR تغییر دهید.' ELSE 'پیش از تغییر این مقدار، بررسی کنید که همچنان ' || meaning || ' را به‌درستی نشان می‌دهد. فقط در صورت تغییر اطلاعات واقعی پروژه آن را اصلاح کنید و سازگاری آن را با فیلدهای مرتبط حفظ کنید.' END
                    WHEN 'ar' THEN CASE WHEN field_name IN ('c_project_id','c_project_created_at','c_project_updated_at','log_user','log_time','log_ip','log_state','c_state') THEN 'هذه قيمة يديرها النظام وتمثّل ' || meaning || '. يمكنك مراجعتها عند الحاجة، لكن لا تُدخلها أو تغيّرها يدويًا.' WHEN field_name = 'c_project_is_active' THEN 'هذا مؤشر تفعيل تقني يمثّل ' || meaning || '. لا يغيّره إلا مسؤول مخوّل ولسبب تشغيلي محدد؛ ولا تستخدمه بدلًا من الحالة التجارية للمشروع.' WHEN field_name = 'c_project_is_protected' THEN 'هذا إعداد للحماية يمثّل ' || meaning || '. لا تغيّره إلا وفق سياسة أمان PULSAR المعتمدة.' ELSE 'قبل تغيير هذه القيمة، تحقّق من أنها ما زالت تمثّل بدقة ' || meaning || '. لا تحدّثها إلا إذا تغيّرت معلومات المشروع الفعلية، وحافظ على اتساقها مع الحقول المرتبطة.' END
                    WHEN 'de' THEN CASE WHEN field_name IN ('c_project_id','c_project_created_at','c_project_updated_at','log_user','log_time','log_ip','log_state','c_state') THEN 'Dieser systemverwaltete Wert steht für ' || meaning || '. Prüfen Sie ihn bei Bedarf, tragen oder ändern Sie ihn jedoch nicht manuell.' WHEN field_name = 'c_project_is_active' THEN 'Dieses technische Aktivierungskennzeichen steht für ' || meaning || '. Es darf nur von einem autorisierten Administrator aus einem konkreten betrieblichen Grund geändert werden; verwechseln Sie es nicht mit dem geschäftlichen Projektstatus.' WHEN field_name = 'c_project_is_protected' THEN 'Diese Schutzsteuerung steht für ' || meaning || '. Ändern Sie sie nur gemäß der festgelegten PULSAR-Sicherheitsrichtlinie.' ELSE 'Prüfen Sie vor einer Änderung, ob dieser Wert weiterhin ' || meaning || ' korrekt wiedergibt. Ändern Sie ihn nur, wenn sich die tatsächlichen Projektinformationen geändert haben, und achten Sie auf die Konsistenz mit verwandten Feldern.' END
                END
            WHEN 'view' THEN
                CASE lang.language_code
                    WHEN 'en' THEN 'This field represents ' || meaning || '. Read the displayed value in this context; do not interpret it as a different project attribute.'
                    WHEN 'fa' THEN 'این فیلد بیانگر ' || meaning || ' است. مقدار نمایش‌داده‌شده را در همین چارچوب تفسیر کنید و آن را با ویژگی دیگری از پروژه اشتباه نگیرید.'
                    WHEN 'ar' THEN 'يمثّل هذا الحقل ' || meaning || '. اقرأ القيمة المعروضة ضمن هذا السياق، ولا تفسّرها على أنها خاصية أخرى للمشروع.'
                    WHEN 'de' THEN 'Dieses Feld steht für ' || meaning || '. Interpretieren Sie den angezeigten Wert in diesem Zusammenhang und verwechseln Sie ihn nicht mit einem anderen Projektmerkmal.'
                END
            WHEN 'delete' THEN
                CASE lang.language_code
                    WHEN 'en' THEN 'This value helps identify or understand the project record because it represents ' || meaning || '. Deleting the project removes the entire project record and its associated data according to system rules; it does not delete only this field. Verify that the correct project is selected and that deletion is authorized.'
                    WHEN 'fa' THEN 'این مقدار به شناسایی یا درک رکورد پروژه کمک می‌کند، زیرا بیانگر ' || meaning || ' است. حذف پروژه، کل رکورد پروژه و داده‌های وابسته به آن را طبق قواعد سیستم حذف می‌کند؛ نه فقط این فیلد را. پیش از ادامه، از انتخاب پروژه درست و مجاز بودن حذف اطمینان حاصل کنید.'
                    WHEN 'ar' THEN 'تساعد هذه القيمة في تحديد سجل المشروع أو فهمه لأنها تمثّل ' || meaning || '. يؤدي حذف المشروع إلى حذف سجل المشروع بالكامل والبيانات المرتبطة به وفق قواعد النظام، وليس هذا الحقل وحده. تحقّق من تحديد المشروع الصحيح ومن وجود صلاحية الحذف.'
                    WHEN 'de' THEN 'Dieser Wert hilft, den Projektdatensatz zu identifizieren oder einzuordnen, da er ' || meaning || ' darstellt. Beim Löschen des Projekts wird gemäß den Systemregeln der gesamte Projektdatensatz einschließlich zugehöriger Daten gelöscht, nicht nur dieses Feld. Prüfen Sie, ob das richtige Projekt ausgewählt ist und die Löschung zulässig ist.'
                END
        END AS translated_text
    FROM field_meaning f
    CROSS JOIN (VALUES ('update'), ('view'), ('delete')) AS modes(mode_name)
    CROSS JOIN LATERAL (
        VALUES ('en', f.en), ('fa', f.fa), ('ar', f.ar), ('de', f.de)
    ) AS lang(language_code, meaning)
)
INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
SELECT item_code, language_code, translated_text
FROM localized
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMIT;
