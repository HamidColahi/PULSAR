# اتصال خودکار Context فرم و حفاظت از Primary Key

**وضعیت:** در Branch توسعه پیاده‌سازی شده؛ Build محلی، آزمون خودکار و End-to-End نیازمند تأیید.  
**نسخه مرجع:** [Form Context Auto-Binding and Primary-Key Protection](../../../04-IMPLEMENTATION/FORM-CONTEXT-AUTO-BINDING.md)

## هدف
فرمی که از Grid یا Context والد/فرزند باز می‌شود باید فقط مقادیری را دریافت کند که از Context جاری به‌طور معتبر قابل استخراج‌اند. فیلدهای Primary Key حتی اگر Metadata نمایش اشتباهاً Editable باشد باید Read-only باقی بمانند.

این قابلیت از قراردادهای Metadata موجود استفاده می‌کند و Mapping اختصاصی جدول یا مدل موازی Binding ایجاد نمی‌کند.

## منابع Context و تقدم
برای INSERT سه منبع با اختیار متفاوت وجود دارد:

1. **Parent-key Context:** کلیدهای هر Parent Component از طریق Primary Key Resolver متمرکز استخراج می‌شوند و می‌توانند فیلدهای متناظر Form مقصد را مقداردهی کنند.
2. **Navigation Record:** فقط برای استخراج کلید والد و حل Binding صریح نگهداری می‌شود؛ ستون‌های عادی آن مستقیماً به Form جدید کپی نمی‌شوند.
3. **Selected Grid Record:** فقط برای Resolve کردن where_clause مربوط به Grid/Form استفاده می‌شود؛ ستون‌های عادی آن مستقیماً به Form جدید کپی نمی‌شوند.

where_clause در components_base مربوط به Grid و Form از طریق component_where.py حل می‌شود. فقط فیلدهای Filter صریح که در Form مقصد نیز وجود دارند می‌توانند مقدار اولیه بگیرند. قرارداد parm[n] حفظ می‌شود و مقادیر هویتی Runtime فقط زمانی مجازند که Metadata صریحاً به آن‌ها اشاره کند.

بنابراین فیلدهای عادی مانند عنوان، تاریخ و توضیحات خالی می‌مانند، مگر آنکه Default تعریف‌شده توسط Developer داشته باشند. مقدار هم‌نام از رکورد انتخاب‌شده به‌صورت خودکار کپی نمی‌شود.

در ساخت رکورد هم‌سطح (Sibling)، Primary Key رکورد انتخاب‌شده به رکورد جدید کپی یا به‌عنوان Binding کلید مقصد استفاده نمی‌شود. Parent-key Context و Binding صریح می‌توانند کلید والد یا Composite Child را تأمین کنند.

فیلدهای دارای الگوی Audit یعنی log_* از مقداردهی ارثی و where-clause کنار گذاشته می‌شوند.

## اصول
- فقط Context صریح و قابل ردیابی مقدار اولیه می‌دهد.
- فیلد Primary Key در UI و Backend غیرقابل ویرایش است.
- داده عادی رکورد انتخاب‌شده نباید بی‌دلیل به رکورد جدید منتقل شود.
- Frontend مرجع نهایی صحت کلید نیست؛ Backend باید قواعد را اعمال کند.

## منابع و مراجع
- PostgreSQL Constraints: https://www.postgresql.org/docs/current/ddl-constraints.html
- OWASP ASVS: https://asvs.owasp.org/
- ISO/IEC/IEEE 42010:2022: https://www.iso.org/standard/74393.html
