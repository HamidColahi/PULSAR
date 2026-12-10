# فضای مدیریت متمرکز PULSAR

- **وضعیت:** پیاده‌سازی شده؛ آزمون End-to-End در محیط محلی باقی مانده است.
- **دامنه:** نقطه ورود یکپارچه برای مدیریت مجوزها، دسترسی Renderer و محل استقرار کامپاننت‌های خارجی.
- **معماری:** از سازوکارهای فعلی مجوزدهی و کامپاننت‌های مدیریتی استفاده می‌شود و مدل امنیتی موازی ایجاد نشده است.

## مسیر Navigation

گزینه **Administration Workspace** در گروه موجود **Navigation → Administration** برای کاربرانی نمایش داده می‌شود که دست‌کم یکی از شرایط زیر را داشته باشند:

- مجوز مؤثر `SECURITY.PERMISSION.GRANT`.
- دسترسی مشاهده فعال به `page_external_component_manager`.

آیکن سراسری Permission Management از `top_controls.vue`، گزینه Renderer Access از نوار ابزار صفحه پویا در `generic_page.vue` و میانبر مستقل مدیریت کامپاننت‌ها از Dashboard حذف شده‌اند. هر سه قابلیت از فضای مدیریت متمرکز با مسیر `/administration` در دسترس هستند.

این صفحه فقط به کاربران احراز هویت‌شده ارائه می‌شود. هر API مدیریتی همچنان مجوزهای خود را در Backend بررسی می‌کند؛ مخفی کردن گزینه منو جایگزین کنترل دسترسی سمت سرور نیست.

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

پس از Pull شاخه، ابتدا Migration زیر را اجرا کن تا Action مربوط به Administration در Metadata منو ثبت شود:

`SQL/navigation_metadata.sql`

سپس Migration ترجمه‌ها را اجرا کن:

`SQL/administration_navigation_translations.sql`

این فایل عناوین انگلیسی و فارسی فضای مدیریت و کنترل‌های جستجوی جدید را به‌روزرسانی می‌کند. این Migration هیچ مجوزی اعطا نمی‌کند و دسترسی Navigation را تغییر نمی‌دهد.

## وضعیت تأیید

پیاده‌سازی در مخزن انجام شده است. موارد زیر هنوز باید در محیط محلی بررسی شوند:

- Pull و Build فرانت‌اند.
- اجرای Migration ترجمه‌ها.
- نمایش Administration برای کاربر مجاز و عدم نمایش آن برای کاربر غیرمجاز.
- بررسی بازشدن هر سه بخش و رعایت مجوزهای مربوطه.
- آزمون جستجو و صفحه‌بندی با بیش از ۵۰ کاربر واجد شرایط.
- بررسی جستجوی تعاریف مجوز، سوابق، صفحات، کامپاننت‌ها و Placementها.

## فایل‌های اصلی پیاده‌سازی

- `frontend/src/pages/administration_page.vue`
- `frontend/src/components/navigation/NavigationSidebar.vue`
- `frontend/src/components/navigation/NavigationGroup.vue`
- `frontend/src/components/security/PermissionManager.vue`
- `frontend/src/components/renderer/RendererAccessPanel.vue`
- `frontend/src/pages/external_component_manager_page.vue`
- `backend/renderer/routes.py`
- `SQL/administration_navigation_translations.sql`
