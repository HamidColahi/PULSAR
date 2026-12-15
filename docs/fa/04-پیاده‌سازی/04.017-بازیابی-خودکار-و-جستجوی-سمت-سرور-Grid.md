# بازیابی خودکار و جستجوی سمت سرور در Grid

**وضعیت:** در Branch توسعه پیاده‌سازی شده؛ راستی‌آزمایی Runtime محلی باقی است.  
**نسخه مرجع:** [Grid Auto Retrieve and Server-Side Search](../../../04-IMPLEMENTATION/GRID-AUTO-RETRIEVE.md)

## هدف
وقتی Developer یا کاربر Auto Retrieve را غیرفعال کرده است، صفحه پویا نباید تمام رکوردهای Grid را خودکار دریافت کند. ساختار Grid و کنترل‌های جستجو باید در دسترس بمانند تا کاربر ابتدا Filter تعریف و سپس Refresh را صریحاً انتخاب کند.

Filter باید نتیجه دیتابیس را کاهش دهد؛ فیلترکردن صرفاً در مرورگر کافی نیست، زیرا همچنان کل مجموعه داده منتقل و در حافظه ساخته می‌شود.

## تعیین مقدار مؤثر Auto Retrieve
ترتیب Resolve:
1. ترجیح صریح کاربر برای همان Grid؛
2. مقدار پیش‌فرض Developer در pulsar.dynamic_page.c_auto_retrieve_default؛
3. مقدار سازگاری TRUE، اگر مقدار پیش‌فرض صفحه موجود نباشد.

پیش‌فرض Developer در سطح صفحه است. Override کاربر در Preference موجود Grid بر اساس کاربر، Component و Field Mode ذخیره می‌شود.

## حالت فعال
- ابتدا Layout و Search Filter ذخیره‌شده بارگذاری می‌شوند.
- درخواست اولیه داده پس از آماده‌شدن ترجیح مؤثر و Filterها ارسال می‌شود.
- Refresh برای Query صریح باقی می‌ماند.
- روشن‌کردن Auto Retrieve ترجیح را ذخیره و با Filterهای جاری داده را دریافت می‌کند.

## حالت غیرفعال
- ستون‌ها، Search Panel، کنترل‌های Layout و Toolbar باقی می‌مانند.
- درخواست اولیه فهرست رکورد ارسال نمی‌شود.
- Grid خالی به کاربر می‌گوید Filter تنظیم و Refresh را انتخاب کند.
- Refresh با Filterهای جاری داده را صریحاً دریافت می‌کند.
- خاموش‌کردن Auto Retrieve ترجیح را ذخیره و ردیف‌ها و Selection موجود را پاک می‌کند تا داده قدیمی به‌جای نتیجه Filter جدید نمایش داده نشود.

Auto Retrieve فقط دریافت خودکار را کنترل می‌کند؛ Refresh دستی یا اجرای صریح Report Generator را غیرفعال نمی‌کند.

## Report Generator
Report Generator از همان پیش‌فرض Developer و Preference کاربر برای Grid منبع استفاده می‌کند و Scope آن بر اساس page_key و field_mode برابر list است. در حالت OFF، Preview اولیه و اجرای مجدد خودکار ناشی از انتخاب گزارش ذخیره‌شده یا تغییر Context والد نباید بدون درخواست صریح کاربر انجام شود.

## منابع و مراجع
- PostgreSQL Query Planning: https://www.postgresql.org/docs/current/using-explain.html
- PostgreSQL LIMIT/OFFSET and Pagination: https://www.postgresql.org/docs/current/queries-limit.html
- OWASP ASVS: https://asvs.owasp.org/
