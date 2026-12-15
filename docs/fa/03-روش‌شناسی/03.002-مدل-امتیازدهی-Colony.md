<!-- Curated Persian translation of the scoring model maintained in PULSAR. The English source remains canonical. -->

# مدل امتیازدهی Colony

**شناسه سند:** COL-ARCH-SCORE-001-FA  
**نسخه:** 1.3  
**تاریخ:** 2026-12-02  
**وضعیت:** مدل اولیه پیاده‌سازی  
**نسخه مرجع:** [Colony Scoring Model](../../../03-METHODOLOGY/COLONY-SCORING-MODEL.md)  
**سند پیاده‌سازی مرتبط:** [چرخه امتیازدهی Colony](../04-پیاده‌سازی/چرخه-امتیازدهی-Colony.md)

## ۱. هدف

امتیازدهی Colony میزان مشارکت مرتبط با مالکیت Backlog و Work Productهای توسعه را ثبت می‌کند. هر آیتم Product Backlog (PB) با امتیاز پایه 1.00 آغاز می‌شود. پس از Claim مالکیت و ثبت فعالیت‌های توسعه بعدی، سهم مشارکت به مالک منتسب می‌شود.

## ۲. مفاهیم اصلی

- **Score Definition:** تعریف نسخه‌دار امتیاز پایه موقت برای نوع پایدار آیتم و محدوده Backlog.
- **Record Score:** Snapshot امتیاز ذخیره‌شده روی یک رکورد PB یا SB.
- **Score Ledger:** تاریخچه Append-only تراکنش‌های امتیاز شامل منبع، مالک، دلیل و Delta امتیاز.
- **PB Aggregate Score:** مجموع تجمعی مشارکت مرتبط با یک آیتم PB.
- **Owner Contribution:** مجموع ورودی‌های Ledger منتسب به یک توسعه‌دهنده.

ستون‌های امتیاز PB و SB، Snapshot/Cache عملیاتی هستند. Ledger منبع قابل حسابرسی تغییرات امتیاز است.

## ۳. قواعد اولیه

1. رکورد PB جدید، امتیاز پایه موقتی را بر اساس Rule دقیق ایجاد آن در Table_1 دریافت می‌کند.
2. امتیاز اولیه PB هنگام Claim مالکیت به توسعه‌دهنده منتسب می‌شود، نه زمانی که آیتم هنوز در صف مشترک و بدون مالک قرار دارد.
3. آیتم SB امتیاز پایه را از Score Definition فعال متناظر با Rule دقیق ایجاد خود در Table_1 می‌گیرد.
4. هنگامی که SB برای Owner مربوط به PB مشارکت ایجاد می‌کند، تراکنش Ledger، PB مرتبط، آیتم SB، تعریف امتیاز، Snapshot مالک و Idempotency Key را ثبت می‌کند.
5. تغییر امتیاز به‌صورت ورودی افزایشی Ledger ثبت می‌شود. اصلاحات با Reversal یا Adjustment صریح انجام می‌شوند؛ ردیف‌های تاریخی Ledger بازنویسی نمی‌شوند.
6. تغییر Score Definition فقط بر رکوردهایی اثر می‌گذارد که از آن پس امتیازدهی می‌شوند. امتیاز رکوردهای موجود بی‌صدا محاسبه مجدد نمی‌شود.

## ۴. پوشش نوع رکوردهای Table_1

فهرست زیر شامل ۴۱ زوج متمایز از نوع رکورد هدف و Backlog در ردیف‌های ۱ تا ۵۰ Table_1 است. گونه‌های وابسته به Context برای Actor و Class جداگانه از طریق نگاشت Score Code تعیین می‌شوند. Event، Inquiry و Reaction ابعاد Rule هستند و نوع رکورد هدف جداگانه محسوب نمی‌شوند.

| Backlog | رکورد هدف در Table_1 | Score Code | امتیاز اولیه |
|---|---|---|---:|
| PB | Product Backlog | PB_ITEM | 1 |
| PB | Usecase اصلی | PRIMARY_USECASE | 1 |
| SB | تعریف Usecase | USECASE_DEFINITION | 2 |
| SB | Usecase | USECASE | 2 |
| SB | Sprint Backlog | SPRINT_BACKLOG | 1 |
| SB | نمودار فعالیت | ACTIVITY_DIAGRAM | 2 |
| SB | کنش شیء | OBJECT_ACTION | 2 |
| SB | اطلاعات موردنیاز | REQUIRED_INFORMATION | 1 |
| PB | Actor | ACTOR_REQUIREMENTS / ACTOR_PRODUCTS | 1 |
| PB/SB | معرفی Actor | ACTOR_INTRODUCTION | 1 |
| SB | گزارش ورودی | INPUT_REPORT | 1 |
| SB | شیء موردنیاز | REQUIRED_OBJECT | 2 |
| PB | Class | CLASS_REQUIRED_OBJECT / CLASS_PRODUCED_OBJECT | 2 |
| SB | نمودار Class | CLASS_DIAGRAM | 2 |
| SB | شیء تولیدشده | PRODUCED_OBJECT | 2 |
| SB | نمودار کنش شیء | OBJECT_ACTION_DIAGRAM | 2 |
| SB | خروجی | OUTPUT | 1 |
| PB | Usecase | USECASE | 2 |
| SB | Include | INCLUDE | 1 |
| SB | Extend | EXTEND | 1 |
| SB | نقطه تصمیم | DECISION_POINT | 2 |
| SB | ماتریس تصمیم | DECISION_MATRIX | 2 |
| SB | جدول شرط | CONDITION_TABLE | 3 |
| SB | گزارش جدول شرط | CONDITION_TABLE_REPORT | 1 |
| PB | نمودار Usecase | USECASE_DIAGRAM | 2 |
| PB | گزارش پیاده‌سازی | IMPLEMENTATION_REPORT | 5 |
| PB | گزارش آزمون اشیای تعاملی | INTERACTION_OBJECTS_TEST_REPORT | 3 |
| PB | گزارش آزمون یکپارچه‌سازی | INTEGRATION_TEST_REPORT | 4 |
| PB | گزارش آزمون تأیید | ACKNOWLEDGMENT_TEST_REPORT | 2 |
| PB | راهنمای کاربر | USER_GUIDE | 2 |
| PB | گزارش Demo | DEMO_REPORT | 3 |
| PB | گزارش Block | BLOCK_REPORT | 3 |
| PB | گزارش آزمون رابط | INTERFACE_TESTING_REPORT | 3 |
| PB | گزارش آزمون عملیات موازی | PARALLEL_OPERATION_TEST_REPORT | 4 |
| PB | گزارش Transition | TRANSITION_REPORT | 4 |
| PB | گزارش شکست | FAILED_REPORT | 1 |
| PB | گزارش نگهداری دوره‌ای | PERIODIC_MAINTENANCE_REPORT | 2 |
| PB | گزارش بازبینی Sprint تقویمی | CALENDAR_SPRINT_REVIEW_REPORT | 2 |
| PB | گزارش نگهداری اضطراری | EMERGENCY_MAINTENANCE_REPORT | 5 |

Usecase و Actor Introduction دارای Scope برابر BOTH هستند، زیرا Table_1 آن‌ها را هم در PB و هم در SB قرار می‌دهد. Actor و Class بر اساس مقدار دقیق Inquiry خود، Score Code وابسته به Context می‌گیرند.

این مقادیر، قضاوت اولیه مهندسی بر اساس پیچیدگی نسبی، تلاش راستی‌آزمایی و ریسک عملیاتی‌اند. این مقادیر موقت هستند و معیار کالیبره‌شده بهره‌وری محسوب نمی‌شوند. EVENT، REQUEST و INVITATION دسته‌های کمکی Rule هستند، نه نوع رکورد هدف در ستون pbi_sbi مربوط به Table_1.

## ۵. یکپارچه‌سازی چرخه تراکنشی

فایل SQL/pulsar.fn_cln_score_lifecycle.sql توابع و Triggerهای دیتابیس را نصب می‌کند. فایل SQL/pulsar.fn_cln_score_lifecycle_newfunc.sql قرارداد ثبت NewFunc را برای هر پنج تابع چرخه عمر اعمال می‌کند؛ تعریف نصب‌شده با pg_get_functiondef استخراج و عنوان دوزبانه آن‌ها ثبت می‌شود.

یکپارچه‌سازی در سطح دیتابیس عمدی است: PULSAR از CRUD مبتنی بر Metadata استفاده می‌کند و ثبت امتیاز باید صرف‌نظر از مسیر برنامه‌ای که عملیات را انجام می‌دهد، در همان تراکنش نوشتن PB/SB باقی بماند.

- رکوردهای جدید PB و SB با کلید دقیق Table_1 شامل Backlog، Inquiry، Event و Reaction تطبیق داده می‌شوند.
- برای ایجاد رکورد فقط Ruleهای Insert و (Create) پذیرفته می‌شوند. ردیف‌های صرفاً Update، ایجاد رکورد جدید محسوب نمی‌شوند.
- PB/SB مقادیر c_pb_score_definition_id و c_sb_score_definition_id را نگهداری می‌کنند تا نسخه دقیق تعریف امتیاز اعمال‌شده روی هر رکورد حفظ شود.
- Owner مربوط به PB هنگام اولین Claim مالکیت، امتیاز پایه PB را دریافت می‌کند. رکوردهای Insert واجد شرایط SB موجود نیز در زمان Claim به همان Owner منتسب می‌شوند.
- ایجاد SB جدید، Aggregate مربوط به PB والد را به‌روز می‌کند و اگر PB از قبل Owner داشته باشد، امتیاز SB به همان Owner ثبت می‌شود.
- اگر PB بدون Owner باشد، Snapshot امتیاز SB حفظ می‌شود و انتساب آن تا زمان Claim مالکیت PB به تعویق می‌افتد.
- انتقال یا آزادسازی مالکیت تا زمان وجود Workflow اختصاصی Reversal/Transfer رد می‌شود.
- نوشتن Ledger، Snapshot امتیاز و به‌روزرسانی Aggregate مربوط به PB در یک تراکنش دیتابیس انجام می‌شوند.

## ۶. Bootstrap تاریخی

فایل SQL/pulsar.t_cln_score_ledger_table1_bootstrap.sql رکوردهای موجود را بر اساس نگاشت دقیق Table_1 مقداردهی اولیه می‌کند، ارجاع نسخه Score Definition را ذخیره می‌کند، Aggregateهای PB را بازسازی و مشارکت تاریخی را با نوع SCORE_ADJUSTMENT ثبت می‌کند.

- فقط Ruleهای ایجاد رکورد Insert و (Create) امتیازدهی می‌شوند.
- رکوردهای PB/SB بدون Owner تا پیش از Claim مالکیت به توسعه‌دهنده منتسب نمی‌شوند.
- رکوردهای بدون تطبیق و Transitionهای صرفاً Update رد می‌شوند و برای امتیازدهی تکمیل در آینده گزارش خواهند شد.
- Idempotency Keyهای پایدار از ثبت تکراری مشارکت تاریخی در اجرای مجدد جلوگیری می‌کنند.

## ۷. مرز امتیازدهی Transitionهای Update

یکپارچه‌سازی فعلی، ایجاد رکورد و اولین Claim مالکیت PB را امتیازدهی می‌کند. برای Transitionهای Update در Table_1 مانند Design، Testing، Construction، Transition یا Maintenance امتیاز دوم صادر نمی‌کند.

این موارد به Completion Evaluator جداگانه‌ای نیاز دارند که بر اساس Transitionهای معتبر و شواهد تکمیل عمل کند؛ صرف تغییر یک فیلد توصیفی، شاهد کافی برای تکمیل فعالیت نیست.

## ۸. تکامل مبتنی بر AI

در آینده AI می‌تواند Work Productهای مشاهده‌شده را تحلیل و نسخه جدیدی از Score Definition پیشنهاد کند. هر پیشنهاد باید دلیل و Evidence داشته باشد و به تأیید صریح نیاز دارد. AI نباید ردیف‌های تاریخی Ledger را بازنویسی یا امتیاز رکوردهای موجود را بی‌صدا تغییر دهد.

## ۹. مرزهای باقی‌مانده پیاده‌سازی

- انتقال یا آزادسازی مالکیت پیاده‌سازی نشده است.
- امتیازدهی Transitionهای Update و تکمیل فعالیت پیاده‌سازی نشده است.
- API گزارش مشارکت توسعه‌دهندگان پیاده‌سازی نشده است.
- بهینه‌سازی امتیاز با AI صرفاً در حد پیشنهاد است و به تأیید صریح نیاز دارد.
- c_pb_estimate و c_sb_estimate برآورد تلاش هستند و با امتیاز مشارکت قابل جایگزینی نیستند.

## ۱۰. ترتیب اجرا

1. SQL/pulsar.t_cln_product_backlog.sql
2. SQL/pulsar.t_cln_sprint_backlog.sql
3. SQL/pulsar.t_cln_score_definition.sql
4. SQL/pulsar.t_cln_score_ledger.sql
5. SQL/pulsar.t_cln_score_dictionary.sql (عنوان دوزبانه دو جدول جدید امتیازدهی)
6. SQL/pulsar.fn_cln_score_lifecycle.sql
7. SQL/pulsar.fn_cln_score_lifecycle_newfunc.sql (ثبت کاتالوگ توابع و عنوان‌های EN/FA)
8. SQL/pulsar.t_cln_score_ledger_table1_bootstrap.sql

Scriptهای چرخه عمر و Bootstrap هنوز روی دیتابیس هدف اجرا نشده‌اند. پیش از استفاده در Production، آن‌ها را در محیط کنترل‌شده اعتبارسنجی کنید.

## منابع و مراجع

- منبع روش‌شناسی Colony، مقاله «A New Agile Hybrid Methodology for Software Development Inspired by Jellyfish Systems» (2023)، نسخه فارسی منتقل‌شده در همین پوشه.
- PostgreSQL Trigger Documentation: https://www.postgresql.org/docs/current/sql-createtrigger.html
- PostgreSQL Transaction Tutorial: https://www.postgresql.org/docs/current/tutorial-transactions.html
- PostgreSQL Constraints: https://www.postgresql.org/docs/current/ddl-constraints.html
- NIST SP 800-218, Secure Software Development Framework: https://csrc.nist.gov/pubs/sp/800/218/final
