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
BEGIN
    SELECT COUNT(*) INTO v_missing
    FROM pulsar.table_1 t
    LEFT JOIN pulsar.t_colony_table1_story_rule sr ON sr.row_no = t.row_no
    WHERE sr.row_no IS NULL;

    SELECT COUNT(*) INTO v_unmapped
    FROM pulsar.t_colony_table1_story_rule sr
    LEFT JOIN pulsar.table_1 t ON t.row_no = sr.row_no
    WHERE t.row_no IS NULL;

    IF v_missing > 0 OR v_unmapped > 0 THEN
        RAISE EXCEPTION
            'Colony story mapping is incomplete: % Table 1 rows unmapped, % invalid story mappings.',
            v_missing, v_unmapped;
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
