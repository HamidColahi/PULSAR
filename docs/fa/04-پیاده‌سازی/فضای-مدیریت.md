# فضای مدیریت PULSAR

- **وضعیت:** در داشبورد پیاده‌سازی شده؛ آزمون End-to-End در محیط محلی باقی مانده است.
- **دامنه:** نمایش سه قابلیت مدیریتی مستقل در یک دسته‌بندی واحد در داشبورد.
- **معماری:** از کامپاننت‌ها و سرویس‌های مجوزدهی موجود استفاده می‌شود. هر قابلیت مجوز مستقل دارد و محدودیت‌های مجوز صفحه‌ای و محدوده اعطای مجوز همچنان برقرار هستند.

## محل قرارگیری در داشبورد

دسته‌بندی **Administration Workspace** در داشبورد کاربران احراز هویت‌شده نمایش داده می‌شود. این بخش دیگر در `top_controls.vue` قرار ندارد و ورودی جداگانه‌ای نیز به Navigation اضافه نمی‌کند.

سه کارت این دسته‌بندی به‌صورت مستقل بررسی می‌شوند:

۱. **Permission Management** — کامپاننت موجود `PermissionManager.vue` را باز می‌کند.

۲. **Renderer Access Management** — امکان جستجو و انتخاب صفحه مجاز را فراهم می‌کند و سپس `RendererAccessPanel.vue` را باز می‌کند.

۳. **External Component Management** — صفحه `/external-components` را باز می‌کند.

فقط کارت‌هایی نمایش داده می‌شوند که مجوز قابلیت مربوط به آن‌ها مؤثر باشد و کنترل محدوده دسترسی نیز موفق شود. مسیر قدیمی `/administration` برای سازگاری به `/dashboard` هدایت می‌شود.

## مجوزهای مستقل قابلیت‌ها

| قابلیت داشبورد | مجوز لازم | محدودیت امنیتی تکمیلی |
|---|---|---|
| Permission Management | `SECURITY.PERMISSION.MANAGE` | برای عملیات اعطای مجوز، `SECURITY.PERMISSION.GRANT` نیز الزامی است و محدوده صفحه یا Global را تعیین می‌کند. |
| Renderer Access Management | `RENDERER.ACCESS.MANAGE` | برای صفحه انتخاب‌شده، `SECURITY.PERMISSION.GRANT` نیز لازم است؛ مدیریت انواع Renderer به مجوز Global تأییدشده نیاز دارد. |
| External Component Management | `EXTERNAL_COMPONENT.MANAGE` | دسترسی مشاهده فعال در `t_page_usracc` برای `page_external_component_manager` الزامی است؛ عملیات تغییر علاوه بر آن به `c_page_update = TRUE` نیاز دارد. |

این سه مجوز در کاتالوگ مستقل هستند و برای فعال‌کردن هر قابلیت باید به‌صورت Global و با `page_key = NULL` و `global_confirmed = TRUE` تخصیص یابند. این مجوزها فقط دسترسی به ابزار مدیریتی را فعال می‌کنند؛ محدوده واقعی عملیات همچنان با `SECURITY.PERMISSION.GRANT` یا پرچم‌های دسترسی صفحه‌ای محدود می‌شود.

Migration زیر تعاریف مجوزها را ایجاد می‌کند و دسترسی مؤثر مدیران فعلی را حفظ می‌کند:

`SQL/005_administration_workspace_permissions.sql`

- محدوده مجوزهای مؤثر قبلی `SECURITY.PERMISSION.GRANT` برای دو قابلیت Permission Management و Renderer Access حفظ می‌شود.
- دسترسی مشاهده فعال قبلی به صفحه External Component Manager به مجوز مستقل `EXTERNAL_COMPONENT.MANAGE` منتقل می‌شود.

این Migration محدوده دسترسی موجود را گسترش نمی‌دهد. پرچم‌های دسترسی صفحه‌ای External Component Manager همچنان جداگانه کنترل می‌شوند.

## کنترل دسترسی API

- APIهای کاتالوگ مجوز، صفحات قابل مدیریت، جستجوی کاربران، سوابق، اعطا، ویرایش و لغو مجوز به `SECURITY.PERMISSION.MANAGE` نیاز دارند. عملیات اعطا و تغییر مجوز همچنان کنترل محدوده `SECURITY.PERMISSION.GRANT` را نیز اعمال می‌کنند.
- APIهای مدیریت Renderer به `RENDERER.ACCESS.MANAGE` نیاز دارند و کنترل محدوده صفحه‌ای/Global مجوز `SECURITY.PERMISSION.GRANT` را حفظ می‌کنند.
- APIهای External Component Manager به `EXTERNAL_COMPONENT.MANAGE` نیاز دارند و کنترل مستقل مشاهده/ویرایش صفحه را نیز حفظ می‌کنند.

نمایش یا عدم نمایش کارت‌ها فقط برای تجربه کاربری است؛ Backend هر قابلیت و محدوده امنیتی آن را مستقلاً بررسی می‌کند.

## جستجو

- Permission Management قابلیت‌های جستجوی سمت سرور کاربران، کاتالوگ مجوز و سوابق را حفظ می‌کند.
- Renderer Access Management امکان جستجو بر اساس عنوان و کلید صفحه را پیش از بازکردن پنل مدیریت کاربران فراهم می‌کند.
- External Component Management جستجوهای فعلی صفحه، کامپاننت و محل استقرار را حفظ می‌کند.

## استقرار

پس از Pull شاخه، از دیتابیس نسخه پشتیبان تهیه کن و Migration زیر را فقط یک بار اجرا کن:

`SQL/005_administration_workspace_permissions.sql`

پیش از اجرا، در همان Session دیتابیس، کاربر فعال استقرار و IP کلاینت را تنظیم کن:

```sql
SELECT set_config('pulsar.log_user', '<ACTIVE_PULSAR_USER_UUID>', FALSE);
SELECT set_config('pulsar.log_ip', '<DEPLOYMENT_CLIENT_IP>', FALSE);
```

این Migration افزایشی است و مجوز `SECURITY.PERMISSION.GRANT` یا دسترسی‌های صفحه‌ای موجود را حذف نمی‌کند.

## وضعیت تأیید

تغییرات مخزن Commit شده‌اند؛ موارد زیر باید در محیط محلی بررسی شوند:

- Pull شاخه و Build فرانت‌اند.
- اجرای Migration شماره ۰۰۵ فقط یک بار.
- نمایش کارت‌های داشبورد متناسب با مجوزهای کاربر واردشده.
- دریافت HTTP 403 از API هر قابلیت در صورت نبود مجوز مربوطه.
- حفظ کنترل محدوده مجوزهای قبلی در Permission Management و Renderer.
- حفظ کنترل مستقل مشاهده و ویرایش صفحه در External Component Manager.

## فایل‌های اصلی پیاده‌سازی

- `frontend/src/pages/dashboard_page.vue`
- `frontend/src/components/top_controls.vue`
- `frontend/src/router/index.js`
- `backend/general/permissions/routes.py`
- `backend/renderer/routes.py`
- `backend/external_components/routes.py`
- `backend/general/permissions/service.py`
- `SQL/005_administration_workspace_permissions.sql`
