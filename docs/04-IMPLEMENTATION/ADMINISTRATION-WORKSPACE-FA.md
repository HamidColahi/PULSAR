# فضای مدیریت متمرکز PULSAR

- **وضعیت:** پیاده‌سازی شده؛ آزمون End-to-End در محیط محلی باقی مانده است.
- **دامنه:** نقطه ورود یکپارچه برای مدیریت مجوزها، دسترسی Renderer و محل استقرار کامپاننت‌های خارجی.
- **معماری:** از سازوکارهای فعلی مجوزدهی و کامپاننت‌های مدیریتی استفاده می‌شود و مدل امنیتی موازی ایجاد نشده است.

## مسیر Navigation

در منوی کاربری احراز هویت‌شده در `top_controls.vue`، گزینه **System Administrator** برای کاربری نمایش داده می‌شود که حداقل یکی از قابلیت‌های مدیریتی زیر را داشته باشد:

- مجوز مؤثر `SECURITY.PERMISSION.GRANT`.
- دسترسی مشاهده فعال به `page_external_component_manager`.

این منو فقط یک گزینه **Administration Workspace** دارد که به مسیر `/administration` می‌رود. این مسیر تنها نقطه ورود به هر سه ابزار است؛ گزینه قبلی Administration Workspace از Navigation → Administration حذف شده تا ورودی تکراری وجود نداشته باشد. سایر صفحات پویای مدیریتی می‌توانند همچنان در گروه Metadata-driven با عنوان Navigation → Administration نمایش داده شوند.

آیکن سراسری Permission Management، گزینه Renderer Access از نوار ابزار صفحه پویا در `generic_page.vue` و میانبر مستقل مدیریت کامپاننت‌ها از Dashboard حذف شده‌اند. صفحه Workspace فقط برای کاربران احراز هویت‌شده قابل دسترسی است و هر API مدیریتی مجوز خود را مستقلاً در Backend بررسی می‌کند. مخفی کردن گزینه منو جایگزین کنترل دسترسی سمت سرور نیست. منوی کاربری با کلیک بیرون، کلید Escape یا تغییر مسیر بسته می‌شود.

## مجوزهای لازم

منوی کاربری مدیر سیستم زمانی نمایش داده می‌شود که کاربر حداقل یکی از قابلیت‌های زیر را داشته باشد. در داخل Workspace نیز فقط بخش‌های مجاز برای او نمایش داده می‌شوند:

| قابلیت | مجوز لازم |
|---|---|
| Permission Management | مجوز فعال و معتبر `SECURITY.PERMISSION.GRANT`. اگر مجوز صفحه‌محور باشد، مدیریت به همان محدوده صفحه محدود است. |
| Renderer Access Management | مجوز فعال و معتبر `SECURITY.PERMISSION.GRANT` برای صفحه مقصد یا مجوز Global تأییدشده. فهرست صفحات فقط شامل صفحات پویای واجد شرایط است. |
| مشاهده External Component Management | دسترسی فعال در `t_page_usracc` برای `page_external_component_manager` با مقدار `c_page_view = TRUE`. |
| تغییر محل استقرار کامپاننت‌های خارجی | همان دسترسی صفحه با هر دو مقدار `c_page_view = TRUE` و `c_page_update = TRUE`. |

برای مدیریت بدون محدودیت Permission Management و Renderer در تمام صفحات واجد شرایط، باید مجوز `SECURITY.PERMISSION.GRANT` به‌صورت Global اعطا شود؛ یعنی `page_key = NULL` و `global_confirmed = TRUE`. مقدار NULL بدون تأیید صریح Global به معنی دسترسی سراسری نیست. مدیریت کامپاننت‌های خارجی مستقل از این مجوز است و همچنان به پرچم‌های دسترسی صفحه نیاز دارد.

## بخش‌های فضای مدیریت

۱. **Permission Management** — کامپاننت موجود `PermissionManager.vue` را باز می‌کند.

۲. **Renderer Access Management** — مدیر ابتدا صفحه‌ای را از محدوده مجوز مؤثر خود انتخاب می‌کند و سپس `RendererAccessPanel.vue` باز می‌شود.

۳. **External Component Management** — صفحه `/external-components` را باز می‌کند. کاربر دارای مجوز مشاهده می‌تواند تنظیمات را ببیند؛ کنترل‌های تغییر فقط با مجوز ویرایش فعال هستند.

## جستجو و مدیریت فهرست‌های بزرگ

- جستجوی کاربر در Permission Management از Endpoint سمت سرور و بر اساس نام یا ایمیل استفاده می‌کند.
- جستجوی کاتالوگ مجوزها کد مجوز، عنوان ترجمه‌شده یا اصلی، نوع محدوده، Subsystem و Page Key را بررسی می‌کند.
- جستجوی سوابق مجوز، کد و عنوان مجوز، محدوده و صفحه، اعطاکننده، لغوکننده و دلیل را برای کاربر انتخاب‌شده بررسی می‌کند.
- انتخاب صفحه در Renderer Access بر اساس عنوان صفحه و Page Key قابل جستجو است.
- جستجوی کاربران Renderer در Backend انجام می‌شود و نتایج در صفحه‌های ۵۰ کاربره ارائه می‌شوند. نام کامل، ایمیل و شناسه کاربر قابل جستجو هستند. تعداد کل نتایج نیز برگردانده می‌شود و کنترل محدوده مجوز پیش از ارائه داده‌ها انجام می‌گیرد.
- در External Component Management جستجو بر اساس صفحه مقصد، کلید/Tag/توضیحات کامپاننت فعال و مشخصات Placement شامل کامپاننت، Slot، نوع و ترتیب انجام می‌شود.

## تغییرات Backend و API

- `GET /renderer/admin/pages` فقط صفحاتی را برمی‌گرداند که در محدوده مجوز مؤثر `SECURITY.PERMISSION.GRANT` کاربر قرار دارند.
- `GET /renderer/admin/access` پارامترهای `page_key`، `search`، `limit` و `offset` را می‌پذیرد. صفحه‌بندی ابتدا روی کاربران انجام می‌شود و سپس انواع Renderer به آن‌ها متصل می‌شوند.
- `PUT /renderer/admin/access` کنترل دسترسی صفحه‌محور و ثبت Audit قبلی را حفظ می‌کند.

## مهاجرت ترجمه‌ها

پس از Pull شاخه، ابتدا Migration زیر را اجرا کن تا Schema مربوط به Navigation به‌روز شود و Action قدیمی Administration Workspace از منوی Navigation حذف شود؛ ورودی Workspace فقط در منوی کاربری مدیر سیستم باقی می‌ماند:

`SQL/navigation_metadata.sql`

سپس Migration ترجمه‌ها را اجرا کن:

`SQL/administration_navigation_translations.sql`

این فایل عناوین انگلیسی و فارسی فضای مدیریت و کنترل‌های جستجوی جدید را به‌روزرسانی می‌کند. این Migration هیچ مجوزی اعطا نمی‌کند.

## وضعیت تأیید

پیاده‌سازی در مخزن انجام شده است. ورودی منوی System Administrator و بررسی قابلیت‌های مدیریتی نیز اضافه شده‌اند. موارد زیر هنوز باید در محیط محلی بررسی شوند:

- Pull و Build فرانت‌اند.
- اجرای Migration ترجمه‌ها.
- نمایش ورودی Administration Workspace در منوی System Administrator برای کاربر دارای حداقل یک قابلیت و عدم نمایش آن برای کاربر فاقد هر سه قابلیت.
- بررسی بازشدن هر سه بخش و رعایت مجوزهای مربوطه.
- آزمون جستجو و صفحه‌بندی با بیش از ۵۰ کاربر واجد شرایط.
- بررسی جستجوی تعاریف مجوز، سوابق، صفحات، کامپاننت‌ها و Placementها.

## فایل‌های اصلی پیاده‌سازی

- `frontend/src/components/top_controls.vue`
- `frontend/src/pages/administration_page.vue`
- `frontend/src/components/navigation/NavigationSidebar.vue`
- `frontend/src/components/navigation/NavigationGroup.vue`
- `frontend/src/components/security/PermissionManager.vue`
- `frontend/src/components/renderer/RendererAccessPanel.vue`
- `frontend/src/pages/external_component_manager_page.vue`
- `backend/renderer/routes.py`
- `SQL/administration_navigation_translations.sql`
