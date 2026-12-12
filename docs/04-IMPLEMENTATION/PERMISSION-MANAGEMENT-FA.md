# مدیریت مجوزها و مدل اعتبارسنجی دسترسی

**وضعیت:** تغییرات کد ثبت شده‌اند؛ اجرای Migration و آزمون محلی باقی مانده است.  
**دامنه:** کاتالوگ مجوزها، اعطای مجوز به کاربران، دامنه سراسری و صفحه‌ای، رابط مدیریت مجوزها و کنترل دسترسی Backend  
**مراجع حاکم:** [Golden Basics for PULSAR](../01-FOUNDATION/GOLDEN-BASICS.md)، [PULSAR Development Manifest](../01-FOUNDATION/PULSAR-DEVELOPMENT-MANIFEST.md)

## ۱. هدف طراحی

در PULSAR تعریف مجوز از اعطای مجوز به کاربر جدا شده است:

- جدول `pulsar.t_permission` فقط کاتالوگ یکتای تعریف مجوزهاست.
- جدول `pulsar.t_permit_usracc` مشخص می‌کند کدام مجوز به کدام کاربر، در چه دامنه‌ای و برای چه بازه زمانی اعطا شده است.

هر `permission_code` فقط یک بار در کاتالوگ تعریف می‌شود؛ همان تعریف می‌تواند به کاربران مختلف، به‌صورت سراسری یا محدود به یک صفحه اعطا شود.

## ۲. ساختار داده

### ۲.۱ کاتالوگ مجوزها: `pulsar.t_permission`

این جدول فقط تعریف مجوز را نگهداری می‌کند:

| ستون | کاربرد |
|---|---|
| `permission_id` | شناسه داخلی تعریف |
| `permission_code` | کد یکتای مجوز |
| `permission_title` | عنوان نمایشی |
| `permission_desc` | توضیحات انگلیسی |\n| `permission_desc_fa` | ترجمه فارسی توضیحات؛ برای تمام مجوزها الزامی است |
| `is_active` | فعال یا غیرفعال بودن تعریف |
| `created_by`, `created_at` | اطلاعات ایجاد |
| `updated_by`, `updated_at` | اطلاعات ویرایش |

قید پایگاه داده: `UNIQUE (permission_code)`.

ستون‌های `page_key`، `scope_type`، `scope_key` و `subsystem_key` دیگر در این جدول وجود ندارند؛ این اطلاعات مربوط به نحوه اعطای مجوز هستند، نه تعریف آن.

### ۲.۲ اعطای مجوز به کاربر: `pulsar.t_permit_usracc`

| ستون | کاربرد |
|---|---|
| `permit_id` | شناسه رکورد اعطا |
| `c_user_id` | کاربر دریافت‌کننده |
| `permission_id` | کلید خارجی عددی به `pulsar.t_permission(permission_id)` |
| `page_key` | دامنه صفحه‌ای؛ کلید خارجی به `pulsar.dynamic_page(page_key)` |
| `global_confirmed` | تأیید صریح برای دامنه سراسری |
| `valid_from`, `valid_until` | بازه اعتبار |
| `is_active` | وضعیت اعطا |
| `granted_by`, `granted_at` | اطلاعات اعطاکننده |
| `revoked_by`, `revoked_at` | اطلاعات لغوکننده |
| `grant_reason` | علت اعطای مجوز |

در جدول اعطا فقط `permission_id` به‌عنوان رابطه با کاتالوگ ذخیره می‌شود. `permission_code` همچنان شناسه تجاری پایدار برای API، Metadata و Integration است؛ اما از طریق کاتالوگ بازیابی می‌شود و در جدول اعطا تکرار نمی‌شود.

## ۳. دامنه مجوز و تأیید دوم GLOBAL

در این طراحی فقط دو دامنه وجود دارد:

| `page_key` | `global_confirmed` | مفهوم |
|---|---:|---|
| کلید معتبر یک صفحه | `FALSE` | مجوز فقط در همان صفحه معتبر است |
| `NULL` | `TRUE` | مجوز در تمام صفحات معتبر است |

پایگاه داده این قواعد را enforce می‌کند:

- ستون `page_key` به `pulsar.dynamic_page(page_key)` ارجاع می‌دهد.
- ثبت مجوز سراسری بدون `global_confirmed = TRUE` مجاز نیست.
- برای مجوز صفحه‌ای، مقدار `global_confirmed` باید `FALSE` باشد.

در Permission Manager اعطای GLOBAL به دو اقدام صریح نیاز دارد:

1. مدیر گزینه تأیید دامنه سراسری را فعال کند.
2. در پنجره تأیید نهایی نیز ادامه عملیات را تأیید کند.

Backend مقدار ارسالی را مستقل بررسی می‌کند و قید پایگاه داده آخرین لایه جلوگیری از ثبت اشتباه است.

اعطای مجوز صفحه‌ای هرگز به‌دلیل وجود مجوز صفحه‌ای دیگر به GLOBAL تبدیل نمی‌شود. مجوز سراسری نیز یک رکورد مستقل است و جداگانه قابل لغو خواهد بود. پایگاه داده همچنین وجود بیش از یک رکورد فعال برای یک کاربر، مجوز و دامنه یکسان را ممنوع می‌کند: برای GLOBAL ترکیب `(c_user_id, permission_id)` و برای PAGE ترکیب `(c_user_id, permission_id, page_key)` یکتا است. بنابراین یک مجوز یکسان همچنان می‌تواند به همان کاربر در چند صفحه متفاوت اعطا شود.

## ۴. منطق تشخیص مجوز معتبر

برای یک `permission_code` و `page_key` مشخص، اعطا فقط در صورت تحقق همه شرایط زیر معتبر است:

1. تعریف مجوز در کاتالوگ فعال باشد.
2. رکورد اعطا فعال باشد.
3. زمان شروع اعتبار فرا رسیده باشد.
4. زمان پایان اعتبار خالی باشد یا هنوز فرا نرسیده باشد.
5. رکورد یا GLOBAL تأییدشده باشد یا `page_key` آن دقیقاً با صفحه درخواست‌شده برابر باشد.

اگر زمینه صفحه در درخواست مشخص نباشد، Resolver فقط مجوز GLOBAL تأییدشده را معتبر می‌داند؛ نبودن `page_key` هرگز به معنی دسترسی سراسری فرض نمی‌شود.

## ۵. مدیریت اعطای مجوزها

مجوز `SECURITY.PERMISSION.GRANT` نیز از همین مدل استفاده می‌کند:

- دارنده مجوز GLOBAL تأییدشده می‌تواند اعطای مجوزهای سراسری و صفحه‌ای را مدیریت کند.
- دارنده مجوز صفحه‌ای فقط مجوزهای همان صفحه را مدیریت می‌کند.
- مدیر صفحه‌ای اجازه اعطای مجوز GLOBAL ندارد.
- مدیر از طریق API مدیریت مجوزها نمی‌تواند مجوزی را به خودش اعطا، ویرایش یا لغو کند.
- API مدیریت مجوزها اجازه فعال‌سازی مجدد رکورد GLOBAL لغوشده را نمی‌دهد؛ برای اعطای دوباره باید رکورد جدیدی با تأیید صریح GLOBAL ایجاد شود.

این قواعد در Backend enforce می‌شوند. فیلترهای رابط کاربری صرفاً برای سهولت استفاده‌اند و مرز امنیتی محسوب نمی‌شوند.

## ۶. قرارداد API

| API | وظیفه |
|---|---|
| `GET /permissions/me` | تاریخچه مجوزهای کاربر جاری و وضعیت اعتبار |
| `GET /permissions/catalog` | دریافت تعریف‌های فعال و یکتای مجوز |
| `GET /permissions/pages` | دریافت صفحاتی که مدیر اجازه مدیریت آن‌ها را دارد |
| `GET /permissions/users/lookup` | جست‌وجوی کاربران فعال برای مدیر مجوز |
| `GET /permissions/users/{user_id}/grants` | تاریخچه اعطا در محدوده مدیریتی درخواست‌کننده |
| `POST /permissions/grants` | اعطای مجوز با `permission_code`، `page_key` و `global_confirmed` |
| `PATCH /permissions/grants/{permit_id}` | تغییر اعتبار یا وضعیت، بدون تغییر دامنه |
| `DELETE /permissions/grants/{permit_id}` | لغو مجوز با حفظ تاریخچه |

نمونه اعطای صفحه‌ای:

```json
{
  "c_user_id": "00000000-0000-0000-0000-000000000001",
  "permission_code": "GRID.BULK_DELETE",
  "page_key": "page_t_customer_grid",
  "global_confirmed": false
}
```

نمونه اعطای سراسری:

```json
{
  "c_user_id": "00000000-0000-0000-0000-000000000001",
  "permission_code": "SECURITY.PERMISSION.GRANT",
  "page_key": null,
  "global_confirmed": true
}
```

UUID نمونه صرفاً نمایشی است و نباید به‌عنوان شناسه واقعی کاربر استفاده شود.

## ۷. Migration و انتقال داده‌ها

فایل `SQL/003_permission_catalog_and_grant_scope.sql` را یک بار پس از `SQL/001_report_generator_security.sql` اجرا کنید. در نصب تازه، ابتدا Migration 003، سپس Migration 004 و بعد Seedهای به‌روزشده Grid، Function Onboarding و Colony اجرا شوند. در نصب موجود، رکوردهای Seed که قبلاً ثبت شده‌اند نیز توسط Migration منتقل می‌شوند.

این Migration اقدامات زیر را انجام می‌دهد:

- افزودن `page_key` و `global_confirmed` به جدول اعطا.
- حفظ دامنه مجوزهای قدیمی PAGE.
- تبدیل مجوزهای قدیمی SYSTEM به GLOBAL تأییدشده؛ زیرا دامنه SYSTEM در ساختار قبلی صریح بوده است.
- تبدیل اعطاهای SUBSYSTEM به چند اعطای صفحه‌ای متناظر. اگر برای یک اعطای SUBSYSTEM هیچ تعریف صفحه‌ای متناظری پیدا نشود، Migration متوقف می‌شود.
- ادغام تعریف‌های تکراری بر اساس `permission_code`.
- یکپارچه‌سازی تعریف مجوزها بر اساس `permission_code` و استفاده از `permission_id` عددی برای رابطه اعطا پس از مهاجرت دامنه.
- Migration 006 ستون `permission_id` را به `t_permit_usracc` بازمی‌گرداند، آن را از روی کاتالوگ مقداردهی می‌کند و ستون تکراری `permission_code` را حذف می‌کند.
- تمام رکوردهای تاریخچه حفظ می‌شوند؛ اعطاهای فعال تکراری با ثبت عامل اجرا در فیلدهای Audit به‌صورت لغوشده علامت‌گذاری می‌شوند.
- دو Partial Unique Index مستقل برای اعطاهای فعال GLOBAL و PAGE ایجاد می‌شود؛ در عین حال اعطای یک مجوز یکسان به همان کاربر در صفحات متفاوت مجاز می‌ماند.

پیش از اجرا، شناسه کاربر فعالِ اجراکننده و IP کلاینت را در همان نشست PostgreSQL تنظیم کنید:

```sql
SELECT set_config('pulsar.log_user', '<ACTIVE_PULSAR_USER_UUID>', FALSE);
SELECT set_config('pulsar.log_ip', '<DEPLOYMENT_CLIENT_IP>', FALSE);
```

سپس Migration را در همان نشست اجرا کنید. اسکریپت پیش از هر تغییری صحت زمینه Audit را بررسی می‌کند.

از پایگاه داده Backup بگیرید و ابتدا Migration را روی یک نسخه بازیابی‌شده آزمایش کنید. این Migration برای اجرای مجدد روی ساختار جدید طراحی نشده است. در صورت بروز خطا، تراکنش کامل Rollback می‌شود.

پس از Migration 004، در صورت نصب این قابلیت‌ها فایل‌های `SQL/grid_inline_edit_and_bulk_delete.sql`، `SQL/function_onboarding_permission.sql` و `SQL/colony_guidance_access.sql` را اجرا کنید و سپس از فایل Bootstrap به‌روزشده استفاده کنید. Bootstrap مدیر امنیتی اولیه باید بعد از Migration 003 اجرا شود.

پس از Migration 003، فایل `SQL/004_permission_description_persian.sql` را یک بار اجرا کنید؛ سپس Migrationهای 005 و 006 را به همین ترتیب اجرا کنید و Seedهای به‌روزشده Grid، Function Onboarding و Colony را اعمال کنید. این Migration ستون `permission_desc_fa` را اضافه می‌کند، توضیحات فارسی مجوزهای موجود را ثبت می‌کند و در صورت باقی‌ماندن هر مجوز بدون ترجمه، با خطا متوقف می‌شود. Seedهای به‌روزشده به Migrationهای 003 و 004 نیاز دارند و توضیحات فارسی مجوزهای جدید را نیز ثبت می‌کنند.

## ۸. مسیر معماری

```text
PermissionManager.vue
  ├── GET /permissions/me
  ├── GET /permissions/catalog
  ├── GET /permissions/pages
  ├── POST /permissions/grants
  ├── PATCH /permissions/grants/{permit_id}
  └── DELETE /permissions/grants/{permit_id}
        └── general/permissions/routes.py
              └── general/permissions/service.py
                    ├── has_permission
                    ├── require_permission
                    └── require_grant_authority
                          ├── pulsar.t_permission
                          └── pulsar.t_permit_usracc
                                └── pulsar.dynamic_page
```

مصرف‌کنندگان دیگر مجوز، از جمله Dynamic Navigation، Renderer، Report Generator، Colony و Function Onboarding، باید از Resolver مشترک یا ستون‌های جدید دامنه اعطا استفاده کنند.

## ۹. وضعیت آزمون و شواهد

تغییرات کد و Migration در Git ثبت شده‌اند؛ اما تا زمانی که روی محیط مقصد اجرا و بررسی نشوند، نباید موفقیت Migration، آزمون API یا Build فرانت‌اند را قطعی تلقی کرد.

موارد الزامی برای تأیید:

- اجرای Migration روی نسخه پشتیبان بازیابی‌شده.
- اطمینان از وجود فقط یک ردیف برای هر `permission_code`.
- اطمینان از اینکه `t_permit_usracc.permission_id` به `t_permission.permission_id` ارجاع می‌دهد و ستون `permission_code` دیگر در جدول اعطا وجود ندارد.
- اطمینان از رد شدن اعطای فعال GLOBAL تکراری.
- اطمینان از رد شدن اعطای فعال PAGE تکراری در همان صفحه و پذیرش همان مجوز در صفحه‌ای متفاوت.
- اطمینان از رد شدن `page_key` ناشناخته.
- اطمینان از رد شدن GLOBAL با `global_confirmed = FALSE` در PostgreSQL.
- اطمینان از اینکه مدیر صفحه‌ای قادر به اعطای GLOBAL یا مدیریت صفحه دیگر نیست.
- اطمینان از اینکه مدیر GLOBAL می‌تواند اعطای صفحه‌ای و سراسری را مدیریت کند.
- اجرای تست‌های Permission و Build تولیدی Frontend.
