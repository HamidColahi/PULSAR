# مدیریت دسترسی Renderer و خروجی چندقالبی

**وضعیت:** در Branch توسعه پیاده‌سازی شده؛ Build محلی، Migration دیتابیس و End-to-End نیازمند تأیید هستند.  
**نسخه مرجع:** [Renderer Access Management and Multi-Format Export](../../../04-IMPLEMENTATION/RENDERER-ACCESS-AND-EXPORTS.md)

## ۱. هدف
Renderer مجموعه کامل نتایج Grid یا Report Generator جاری را به قالب فایل ثبت‌شده تبدیل می‌کند. قرارداد مجوزدهی برای هر دو مسیر یکسان است.

## ۲. مدل Registry و دسترسی
- pulsar.t_renderer_type کاتالوگ قالب‌هاست.
- pulsar.t_renderer_usracc مجوز یک کاربر برای یک Renderer در یک صفحه را نگهداری می‌کند.
- pulsar.t_page_usracc.c_page_renderer قابلیت Renderer در سطح صفحه است.
- کاربر باید دسترسی مشاهده فعال صفحه داشته باشد.
- نوع Renderer باید فعال باشد.
- Grant دقیق ترکیب کاربر، page_key و نوع Renderer باید وجود داشته باشد.

Query نمایش قالب‌ها و هر درخواست Export این شرایط را در Backend اعمال می‌کنند. مخفی یا غیرفعال‌کردن گزینه UI مرز امنیتی نیست.

## ۳. منوی Renderer و مدیریت Grant
Toolbar از GET /renderer/types?page_key=... فقط قالب‌های فعال و صریحاً مجاز کاربر را نمایش می‌دهد. این منو در صفحات Report Generator نیز در دسترس است.

کاربر دارای SECURITY.PERMISSION.GRANT مؤثر می‌تواند Renderer Access را باز کند. ماتریس صفحه‌ای کاربران فعال و نوع‌های ثبت‌شده را نشان می‌دهد و امکان اعطا یا لغو را فراهم می‌کند.

Endpointهای مدیریت:
- GET /renderer/admin/access?page_key=...
- PUT /renderer/admin/access با c_user_id، page_key، c_renderer_type و enabled.
- PATCH /renderer/admin/types/{renderer_type}/state برای فعال یا غیرفعال‌سازی نوع Renderer با مجوز سیستم‌سطح لازم.

API نام Handler دلخواه را نمی‌پذیرد؛ Handler ابتدا باید در Backend پیاده‌سازی و به Allow-list افزوده شود.

## ۴. قالب‌های پشتیبانی‌شده
| کد | Handler | فایل |
|---|---|---|
| pdf | renderer_pdf | PDF |
| xlsx | renderer_xlsx | Excel |
| csv | renderer_csv | CSV |
| md | renderer_md | Markdown |
| docx | renderer_docx | Word |

Migrationهای Registry و Translation قالب‌ها را ثبت می‌کنند اما Grant کاربر ایجاد نمی‌کنند؛ مدیر باید Grantها را از ابزار Renderer Access تخصیص دهد.

## ۵. رفتار Export
در Grid پویا، خروجی باید تمام ردیف‌های منطبق با محدوده where_clause، Context ناوبری، محدوده جستجوی جاری و ترتیب مرتب‌سازی معتبر را شامل شود؛ نه فقط ردیف‌های بارگذاری‌شده یا صفحه جاری Pagination. ترتیب و Visibility ستون‌ها از Grid جاری دریافت می‌شود. محدودیت‌ها و ستون‌های Binary مطابق قرارداد Renderer اعمال می‌شوند.

## ۶. مرز امنیتی
مجوز Renderer، دسترسی مشاهده صفحه و قابلیت Renderer صفحه مستقل‌اند. وجود Grant نوع Renderer به‌تنهایی دسترسی صفحه را ایجاد نمی‌کند. تمام بررسی‌ها باید در Backend و برای هر درخواست انجام شوند.

## منابع و مراجع
- OWASP ASVS 5.0: https://asvs.owasp.org/
- NIST SP 800-218: https://csrc.nist.gov/pubs/sp/800/218/final
- PostgreSQL Transactions: https://www.postgresql.org/docs/current/tutorial-transactions.html
