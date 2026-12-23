/*
File: SQL/colony_table1_story_metadata.sql
Description: Persist the visual story boundaries and bilingual summaries from Colony Table 1.
Author: MHKolahi@gmail.com
In collaboration with GPT4 Chat Assistant: Bahram
Modified: 2026-12-23
*/

BEGIN;

CREATE TABLE IF NOT EXISTS pulsar.t_colony_table1_story (
    story_code text PRIMARY KEY,
    story_order integer NOT NULL UNIQUE CHECK (story_order > 0),
    title_en text NOT NULL,
    title_fa text NOT NULL,
    summary_en text NOT NULL,
    summary_fa text NOT NULL,
    source_page integer NOT NULL,
    is_active boolean NOT NULL DEFAULT true
);

ALTER TABLE pulsar.t_colony_table1_story
    ADD COLUMN IF NOT EXISTS details_en text;

ALTER TABLE pulsar.t_colony_table1_story
    ADD COLUMN IF NOT EXISTS details_fa text;

CREATE TABLE IF NOT EXISTS pulsar.t_colony_table1_story_rule (
    story_code text NOT NULL
        REFERENCES pulsar.t_colony_table1_story(story_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
    row_no integer NOT NULL
        REFERENCES pulsar.table_1(row_no)
        ON UPDATE CASCADE ON DELETE CASCADE,
    rule_order integer NOT NULL CHECK (rule_order > 0),
    PRIMARY KEY (story_code, row_no),
    UNIQUE (row_no),
    UNIQUE (story_code, rule_order)
);

COMMENT ON TABLE pulsar.t_colony_table1_story
IS 'Presentation and narrative metadata for visual story groups separated by blank/gray rows in the canonical Colony Table 1 source.';
COMMENT ON TABLE pulsar.t_colony_table1_story_rule
IS 'Maps each Colony Table 1 rule row to exactly one visual story group; preserves source ordering.';
COMMENT ON COLUMN pulsar.t_colony_table1_story_rule.row_no
IS 'Original pulsar.table_1 row number; the mapping does not alter rule semantics.';
COMMENT ON COLUMN pulsar.t_colony_table1_story.source_page
IS 'Printed source page containing the visual Table 1 story group.';

INSERT INTO pulsar.t_colony_table1_story
(story_code, story_order, title_en, title_fa, summary_en, summary_fa, source_page)
VALUES
('INCEPTION', 1,
 'Inception — Establish the Product Backlog and Primary Use Cases',
 'آغاز پروژه — شکل‌گیری Product Backlog و Primary Use Caseها',
 'The team and Product Owner establish the project backlog, identify the primary use cases, and prepare the selected use case for elaboration. The sequence moves from project-level inception to a defined, ready use case.',
 'تیم توسعه همراه Product Owner، بک‌لاگ اولیه پروژه را شکل می‌دهد، Primary Use Caseها را شناسایی می‌کند و Use Case منتخب را برای ورود به مرحله Elaboration آماده می‌سازد. این داستان از آغاز پروژه در سطح Product Backlog شروع می‌شود و با تعریف و آماده‌شدن Use Case ادامه می‌یابد.',
 13),
('ELABORATION_SETUP', 2,
 'Elaboration Setup — Prepare the Sprint Backlog and Activity Diagram',
 'آماده‌سازی Elaboration — ایجاد Sprint Backlog و Activity Diagram',
 'A ready Use Case enters Elaboration. The team establishes its Sprint Backlog when needed and creates the Activity Diagram that will expose the inquiries, objects, actors, and outputs required to elaborate the Use Case.',
 'Use Case آماده وارد مرحله Elaboration می‌شود. در صورت نبود Sprint Backlog، آن را ایجاد می‌کنیم و سپس Activity Diagram را می‌سازیم؛ نموداری که Inquiryها، Objectها، Actorها و خروجی‌های لازم برای تکمیل Use Case را آشکار خواهد کرد.',
 13),
('OBJECT_ACTION', 3,
 'Object Action — Start the Requirements and Products Analysis',
 'Object Action — آغاز تحلیل نیازمندی‌ها و محصولات',
 'The Activity Diagram produces the first Object Action inquiry. This is the branching point from which the analyst identifies the information and objects required by the Use Case and the products it must produce.',
 'Activity Diagram نخستین Inquiry از نوع Object Action را ایجاد می‌کند. این نقطه آغاز شاخه‌بندی تحلیل است؛ تحلیلگر از اینجا اطلاعات و Objectهای موردنیاز Use Case و نیز محصولاتی را که باید تولید شوند شناسایی می‌کند.',
 13),
('REQUIRED_INFORMATION_ACTOR', 4,
 'Required Information and Actor — Identify the Input and Its Source',
 'اطلاعات موردنیاز و Actor — شناسایی ورودی و تأمین‌کننده آن',
 'The analyst identifies the information that the Use Case must receive. That Required Information leads to an Actor inquiry in the Product Backlog. The Actor is then introduced or designed, while the Required Information is completed through its Input Report. The two Update rows complete existing work items; they do not create new records.',
 'تحلیلگر اطلاعاتی را که Use Case باید دریافت کند مشخص می‌کند. این Required Information به شناسایی Actor تأمین‌کننده آن منجر می‌شود. سپس Actor با Actor Introduction تکمیل و طراحی ورودی با Input Report نهایی می‌شود. دو سطر Update در این داستان، آیتم‌های موجود را تکمیل می‌کنند و به معنای ایجاد رکورد جدید نیستند.',
 13),
('REQUIRED_OBJECT_CLASS', 5,
 'Required Object and Class — Identify and Model Data the Use Case Consumes',
 'Required Object و Class — شناسایی و مدل‌سازی داده‌های مصرفی Use Case',
 'The analyst identifies a Required Object consumed by the Use Case. A Class is introduced to represent the required object; the related Use Case may be requested when the Class reveals a missing capability. The Class is designed and the Required Object is completed in its Class Diagram. The sequence distinguishes the new Class/Use Case inquiries from the later Update work.',
 'تحلیلگر Objectی را که Use Case برای انجام کار خود مصرف می‌کند به‌عنوان Required Object شناسایی می‌کند. برای نمایش ساختار آن، Class ایجاد می‌شود؛ اگر Class به قابلیت یا Use Case دیگری نیاز داشته باشد، Request مربوط شکل می‌گیرد. سپس Class طراحی و Required Object با Class Diagram تکمیل می‌شود. در این زنجیره باید Inquiryهای جدید Class و Use Case را از فعالیت‌های تکمیلی Update جدا نگه داشت.',
 13),
('PRODUCED_OBJECT_CLASS', 6,
 'Produced Object and Class — Model Data Produced for Other Elements',
 'Produced Object و Class — مدل‌سازی داده تولیدشده برای Elementهای دیگر',
 'The analyst identifies a Produced Object created by the Use Case and defines its Class. An Invitation can request another Use Case to consume or use the produced object. The Class Diagram and Object Action Diagram then complete the design of the produced object and its producing action.',
 'تحلیلگر Objectی را که Use Case تولید می‌کند به‌عنوان Produced Object مشخص و Class متناظر آن را تعریف می‌کند. با Reaction از نوع Invitation می‌توان Use Case دیگری را برای استفاده از این محصول فراخواند. در ادامه Class Diagram و Object Action Diagram طراحی Class، خود Object تولیدشده و عمل تولید آن را تکمیل می‌کنند.',
 13),
('OUTPUT_ACTOR', 7,
 'Output and Actor — Define the Consumer or Destination of Results',
 'Output و Actor — تعیین مقصد یا دریافت‌کننده نتایج',
 'The analyst identifies an Output produced by the Use Case and the Actor associated with that output. The Actor Introduction describes the output-side Actor, the Output Report completes the output definition, and the Object Action Diagram consolidates the producing action. These are Update/design steps for existing work items.',
 'تحلیلگر خروجی Use Case و Actor مرتبط با آن را شناسایی می‌کند. Actor Introduction، Actor سمت خروجی را معرفی می‌کند؛ Output Report تعریف خروجی را تکمیل می‌سازد و Object Action Diagram عمل تولیدکننده را یکپارچه می‌کند. این مراحل از نوع Update/Design هستند و رکوردهای جدیدی برای Output یا Actor ایجاد نمی‌کنند.',
 13),
('INCLUDE_EXTEND', 8,
 'Include and Extend — Model Mandatory and Optional Use Case Relationships',
 'Include و Extend — مدل‌سازی ارتباط‌های اجباری و اختیاری Use Case',
 'The Activity Diagram identifies reusable behavior. Include represents a mandatory referenced Use Case; Extend represents an optional behavior that may be selected in the relevant context. Each relationship can lead to a Request for another Use Case, creating a new PB inquiry when the referenced capability is not already defined.',
 'Activity Diagram رفتارهای قابل استفاده مجدد را مشخص می‌کند. Include به Use Case مرجعِ اجباری اشاره دارد؛ Extend رفتاری اختیاری را نمایش می‌دهد که در شرایط مربوط می‌تواند انتخاب شود. هر یک از این رابطه‌ها ممکن است به Request برای یک Use Case دیگر منجر شود و در صورت تعریف‌نشدن قابلیت مرجع، Inquiry جدیدی در PB ایجاد کند.',
 13),
('DECISION_POINT', 9,
 'Decision Point — Define Conditions and Their Decision Matrix',
 'Decision Point — تعریف شرط‌ها و ماتریس تصمیم',
 'The analyst inserts a Decision Point into the Activity Diagram and then designs its Decision Matrix. The matrix makes the alternatives and conditions explicit so the Use Case behavior can be evaluated consistently.',
 'تحلیلگر Decision Point را در Activity Diagram درج می‌کند و سپس Decision Matrix آن را طراحی می‌کند. ماتریس تصمیم، حالت‌های جایگزین و شرط‌های مربوط را روشن می‌سازد تا رفتار Use Case به‌صورت منسجم ارزیابی شود.',
 13),
('CONDITION_TABLE_COMPLETION', 10,
 'Condition Table and Elaboration Completion — Close the Activity Diagram',
 'Condition Table و پایان Elaboration — تکمیل Activity Diagram',
 'The team creates the Condition Table and completes its design through the Condition Table Report. When the Activity Diagram produces no further inquiry, the diagram is updated to Completed. This is the Elaboration completion condition; it does not mean that Construction or testing has already finished.',
 'تیم Condition Table را ایجاد و طراحی آن را با Condition Table Report تکمیل می‌کند. هنگامی که Activity Diagram دیگر Inquiry جدیدی تولید نکند، نمودار به Completed تغییر می‌کند. این شرط پایان Elaboration است و به معنای پایان Construction یا آزمون نرم‌افزار نیست.',
 13),
('CONSTRUCTION', 11,
 'Construction — Implement, Test, and Prepare the Use Case for Demonstration',
 'Construction — پیاده‌سازی، آزمون و آماده‌سازی Use Case برای Demo',
 'A Use Case that has completed Elaboration enters Construction. The team generates and reviews the implementation, performs interaction-object, integration, and acknowledgment tests, and prepares the User Guide. The sequence advances the existing Use Case through its declared lifecycle states; these rows are Update actions, not new PB/SB record proposals.',
 'Use Case پس از تکمیل Elaboration وارد Construction می‌شود. تیم کد را تولید و بازبینی می‌کند، آزمون‌های Interaction Objects، Integration و Acknowledgment را انجام می‌دهد و User Guide را آماده می‌سازد. این زنجیره وضعیت همان Use Case موجود را در چرخه عمر پیش می‌برد؛ تمام این سطرها Update هستند و نباید پیشنهاد ایجاد رکورد PB/SB تولید کنند.',
 14),
('TRANSITION', 12,
 'Transition — Demonstrate, Validate, Convert Data, and Train Users',
 'Transition — ارائه Demo، اعتبارسنجی، تبدیل داده و آموزش کاربران',
 'The completed implementation is presented in a Demo and passes through beta, interface, and parallel-operation testing. Data conversion and user training then prepare the solution for operational use. The Table 1 rows update the existing Use Case and record its transition evidence.',
 'پیاده‌سازی تکمیل‌شده در Demo ارائه می‌شود و مراحل Beta Testing، Interface Testing و Parallel Operation Test را می‌گذراند. سپس Data Conversion و آموزش کاربران، راهکار را برای بهره‌برداری آماده می‌کنند. سطرهای Table 1 در این بخش همان Use Case موجود را به‌روزرسانی کرده و شواهد انتقال آن را ثبت می‌کنند.',
 14),
('MAINTENANCE', 13,
 'Maintenance — Sustain, Review, and Evolve the Operational System',
 'Maintenance — نگهداری، بازبینی و تکامل سیستم عملیاتی',
 'After transition, the Use Case continues through periodic maintenance, sprint review, and emergency maintenance paths. The lifecycle remains active: operational feedback and incidents can lead to further improvement rather than treating delivery as the end of the product.',
 'پس از Transition، Use Case از مسیرهای Periodic Maintenance، Sprint Review و Emergency Maintenance عبور می‌کند. چرخه عمر در این نقطه پایان نمی‌یابد؛ بازخورد بهره‌برداری و رخدادهای اضطراری می‌توانند به بهبودهای بعدی منجر شوند و تحویل اولیه پایان عمر محصول تلقی نمی‌شود.',
 14)
ON CONFLICT (story_code) DO UPDATE SET
    story_order = EXCLUDED.story_order,
    title_en = EXCLUDED.title_en,
    title_fa = EXCLUDED.title_fa,
    summary_en = EXCLUDED.summary_en,
    summary_fa = EXCLUDED.summary_fa,
    source_page = EXCLUDED.source_page,
    is_active = true;

UPDATE pulsar.t_colony_table1_story AS story
SET
    details_en = detail.details_en,
    details_fa = detail.details_fa
FROM (
    VALUES
    ('INCEPTION',
$en$1. **Row 1 — Product Backlog (Create):** Establish the project-level backlog when it is absent. This is the dedicated Inception bootstrap, not a selectable Table 1 INSERT option.
2. **Row 2 — Primary Use Case (INSERT):** Record each approved high-value Primary Use Case in PB.
3. **Row 3 — Use Case Definition (UPDATE):** Complete the definition of the existing Use Case and bring it to Ready.$en$,
$fa$۱. **سطر ۱ — Product Backlog (Create):** در صورت نبودن، ساختار اولیه بک‌لاگ پروژه را از مسیر اختصاصی Inception ایجاد کن؛ این سطر گزینه INSERT در ماتریس تصمیم نیست.
۲. **سطر ۲ — Primary Use Case (INSERT):** هر Primary Use Case ارزشمند و تأییدشده را در PB ثبت کن.
۳. **سطر ۳ — Use Case Definition (UPDATE):** تعریف Use Case موجود را تکمیل و آن را به وضعیت Ready برسان.$fa$),
    ('ELABORATION_SETUP',
$en$1. **Row 4 — Use Case Elaboration (UPDATE):** Move the existing Use Case from Ready into Elaboration.
2. **Row 5 — Sprint Backlog (INSERT):** Create the Sprint Backlog only when it does not already exist.
3. **Row 6 — Activity Diagram (INSERT):** Create the Activity Diagram that will drive the next inquiry cycle.$en$,
$fa$۱. **سطر ۴ — Use Case Elaboration (UPDATE):** Use Case موجود را از Ready وارد مرحله Elaboration کن.
۲. **سطر ۵ — Sprint Backlog (INSERT):** فقط در صورت نبودن، Sprint Backlog را ایجاد کن.
۳. **سطر ۶ — Activity Diagram (INSERT):** Activity Diagram را ایجاد کن تا چرخه استخراج Inquiryهای بعدی را هدایت کند.$fa$),
    ('OBJECT_ACTION',
$en$1. **Row 7 — Object Action (INSERT):** Create the first Object Action inquiry in SB. It becomes the analytical parent from which the Use Case's required information, required objects, produced objects, and outputs are discovered.$en$,
$fa$۱. **سطر ۷ — Object Action (INSERT):** نخستین Inquiry از نوع Object Action را در SB ایجاد کن. این آیتم والد تحلیلی است که از طریق آن Required Information، Required Object، Produced Object و Output شناسایی می‌شوند.$fa$),
    ('REQUIRED_INFORMATION_ACTOR',
$en$1. **Row 8 — Required Information (INSERT):** Record the information the Use Case must receive.
2. **Row 9 — Actor (Requirements) (INSERT):** Identify the person, external system, or participating agent that supplies that information.
3. **Row 10 — Actor Introduction (UPDATE):** Introduce and design the existing Actor work item.
4. **Row 11 — Input Report (UPDATE):** Complete the existing Required Information item with its input design. The two Update steps do not create new records.$en$,
$fa$۱. **سطر ۸ — Required Information (INSERT):** اطلاعاتی را که Use Case باید دریافت کند ثبت کن.
۲. **سطر ۹ — Actor (Requirements) (INSERT):** شخص، سیستم خارجی یا عامل مشارکت‌کننده‌ای را که اطلاعات را تأمین می‌کند مشخص کن.
۳. **سطر ۱۰ — Actor Introduction (UPDATE):** آیتم کاری Actor موجود را معرفی و طراحی کن.
۴. **سطر ۱۱ — Input Report (UPDATE):** آیتم Required Information موجود را با طراحی ورودی تکمیل کن. دو مرحله Update رکورد جدید ایجاد نمی‌کنند.$fa$),
    ('REQUIRED_OBJECT_CLASS',
$en$1. **Row 12 — Required Object (INSERT):** Record the data object consumed by the Use Case.
2. **Row 13 — Class (Required Object) (INSERT):** Create the PB inquiry for the Class that represents the Required Object.
3. **Row 14 — Use Case Request (INSERT):** If the Class exposes a missing capability, request a separate Use Case in PB.
4. **Row 15 — Class Design (UPDATE):** Design the existing Class work item.
5. **Row 16 — Class Diagram (UPDATE):** Complete the existing Required Object with its Class Diagram.$en$,
$fa$۱. **سطر ۱۲ — Required Object (INSERT):** Object داده‌ای را که Use Case مصرف می‌کند ثبت کن.
۲. **سطر ۱۳ — Class (Required Object) (INSERT):** Inquiry مربوط به Class نماینده Required Object را در PB ایجاد کن.
۳. **سطر ۱۴ — Use Case Request (INSERT):** اگر Class قابلیت مفقودی را آشکار کرد، Use Case مستقلی را در PB درخواست کن.
۴. **سطر ۱۵ — Class Design (UPDATE):** Class موجود را طراحی کن.
۵. **سطر ۱۶ — Class Diagram (UPDATE):** Required Object موجود را با Class Diagram تکمیل کن.$fa$),
    ('PRODUCED_OBJECT_CLASS',
$en$1. **Row 17 — Produced Object (INSERT):** Record the data object produced by the Use Case.
2. **Row 18 — Class (Produced Object) (INSERT):** Create the PB inquiry for its representing Class.
3. **Row 19 — Use Case Invitation (INSERT):** Invite a related Use Case to consume or use the produced object.
4. **Row 20 — Class Diagram (UPDATE):** Complete the existing Class design.
5. **Row 21 — Object Action Diagram (UPDATE):** Complete the existing Produced Object with the producing action diagram.$en$,
$fa$۱. **سطر ۱۷ — Produced Object (INSERT):** Object داده‌ای را که Use Case تولید می‌کند ثبت کن.
۲. **سطر ۱۸ — Class (Produced Object) (INSERT):** Inquiry مربوط به Class نماینده آن را در PB ایجاد کن.
۳. **سطر ۱۹ — Use Case Invitation (INSERT):** Use Case مرتبطی را برای مصرف یا استفاده از Object تولیدشده دعوت کن.
۴. **سطر ۲۰ — Class Diagram (UPDATE):** طراحی Class موجود را تکمیل کن.
۵. **سطر ۲۱ — Object Action Diagram (UPDATE):** Produced Object موجود را با نمودار عمل تولیدکننده تکمیل کن.$fa$),
    ('OUTPUT_ACTOR',
$en$1. **Row 22 — Output (INSERT):** Record the result produced by the Use Case.
2. **Row 23 — Actor (Products) (INSERT):** Identify the Actor associated with the output.
3. **Row 24 — Actor Introduction (UPDATE):** Design the existing output-side Actor.
4. **Row 25 — Output Report (UPDATE):** Complete the existing Output definition.
5. **Row 26 — Object Action Diagram (UPDATE):** Complete the existing Object Action design.$en$,
$fa$۱. **سطر ۲۲ — Output (INSERT):** نتیجه‌ای را که Use Case تولید می‌کند ثبت کن.
۲. **سطر ۲۳ — Actor (Products) (INSERT):** Actor مرتبط با خروجی را مشخص کن.
۳. **سطر ۲۴ — Actor Introduction (UPDATE):** Actor موجود در سمت خروجی را طراحی کن.
۴. **سطر ۲۵ — Output Report (UPDATE):** تعریف Output موجود را تکمیل کن.
۵. **سطر ۲۶ — Object Action Diagram (UPDATE):** طراحی Object Action موجود را تکمیل کن.$fa$),
    ('INCLUDE_EXTEND',
$en$1. **Row 27 — Include (INSERT):** Add the mandatory Use Case relationship to the Activity Diagram.
2. **Row 28 — Included Use Case (INSERT):** Request the referenced Use Case in PB.
3. **Row 29 — Extend (INSERT):** Add the optional extension relationship.
4. **Row 30 — Extending Use Case (INSERT):** Request the related Use Case in PB. Include is mandatory; Extend is optional.$en$,
$fa$۱. **سطر ۲۷ — Include (INSERT):** رابطه اجباری Use Case را به Activity Diagram اضافه کن.
۲. **سطر ۲۸ — Included Use Case (INSERT):** Use Case مرجع را از طریق Request در PB درخواست کن.
۳. **سطر ۲۹ — Extend (INSERT):** رابطه توسعه اختیاری را اضافه کن.
۴. **سطر ۳۰ — Extending Use Case (INSERT):** Use Case مرتبط را از طریق Request در PB درخواست کن. Include اجباری و Extend اختیاری است.$fa$),
    ('DECISION_POINT',
$en$1. **Row 31 — Decision Point (INSERT):** Add a Decision Point to the Activity Diagram.
2. **Row 32 — Decision Matrix (UPDATE):** Design the decision matrix for the existing Decision Point.$en$,
$fa$۱. **سطر ۳۱ — Decision Point (INSERT):** یک Decision Point به Activity Diagram اضافه کن.
۲. **سطر ۳۲ — Decision Matrix (UPDATE):** ماتریس تصمیم مربوط به Decision Point موجود را طراحی کن.$fa$),
    ('CONDITION_TABLE_COMPLETION',
$en$1. **Row 33 — Condition Table (INSERT):** Create the Condition Table for the Activity Diagram.
2. **Row 34 — Condition Table Report (UPDATE):** Complete the existing Condition Table design.
3. **Row 35 — No Inquiry (UPDATE):** When no further inquiry can be derived, mark the existing Activity Diagram Completed. This closes Elaboration, not implementation or testing.$en$,
$fa$۱. **سطر ۳۳ — Condition Table (INSERT):** Condition Table مربوط به Activity Diagram را ایجاد کن.
۲. **سطر ۳۴ — Condition Table Report (UPDATE):** طراحی Condition Table موجود را تکمیل کن.
۳. **سطر ۳۵ — No Inquiry (UPDATE):** وقتی Inquiry جدیدی استخراج نشد، Activity Diagram موجود را Completed کن. این وضعیت پایان Elaboration است، نه پایان پیاده‌سازی یا آزمون.$fa$),
    ('CONSTRUCTION',
$en$1. **Row 36 — Construction (UPDATE):** Move the existing Use Case from Elaboration completion into Construction readiness.
2. **Row 37 — Code Generation (UPDATE):** Generate and review implementation code and record the Implementation Report.
3. **Row 38 — Interaction Objects Test (UPDATE):** Record interaction-object test evidence.
4. **Row 39 — Integration Test (UPDATE):** Record integration test evidence.
5. **Row 40 — Acknowledgment Test (UPDATE):** Record acknowledgment test evidence.
6. **Row 41 — User Guide (UPDATE):** Prepare and record the User Guide before demonstration. Every rule in this story updates the existing Use Case; none creates a new PB/SB record.$en$,
$fa$۱. **سطر ۳۶ — Construction (UPDATE):** Use Case موجود را از پایان Elaboration به آمادگی Construction منتقل کن.
۲. **سطر ۳۷ — Code Generation (UPDATE):** کد پیاده‌سازی را تولید و بازبینی و Implementation Report را ثبت کن.
۳. **سطر ۳۸ — Interaction Objects Test (UPDATE):** شواهد آزمون Interaction Objects را ثبت کن.
۴. **سطر ۳۹ — Integration Test (UPDATE):** شواهد آزمون Integration را ثبت کن.
۵. **سطر ۴۰ — Acknowledgment Test (UPDATE):** شواهد آزمون Acknowledgment را ثبت کن.
۶. **سطر ۴۱ — User Guide (UPDATE):** پیش از Demo، User Guide را آماده و ثبت کن. همه قواعد این داستان Use Case موجود را به‌روزرسانی می‌کنند و رکورد PB/SB جدید نمی‌سازند.$fa$),
    ('TRANSITION',
$en$1. **Row 42 — Present Demo (UPDATE):** Record the demonstration outcome.
2. **Row 43 — Beta Testing (UPDATE):** Record beta-testing results.
3. **Row 44 — Interface Testing (UPDATE):** Record interface-testing results.
4. **Row 45 — Parallel Operation Test (UPDATE):** Record parallel-operation test results.
5. **Row 46 — Data Conversion (UPDATE):** Record the data-conversion outcome.
6. **Row 47 — User Training (UPDATE):** Record user-training results and the declared transition state. All steps update the existing Use Case.$en$,
$fa$۱. **سطر ۴۲ — Present Demo (UPDATE):** نتیجه Demo را ثبت کن.
۲. **سطر ۴۳ — Beta Testing (UPDATE):** نتایج آزمون Beta را ثبت کن.
۳. **سطر ۴۴ — Interface Testing (UPDATE):** نتایج آزمون Interface را ثبت کن.
۴. **سطر ۴۵ — Parallel Operation Test (UPDATE):** نتایج آزمون Parallel Operation را ثبت کن.
۵. **سطر ۴۶ — Data Conversion (UPDATE):** نتیجه تبدیل داده را ثبت کن.
۶. **سطر ۴۷ — User Training (UPDATE):** نتایج آموزش کاربران و وضعیت انتقال تعریف‌شده را ثبت کن. همه مراحل Use Case موجود را به‌روزرسانی می‌کنند.$fa$),
    ('MAINTENANCE',
$en$1. **Row 48 — Periodic Maintenance (UPDATE):** Perform and record the periodic maintenance path.
2. **Row 49 — Sprint Review (UPDATE):** Review the operational Use Case through the regular sprint-review path.
3. **Row 50 — Emergency Maintenance (UPDATE):** Handle and record the emergency-maintenance path. These activities keep the delivered system evolving after its initial release.$en$,
$fa$۱. **سطر ۴۸ — Periodic Maintenance (UPDATE):** مسیر نگهداری دوره‌ای را اجرا و ثبت کن.
۲. **سطر ۴۹ — Sprint Review (UPDATE):** Use Case عملیاتی را از مسیر بازبینی منظم Sprint بررسی کن.
۳. **سطر ۵۰ — Emergency Maintenance (UPDATE):** مسیر نگهداری اضطراری را رسیدگی و ثبت کن. این فعالیت‌ها تکامل سیستم را پس از تحویل اولیه ادامه می‌دهند.$fa$)
) AS detail(story_code, details_en, details_fa)
WHERE story.story_code = detail.story_code;

INSERT INTO pulsar.t_colony_table1_story_rule (story_code, row_no, rule_order)
VALUES
('INCEPTION',1,1),('INCEPTION',2,2),('INCEPTION',3,3),
('ELABORATION_SETUP',4,1),('ELABORATION_SETUP',5,2),('ELABORATION_SETUP',6,3),
('OBJECT_ACTION',7,1),
('REQUIRED_INFORMATION_ACTOR',8,1),('REQUIRED_INFORMATION_ACTOR',9,2),('REQUIRED_INFORMATION_ACTOR',10,3),('REQUIRED_INFORMATION_ACTOR',11,4),
('REQUIRED_OBJECT_CLASS',12,1),('REQUIRED_OBJECT_CLASS',13,2),('REQUIRED_OBJECT_CLASS',14,3),('REQUIRED_OBJECT_CLASS',15,4),('REQUIRED_OBJECT_CLASS',16,5),
('PRODUCED_OBJECT_CLASS',17,1),('PRODUCED_OBJECT_CLASS',18,2),('PRODUCED_OBJECT_CLASS',19,3),('PRODUCED_OBJECT_CLASS',20,4),('PRODUCED_OBJECT_CLASS',21,5),
('OUTPUT_ACTOR',22,1),('OUTPUT_ACTOR',23,2),('OUTPUT_ACTOR',24,3),('OUTPUT_ACTOR',25,4),('OUTPUT_ACTOR',26,5),
('INCLUDE_EXTEND',27,1),('INCLUDE_EXTEND',28,2),('INCLUDE_EXTEND',29,3),('INCLUDE_EXTEND',30,4),
('DECISION_POINT',31,1),('DECISION_POINT',32,2),
('CONDITION_TABLE_COMPLETION',33,1),('CONDITION_TABLE_COMPLETION',34,2),('CONDITION_TABLE_COMPLETION',35,3),
('CONSTRUCTION',36,1),('CONSTRUCTION',37,2),('CONSTRUCTION',38,3),('CONSTRUCTION',39,4),('CONSTRUCTION',40,5),('CONSTRUCTION',41,6),
('TRANSITION',42,1),('TRANSITION',43,2),('TRANSITION',44,3),('TRANSITION',45,4),('TRANSITION',46,5),('TRANSITION',47,6),
('MAINTENANCE',48,1),('MAINTENANCE',49,2),('MAINTENANCE',50,3)
ON CONFLICT (story_code, row_no) DO UPDATE SET rule_order = EXCLUDED.rule_order;

DO $$
DECLARE
    v_missing integer;
    v_unmapped integer;
    v_missing_story_details integer;
BEGIN
    SELECT COUNT(*) INTO v_missing
    FROM pulsar.table_1 t
    LEFT JOIN pulsar.t_colony_table1_story_rule sr ON sr.row_no = t.row_no
    WHERE sr.row_no IS NULL;

    SELECT COUNT(*) INTO v_unmapped
    FROM pulsar.t_colony_table1_story_rule sr
    LEFT JOIN pulsar.table_1 t ON t.row_no = sr.row_no
    WHERE t.row_no IS NULL;

    SELECT COUNT(*) INTO v_missing_story_details
    FROM pulsar.t_colony_table1_story
    WHERE details_en IS NULL OR btrim(details_en) = ''
       OR details_fa IS NULL OR btrim(details_fa) = '';

    IF v_missing > 0 OR v_unmapped > 0 OR v_missing_story_details > 0 THEN
        RAISE EXCEPTION
            'Colony story metadata is incomplete: % Table 1 rows unmapped, % invalid story mappings, % stories missing bilingual details.',
            v_missing, v_unmapped, v_missing_story_details;
    END IF;
END;
$$;

COMMIT;

SELECT s.story_code, s.story_order, s.title_en, COUNT(sr.row_no) AS rule_count
FROM pulsar.t_colony_table1_story s
LEFT JOIN pulsar.t_colony_table1_story_rule sr ON sr.story_code = s.story_code
WHERE s.is_active IS TRUE
GROUP BY s.story_code, s.story_order, s.title_en
ORDER BY s.story_order;
