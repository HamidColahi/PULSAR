# یکپارچه‌سازی چرخه امتیازدهی Colony

**شناسه:** PULSAR-IMPL-COLONY-SCORE-001-FA  
**نسخه:** 1.1 | **تاریخ:** 2026-12-02  
**وضعیت:** SQL تهیه شده؛ راستی‌آزمایی دیتابیس باقی است.  
**نسخه مرجع:** [Colony Scoring Lifecycle Integration](../../../04-IMPLEMENTATION/COLONY-SCORING-LIFECYCLE.md)

## ۱. هدف
این سند اتصال امتیاز مشارکت Colony به عملیات داده PB/SB مبتنی بر Metadata در PULSAR را ثبت می‌کند. مدل مرجع امتیازدهی و SQL اصلی در منبع تاریخی PULSAR-COLONY قرار داشته و نسخه‌های موردنیاز PULSAR باید در مخزن فعال نگهداری شوند.

## ۲. تصمیم معماری
API عمومی داده PULSAR عملیات INSERT و UPDATE را انجام داده و تراکنش را Commit می‌کند. Callback امتیازدهی پس از Commit با عملیات رکورد اتمیک نیست. بنابراین کنترل چرخه امتیاز از طریق PostgreSQL Function و Trigger در لایه دیتابیس Colony انجام می‌شود؛ موتور CRUD عمومی PULSAR نباید شرط‌های اختصاصی PB/SB داشته باشد.

## ۳. Metadata امتیاز رکورد
رکوردهای Product Backlog و Sprint Backlog این مقادیر را نگهداری می‌کنند:
- c_pb_score / c_sb_score: Snapshot امتیاز جاری رکورد.
- c_pb_score_definition_id / c_sb_score_definition_id: نسخه دقیق تعریف امتیاز اعمال‌شده.

ارجاع به نسخه تعریف، مانع تغییر بی‌صدای امتیاز تاریخی رکورد در اثر اصلاح بعدی تعریف می‌شود.

## ۴. رفتار تراکنشی
### ایجاد PB
- نگاشت دقیق Table_1 از Backlog، Inquiry، Event و Reaction حل می‌شود.
- فقط Ruleهای Insert یا (Create) برای ایجاد پذیرفته می‌شوند.
- تعریف امتیاز فعال همراه رکورد ذخیره می‌شود.
- اگر رکورد Owner داشته باشد، امتیاز اولیه در همان تراکنش به Ledger افزوده می‌شود.

### Claim مالکیت PB
- تغییر c_pb_owner_id از NULL به UUID توسعه‌دهنده، Claim نخست محسوب می‌شود.
- امتیاز پایه PB به Owner تعلق می‌گیرد.
- SBهای فرزند واجد شرایط نیز به Owner PB نسبت داده می‌شوند.
- آزادسازی یا انتقال مالکیت تا زمان وجود Workflow کنترل‌شده Reversal/Transfer مسدود است.

### ایجاد SB
- Rule دقیق Insert در Table_1 شناسایی می‌شود.
- امتیاز و نسخه تعریف ذخیره می‌شوند.
- مجموع PB از امتیاز پایه و Snapshot امتیاز SBهای فرزند دوباره محاسبه می‌شود.
- اگر PB مالک داشته باشد، سهم SB به همان Owner ثبت می‌شود؛ در غیر این صورت انتساب تا Claim مالکیت به تعویق می‌افتد.

### Ledger
Ledger فقط به‌صورت Append-only ثبت می‌شود. Idempotency Key از ثبت تکراری جلوگیری می‌کند. Snapshotهای PB/SB، Aggregate والد و Ledger در تراکنش واحد هستند. مجموع مشارکت توسعه‌دهنده از Ledger منتسب به Owner محاسبه می‌شود، نه صرفاً از ستون امتیاز رکورد.

## ۵. محدودیت انتقال‌ها
نسخه فعلی ایجاد رکورد و اولین Claim مالکیت PB را امتیازدهی می‌کند؛ برای Transitionهای Update در Table_1 امتیاز صادر نمی‌کند. امتیاز تکمیل Design، Testing، Construction، Transition و Maintenance به Evaluator جداگانه مبتنی بر Transition معتبر و شواهد تکمیل نیاز دارد.

## ۶. استقرار
ترتیب Scriptهای مرجع و پیش‌نیازها باید از مستندات و SQL جاری استخراج و قبل از اجرا بازبینی شوند. صرفاً بر اساس نام فایل، تمام Scriptها را اجرا نکنید. وضعیت این سند تا زمان بررسی دیتابیس «راستی‌آزمایی‌نشده» باقی می‌ماند.

## منابع و مراجع
- PostgreSQL Trigger Documentation: https://www.postgresql.org/docs/current/sql-createtrigger.html
- PostgreSQL Transaction Tutorial: https://www.postgresql.org/docs/current/tutorial-transactions.html
- PostgreSQL Constraints: https://www.postgresql.org/docs/current/ddl-constraints.html
