# کامپوننت‌های وب خارجی در پالسار

**شناسه سند:** PULSAR-IMPL-EWC-001-FA  
**نسخه:** 1.1  
**تاریخ:** 2026-12-10  
**وضعیت:** Runtime پیاده‌سازی‌شده و آزمون Context Panel تأییدشده؛ Placement Manager پیاده‌سازی‌شده و در انتظار آزمون محلی  
**دامنه:** معرفی معماری، ثبت، پیکربندی، یکپارچه‌سازی و بهره‌برداری از کامپوننت‌های وب خارجی  
**استانداردهای حاکم:** اصول Golden Basics پالسار (GB-01 تا GB-24) و PULSAR Development Manifest  
**سند مرجع انگلیسی:** [External Web Components in PULSAR](./EXTERNAL-WEB-COMPONENTS-USER-GUIDE.md)  
**مستند فنی مرتبط:** [External Web Component Runtime](./EXTERNAL-WEB-COMPONENT-RUNTIME.md)

## ۱. هدف

پالسار امکان استفاده از کامپوننت‌هایی را فراهم می‌کند که مستقل از کد Vue پالسار و با استفاده از استاندارد مرورگر **Web Components / Custom Elements** توسعه داده شده‌اند.

این کامپوننت‌ها می‌توانند به‌صورت یک ماژول JavaScript از نوع ES Module منتشر شوند و از طریق Metadata در پالسار مورد استفاده قرار گیرند. بنابراین برای افزودن هر کامپوننت خارجی، نیازی به ایجاد یک Vue Component اختصاصی یا افزودن منطق شرطی برای یک صفحه مشخص در Frontend پالسار نیست.

هدف این قابلیت، فراهم‌کردن امکان توسعه و تکامل مستقل اجزای رابط کاربری است؛ درحالی‌که پالسار مسئولیت ثبت کامپوننت، تعیین محل استقرار، حل تنظیمات زمان اجرا، بارگذاری ماژول مورد اعتماد و یکپارچه‌سازی آن با میزبان را حفظ می‌کند.

این سند رفتار پیاده‌سازی‌شده و روش استفاده از آن را توضیح می‌دهد. این قابلیت در وضعیت فعلی نه یک محیط ایزوله برای اجرای کد غیرقابل اعتماد است و نه یک پل مجاز برای اجرای مستقیم عملیات حساس Backend.

## ۲. قابلیت‌ها و وضعیت پیاده‌سازی

در حال حاضر سه محل استقرار (Placement) پشتیبانی می‌شود:

| مقدار | محل نمایش | منبع تنظیمات |
|---|---|---|
| `PAGE` | محتوای صفحه پویا | Metadata همان صفحه در `pulsar.dynamic_page.c_external_components` |
| `PANEL` | پنل زمینه صفحه (Context Panel) | Metadata همان صفحه؛ نمایش توسط `context_panel.vue` |
| `DASHBOARD` | داشبورد فضای کاری کاربر | رکورد صفحه `dashboard_page` |

موارد زیر پیاده‌سازی شده‌اند:

- ثبت هویت کامپوننت و نشانی ماژول در Registry.
- تعریف محل استقرار در Metadata صفحه، همراه با وضعیت فعال‌بودن، ترتیب نمایش، Slot، ویژگی‌ها، Properties، رویدادها و ابعاد اختیاری.
- بارگذاری ES Module با استفاده از Subresource Integrity (SRI).
- بررسی ثبت‌شدن Custom Element مورد انتظار.
- اختصاص Properties تعریف‌شده و اطلاعات Runtime/Page Context به کامپوننت.
- انتقال رویدادهای سفارشی DOM که صریحاً در Metadata تعریف شده‌اند به میزبان Vue.
- دریافت Runtime صفحه پس از احراز هویت و بررسی دسترسی کاربر به صفحه.
- دریافت Runtime داشبورد برای کاربر احراز هویت‌شده.

**شاهد آزمون موفق:** کامپوننت مستقل `PULSAR_HELLO_CARD` از داشبورد خارج و در Context Panel صفحه `page_t_cln_project_grid` قرار داده شد. پس از ورود به صفحه معرفی پروژه، بازکردن پنل و کلیک روی دکمه کامپوننت، رویداد `pulsar-action` در Console مرورگر مشاهده شد:

```text
ContextPanel: external component event
{
  componentKey: 'PULSAR_HELLO_CARD',
  eventName: 'pulsar-action',
  detail: { ... }
}
```

این نتیجه، مسیر آزمایش‌شده PANEL، بارگذاری ماژول، ایجاد Custom Element و انتقال رویداد را در محیط کاربر تأیید می‌کند. این تأیید به معنی آزمون همه کامپوننت‌ها یا همه حالت‌های استقرار نیست.

## ۳. مدل معماری

این قابلیت از چهار مسئولیت مستقل تشکیل شده است:

۱. **ماژول خارجی (External Module):** رابط کاربری را با استاندارد Custom Elements مرورگر پیاده‌سازی می‌کند و نیازی به وابستگی به Vue یا اجزای داخلی Frontend پالسار ندارد.

۲. **رجیستری کامپوننت (Component Registry):** جدول `pulsar.external_component_registry` فهرست معتبر کامپوننت‌ها، نام Tag، نشانی ماژول، هش یکپارچگی و وضعیت فعال‌بودن آن‌ها را نگهداری می‌کند.

۳. **Metadata محل استقرار (Placement Metadata):** ستون `pulsar.dynamic_page.c_external_components` مشخص می‌کند هر کامپوننت ثبت‌شده در کجا و با چه تنظیماتی استفاده شود.

۴. **میزبان زمان اجرا (PULSAR Runtime Host):** Backend رکوردهای فعال Registry را برای صفحه پیدا می‌کند. میزبان Vue ماژول را بارگذاری می‌کند، Custom Element را ایجاد می‌کند، Context را در اختیار آن می‌گذارد و رویدادهای تعریف‌شده را منتقل می‌کند.

Registry مرجع معتبر هویت و محل اجرای کد است. Metadata صفحه فقط به `component_key` ارجاع می‌دهد و نباید نشانی دلخواه یک فایل اجرایی را تعیین کند.

### ۳.۱. مسیر اجرای کامپوننت در صفحه

برای کامپوننتی که در یک صفحه قرار می‌گیرد، جریان اجرا به این ترتیب است:

۱. کاربر صفحه پویا را باز می‌کند.

۲. Frontend درخواست Runtime را با `page_key` همان صفحه ارسال می‌کند.

۳. Backend کاربر را احراز هویت می‌کند و دسترسی فعال او به صفحه را در `pulsar.t_page_usracc` بررسی می‌کند.

۴. Backend اطلاعات Placementهای فعال صفحه را می‌خواند و هر Placement را به رکورد فعال متناظر در Registry متصل می‌کند.

۵. Frontend کامپوننت‌های `PAGE` را در محتوای صفحه و کامپوننت‌های `PANEL` را در میزبان Context Panel نمایش می‌دهد.

۶. میزبان، نشانی ماژول و اطلاعات SRI را بررسی می‌کند، ES Module را بارگذاری می‌کند و ثبت‌شدن Custom Element مورد انتظار را کنترل می‌کند.

۷. میزبان عنصر را ایجاد می‌کند، Attributes و Properties را اعمال می‌کند، اطلاعات `runtimeContext` و `pageContext` را در اختیار آن می‌گذارد و به رویدادهای تعریف‌شده گوش می‌دهد.

۸. هنگامی که Custom Element یک رویداد DOM ارسال می‌کند، میزبان آن را به‌صورت یک رویداد کامپوننت Vue منتشر می‌کند تا قابل مشاهده و استفاده در لایه یکپارچه‌سازی باشد.

داشبورد از Resolver احراز هویت‌شده `/dashboard-runtime` و Metadata صفحه `dashboard_page` استفاده می‌کند.

## ۴. ثبت کامپوننت خارجی

هر کامپوننت پیش از استقرار در یک صفحه باید در Registry ثبت شود.

جدول مربوطه:

`pulsar.external_component_registry`

فیلدهای اصلی:

| فیلد | مسئولیت |
|---|---|
| `component_key` | شناسه پایدار کامپوننت که Placementها به آن ارجاع می‌دهند |
| `tag_name` | نام Custom Element، مانند `sales-kpi-widget` |
| `module_url` | نشانی مجاز HTTPS یا مسیر Root-relative امن برای ES Module |
| `integrity` | هش SRI فایل ماژول |
| `c_state` | وضعیت رجیستری؛ فقط رکوردهای `active` در Runtime استفاده می‌شوند |
| `c_description` | توضیح قابل فهم درباره کامپوننت |

نمونه ثبت:

```sql
INSERT INTO pulsar.external_component_registry
    (component_key, tag_name, module_url, integrity, c_state, c_description)
VALUES
    (
        'SALES_KPI_WIDGET',
        'sales-kpi-widget',
        '/external-components/sales-kpi-widget.js',
        'sha384-REPLACE_WITH_REAL_BASE64_DIGEST',
        'active',
        'Sales KPI Web Component'
    )
ON CONFLICT (component_key) DO UPDATE
SET
    tag_name = EXCLUDED.tag_name,
    module_url = EXCLUDED.module_url,
    integrity = EXCLUDED.integrity,
    c_state = EXCLUDED.c_state,
    c_description = EXCLUDED.c_description;
```

مقادیر نمونه را با شناسه، Tag، نشانی و هش واقعی کامپوننت جایگزین کنید. هش باید از دقیقاً همان فایل JavaScriptای محاسبه شود که در محیط اجرا منتشر شده است.

### ۴.۱. قواعد نشانی ماژول

Runtime دو نوع نشانی را می‌پذیرد:

- نشانی HTTPS؛ یا
- مسیر Root-relative امن از همان Origin، مانند `/external-components/sales-kpi-widget.js`.

نشانی‌های ناامن مانند Protocol-relative، مسیرهای دارای Dot Traversal و مسیرهای Root-relative دارای Query String یا Fragment با قرارداد اعتبارسنجی URL پذیرفته نمی‌شوند. از HTTP استفاده نکنید.

### ۴.۲. تولید هش SRI

برای تولید هش SHA-384 در macOS:

```bash
openssl dgst -sha384 -binary path/to/component.js | openssl base64 -A
```

خروجی باید با پیشوند الگوریتم ذخیره شود:

```text
sha384-<BASE64_DIGEST>
```

هش باید دقیقاً با محتوای باینری فایل منتشرشده مطابقت داشته باشد. با هر تغییر در فایل ماژول، هش را دوباره تولید کنید. هش قدیمی مانع بارگذاری موفق ماژول خواهد شد.

## ۵. پیاده‌سازی Custom Element

ماژول باید هنگام ارزیابی ES Module و به‌صورت هم‌زمان (Synchronous)، عنصر سفارشی خود را ثبت کند. نام Tag باید دقیقاً با مقدار `tag_name` در Registry برابر باشد.

نمونه حداقلی:

```javascript
class SalesKpiWidget extends HTMLElement {
  connectedCallback() {
    this.render()
  }

  set runtimeContext(value) {
    this._runtimeContext = value
    this.render()
  }

  set pageContext(value) {
    this._pageContext = value
    this.render()
  }

  set period(value) {
    this._period = value
    this.render()
  }

  render() {
    this.textContent = `Period: ${this._period || 'month'}`
  }
}

if (!customElements.get('sales-kpi-widget')) {
  customElements.define('sales-kpi-widget', SalesKpiWidget)
}
```

این نمونه عمداً ساده است. کامپوننت عملیاتی باید چرخه عمر Render، دسترس‌پذیری، رفتار Responsive، پاک‌سازی منابع و State داخلی خود را مدیریت کند. استفاده از Shadow DOM می‌تواند CSS داخلی را از میزبان جدا کند، اما مرز امنیتی ایجاد نمی‌کند.

### ۵.۱. قرارداد ورودی کامپوننت

میزبان مقادیر را از طریق JavaScript Property در اختیار عنصر قرار می‌دهد:

- هر ورودی در `properties` که نام آن با الگوی شناسه مجاز میزبان سازگار باشد، به‌عنوان Property به عنصر اختصاص داده می‌شود.
- مقدار `runtimeContext` یک کپی سطحی از Runtime Context دریافتی میزبان پالسار است.
- مقدار `pageContext` در وضعیت فعلی شامل این فیلدها است:
  - `pageKey`: کلید صفحه مربوط به Placement.
  - `placement`: محل استقرار، مانند `PANEL`.

فرض نکنید که تمام اطلاعات رکورد انتخاب‌شده یا داده‌های کسب‌وکار به‌صورت خودکار در `runtimeContext` وجود دارند. فقط از فیلدهایی استفاده کنید که میزبان واقعاً فراهم می‌کند و دسترسی به آن‌ها مجاز است.

### ۵.۲. رویدادهای سفارشی DOM

کامپوننت می‌تواند یک رویداد تعریف‌شده را ارسال کند:

```javascript
this.dispatchEvent(new CustomEvent('refresh-requested', {
  bubbles: true,
  composed: true,
  detail: {
    reason: 'user-action'
  }
}))
```

نام رویداد باید در آرایه `events` مربوط به Placement ثبت شده باشد. میزبان رویداد را با ساختار زیر به‌صورت یک Vue Component Event منتشر می‌کند:

```javascript
{
  componentKey: 'SALES_KPI_WIDGET',
  eventName: 'refresh-requested',
  detail: {
    reason: 'user-action'
  }
}
```

در وضعیت فعلی، رویدادها یک سیگنال قابل مشاهده برای یکپارچه‌سازی و عیب‌یابی هستند. آن‌ها به‌طور خودکار SQL اجرا نمی‌کنند، Function دارای دسترسی ویژه را فراخوانی نمی‌کنند، مجوزها را دور نمی‌زنند و دسترسی به داده ایجاد نمی‌کنند. هر پل ارتباطی آینده برای اجرای عملیات باید به‌عنوان یک قرارداد API مستقل و دارای کنترل مجوز پیاده‌سازی شود.

## ۶. تعریف محل استقرار (Placement)

اطلاعات Placement در ستون JSONB زیر نگهداری می‌شود:

`pulsar.dynamic_page.c_external_components`

هر Placement به یک `component_key` ثبت‌شده در Registry ارجاع می‌دهد.

نمونه تعریف کامپوننت در Context Panel:

```sql
UPDATE pulsar.dynamic_page
SET c_external_components = COALESCE(c_external_components, '[]'::jsonb)
    || jsonb_build_array(
        jsonb_build_object(
            'component_key', 'SALES_KPI_WIDGET',
            'placement', 'PANEL',
            'slot', 'sales-kpi-panel',
            'ordering_index', 20,
            'enabled', true,
            'attributes', jsonb_build_object(
                'aria-label', 'Sales KPI'
            ),
            'properties', jsonb_build_object(
                'period', 'month'
            ),
            'events', jsonb_build_array('refresh-requested'),
            'min_height', '180px'
        )
    )
WHERE page_key = 'page_sales_dashboard';
```

این نمونه صرفاً برای توضیح روش افزودن Placement است. پیش از اجرا بررسی کنید که Placement مشابه با همان کامپوننت و Slot از قبل وجود نداشته باشد. در اسکریپت‌های قابل اجرای مجدد، فقط Placement موردنظر را حذف یا جایگزین کنید و سایر ورودی‌ها را حفظ کنید. اگر Placementهای دیگری وجود دارند، کل آرایه JSON را بدون بررسی بازنویسی نکنید.

### ۶.۱. فیلدهای Placement

| فیلد | الزامی | توضیح |
|---|---:|---|
| `component_key` | بله | شناسه کامپوننت ثبت‌شده |
| `placement` | بله | یکی از مقادیر `PAGE`، `PANEL` یا `DASHBOARD` |
| `slot` | پیشنهادی | شناسه پایدار محل استقرار |
| `ordering_index` | خیر | ترتیب نمایش؛ مقدار پیش‌فرض 1000 |
| `enabled` | خیر | فعال یا غیرفعال بودن Placement؛ پیش‌فرض true |
| `attributes` | خیر | ویژگی‌های ساده HTML |
| `properties` | خیر | JavaScript Propertyهایی که به عنصر اختصاص داده می‌شوند |
| `events` | خیر | رویدادهای سفارشی DOM که میزبان به آن‌ها گوش می‌دهد |
| `height` | خیر | ارتفاع اختیاری میزبان |
| `min_height` | خیر | حداقل ارتفاع اختیاری میزبان |

برای نمایش در داشبورد از رکورد `dashboard_page` و مقدار `DASHBOARD` استفاده کنید. برای محتوای اصلی صفحه مقدار `PAGE` و برای Context Panel همان صفحه مقدار `PANEL` را تنظیم کنید.

## ۷. استفاده در Context Panel

برای نمایش یک کامپوننت در Context Panel صفحه:

۱. ماژول را در `pulsar.external_component_registry` ثبت کنید.

۲. یک Placement فعال با مقدار `placement = 'PANEL'` در `c_external_components` صفحه هدف قرار دهید.

۳. معتبر بودن `page_key` صفحه و داشتن مجوز مشاهده صفحه توسط کاربر را بررسی کنید.

۴. صفحه را باز کنید و Context Panel را باز یا Pin کنید.

۵. بررسی کنید کامپوننت در زیر آیتم‌های Cartable Panel نمایش داده شود.

۶. تعامل آزمایشی کامپوننت را اجرا کنید و رویداد منتقل‌شده را در Console مرورگر بررسی کنید.

وجود یک رکورد انتخاب‌شده در Grid برای نمایش خود کامپوننت در Context Panel الزامی نیست. البته این موضوع به معنی دسترسی کامپوننت به رکورد انتخاب‌شده نیست؛ چنین داده‌ای باید از طریق یک قرارداد Context مجاز و صریح در اختیار آن قرار گیرد.

### ۷.۱. آزمون تأییدشده پالسار

فایل اسکریپت آزمون در مخزن:

`SQL/seed_external_component_smoke_test.sql`

این اسکریپت کامپوننت `PULSAR_HELLO_CARD` را ثبت می‌کند، Placement قبلی همین کامپوننت را از داشبورد حذف می‌کند و آن را در Context Panel صفحه زیر قرار می‌دهد:

`page_t_cln_project_grid`

پس از اجرای اسکریپت، صفحه معرفی پروژه و Context Panel آن را باز کنید. کلیک روی دکمه کارت، رویداد `pulsar-action` را ارسال می‌کند. میزبان رویداد را با پیشوند زیر در Console ثبت می‌کند:

```text
ContextPanel: external component event
```

این اسکریپت سایر Placementهای نامرتبط را حفظ می‌کند. فایل مذکور یک Fixture برای آزمون است و نباید به‌عنوان الگوی استقرار کامپوننت عملیاتی در Production تلقی شود.

## ۸. مرزهای امنیتی و مجوزدهی

رعایت مرزهای زیر الزامی است:

- **فقط کد مورد اعتماد:** Web Component در Origin مرورگر پالسار اجرا می‌شود. این محیط Sandbox نیست و کد به قابلیت‌های مرورگر که در اختیار کد Same-origin قرار دارند دسترسی دارد.
- **کنترل منبع اجرایی از طریق Registry:** Metadata صفحه به Registry Key ارجاع می‌دهد و نباید برای تزریق URL دلخواه ماژول استفاده شود.
- **SRI:** میزبان وجود مقدار Integrity را الزامی می‌داند و ماژول را با Subresource Integrity بارگذاری می‌کند.
- **Runtime احراز هویت‌شده صفحه:** پیش از بازگرداندن Metadata، Backend هویت کاربر و دسترسی فعال او به صفحه را در `pulsar.t_page_usracc` بررسی می‌کند.
- **عدم انتقال خودکار مجوز:** Placement هیچ مجوزی برای صفحه، داده یا Function ایجاد نمی‌کند. هر API محافظت‌شده باید مجوز را مستقلاً در Backend بررسی کند.
- **نبود پل اجرای ضمنی:** رویدادهای DOM صرفاً اعلان هستند و مجوز یا دستور دارای دسترسی ویژه محسوب نمی‌شوند.
- **عدم ذخیره اطلاعات محرمانه در Metadata:** اعتبارنامه، Token خصوصی یا تنظیمات حساس سمت سرور را در Attributes یا Properties قرار ندهید.
- **بازبینی تغییرات Deployment:** تغییر URL، Integrity، Tag یا وضعیت Registry باید مانند تغییر در کد اجرایی بررسی و کنترل شود.

اگر اجرای کد غیرقابل اعتماد به یک مرز ایزوله واقعی نیاز دارد، باید به‌جای این Custom Element هم‌مبدأ، یک راهکار مستقل مبتنی بر iframe ایزوله و دارای Sandbox طراحی شود.

## ۹. عیب‌یابی

| نشانه | محل بررسی |
|---|---|
| کامپوننت نمایش داده نمی‌شود | page_key، مقدار Placement، enabled، کلید Registry و وضعیت نمایش Context Panel را بررسی کنید. |
| Runtime صفحه خطای 403 می‌دهد | دسترسی کاربر احراز هویت‌شده به صفحه را در `t_page_usracc` بررسی کنید. |
| Runtime صفحه خطای 404 می‌دهد | بررسی کنید صفحه دارای کامپوننت استاندارد یا حداقل یک Placement خارجی معتبر و فعال باشد. |
| خطای بارگذاری یا Integrity | مجاز بودن URL، دسترس‌پذیری فایل و تطابق SRI با فایل منتشرشده را بررسی کنید. |
| خطای ثبت Custom Element | اجرای هم‌زمان `customElements.define()` و تطابق دقیق Tag با Registry را بررسی کنید. |
| Properties دریافت نمی‌شوند | نام و مقدار Propertyها در Metadata و Setter/Property متناظر در Custom Element را بررسی کنید. |
| رویداد منتقل نمی‌شود | نام رویداد در آرایه `events` و تنظیمات `bubbles` و `composed` را بررسی کنید. |
| رویداد دریافت می‌شود اما عملیات Backend اجرا نمی‌شود | این رفتار مورد انتظار است؛ انتقال رویداد به‌تنهایی عملیات دارای مجوز را فراخوانی نمی‌کند. |

برای تشخیص محل اشکال از Console مرورگر و Network Panel استفاده کنید تا خطای حل Metadata، بارگذاری ماژول، ثبت عنصر و انتقال رویداد از یکدیگر تفکیک شوند. پیش از تغییر تنظیمات، متن دقیق خطا و `page_key` را ثبت کنید.

## ۱۰. چرخه عملیاتی کامپوننت

چرخه پیشنهادی و قابل تکرار:

۱. Custom Element مستقل را توسعه دهید و کد آن را بازبینی کنید.

۲. فایل JavaScript را با نسخه مشخص یا نشانی غیرقابل تغییر منتشر کنید.

۳. هش SRI را از فایل منتشرشده محاسبه کنید.

۴. رکورد مورد اعتماد کامپوننت را در Registry ثبت یا به‌روزرسانی کنید.

۵. Placement را در صفحه موردنظر تعریف کنید.

۶. دسترسی کاربر به صفحه و قابل مشاهده بودن Placement را بررسی کنید.

۷. نمایش، Properties، Context، رویدادها و رفتار خطا را آزمایش کنید.

۸. مستندات و سابقه Deployment را به‌روزرسانی کنید.

۹. برای بازنشسته‌کردن کامپوننت، ابتدا Placementهای آن را غیرفعال کنید و پس از اطمینان از نبود Placement فعال، Registry را غیرفعال کنید.

هنگام تغییر محتوای ماژول، هش SRI متناظر را نیز منتشر کنید. فایل منتشرشده را بدون تغییر Integrity جایگزین نکنید.

## ۱۱. محدودیت‌ها و توسعه‌های آینده

پیاده‌سازی فعلی امکانات زیر را فراهم نمی‌کند:

- محیط Sandbox برای JavaScript خارجی.
- دسترسی خودکار به رکورد انتخاب‌شده Grid یا داده‌های دلخواه کسب‌وکار.
- پل مجاز برای تبدیل رویداد به عملیات دارای دسترسی ویژه در Backend.
- Marketplace کامپوننت‌ها و مدیریت نسخه خودکار.
- مدیریت خودکار نسخه و ایزوله‌سازی وابستگی ماژول‌ها.

موارد بالا قابلیت‌های آینده هستند و نباید به‌عنوان رفتار پیاده‌سازی‌شده تلقی شوند. هر توسعه بعدی باید مرز اعتماد Registry، مجوزدهی صریح، استقرار مبتنی بر Metadata و مسئولیت‌های موجود پالسار را حفظ کند.

## ۱۲. واژه‌نامه انگلیسی ـ فارسی

| اصطلاح انگلیسی | معادل فارسی |
|---|---|
| Web Component | کامپوننت وب |
| Custom Element | عنصر سفارشی |
| External Component | کامپوننت خارجی |
| Component Registry | رجیستری کامپوننت |
| Placement | محل استقرار |
| Context Panel | پنل زمینه |
| Runtime | محیط اجرا |
| Runtime Context | زمینه زمان اجرا |
| Page Context | زمینه صفحه |
| ES Module | ماژول ES |
| Subresource Integrity (SRI) | یکپارچگی منبع فرعی |
| Custom DOM Event | رویداد سفارشی DOM |
| Same-origin | هم‌مبدأ |
| Trust Boundary | مرز اعتماد |
| Authorization | مجوزدهی |
| Smoke Test | آزمون اولیه عملیاتی |

## ۱۳. فایل‌های مرتبط در مخزن

- `SQL/pulsar.external_component_runtime.sql` — مهاجرت دیتابیس و ایجاد Registry.
- `SQL/seed_external_component_smoke_test.sql` — تنظیمات آزمون تأییدشده Context Panel.
- `backend/core/page_runtime.py` — حل Runtime صفحه و داشبورد با احراز هویت.
- `frontend/src/components/common/ExternalWebComponent.vue` — میزبان عمومی Custom Element.
- `frontend/src/components/panels/context_panel.vue` — میزبان Placement از نوع PANEL.
- `frontend/src/components/pages/dynamic_page.vue` — یکپارچه‌سازی صفحه پویا.
- `frontend/src/components/pages/generic_page.vue` — یکپارچه‌سازی Context Panel.
- `frontend/src/pages/dashboard_page.vue` — یکپارچه‌سازی داشبورد.
- `backend/external_components/routes.py` — API احراز هویت‌شده مدیریت Placement.
- `frontend/src/pages/external_component_manager_page.vue` — رابط مدیریت Metadata-driven محل استقرار.
- `frontend/src/router/index.js` — مسیر احراز هویت‌شده صفحه مدیریت.
- `docs/04-IMPLEMENTATION/EXTERNAL-WEB-COMPONENT-RUNTIME.md` — جزئیات پیاده‌سازی Runtime.

---

**وضعیت مستندات:** آزمون Context Panel که در این سند شرح داده شده، در تاریخ 2026-12-10 در محیط کاربر با موفقیت اجرا شده است. این تأیید به معنی تأیید یکسان سایر یکپارچه‌سازی‌ها یا قابلیت‌های آینده نیست.


## ۱۴. مدیریت Placement از طریق رابط کاربری PULSAR

برای تغییر محل نمایش کامپاننت‌ها، به‌جای ویرایش مستقیم JSONB از صفحه مدیریت کامپاننت‌های خارجی استفاده کنید:

۱. پس از ورود به PULSAR مسیر `/external-components` را باز کنید.

۲. صفحه مقصد را انتخاب کنید. رکورد `dashboard_page` نماینده داشبورد فضای کاری است.

۳. گزینه افزودن Placement را انتخاب کنید یا یکی از Placementهای موجود را ویرایش کنید.

۴. یک کامپاننت فعال از Registry انتخاب کرده و نوع محل نمایش را تعیین کنید:

- `PAGE`: محتوای اصلی صفحه پویا.
- `PANEL`: پنل زمینه (Context Panel).
- `DASHBOARD`: داشبورد؛ فقط برای رکورد `dashboard_page`.

۵. شناسه Slot، ترتیب نمایش، وضعیت فعال بودن، Attributes، Properties، رویدادها و ارتفاع اختیاری را تنظیم کنید.

۶. ذخیره کنید. Backend پیش از تغییر Metadata، تنظیمات را اعتبارسنجی می‌کند.

این ابزار امکان افزودن، ویرایش، فعال/غیرفعال‌کردن و حذف Placement را فراهم می‌کند. ثبت ماژول JavaScript، تغییر Module URL یا SRI، نام Custom Element و فعال‌سازی Registry همچنان عملیات کنترل‌شده Deployment هستند و از این صفحه انجام نمی‌شوند.

### ۱۴.۱. کنترل دسترسی

مهاجرت SQL صفحه داخلی `page_external_component_manager` را با نوع صفحه `S` در Metadata ثبت می‌کند؛ بنابراین این صفحه در فهرست عادی صفحات پویا (`O` و `RG`) نمایش داده نمی‌شود. میانبر مدیریت در Dashboard فقط برای کاربرانی نمایش داده می‌شود که مجوز ویرایش این صفحه را دارند.

برای مدیران موردنظر، از طریق سازوکار فعلی مدیریت دسترسی صفحات در PULSAR مجوز فعال تعریف کنید:

- مجوز مشاهده (`c_page_view`) برای بازکردن صفحه و خواندن تنظیمات لازم است.
- مجوز ویرایش (`c_page_update`) برای ذخیره تغییرات لازم است.

Backend این مجوزها را مستقلاً بررسی می‌کند. احراز هویت به‌تنهایی مجوز مدیریت ایجاد نمی‌کند.

### ۱۴.۲. جلوگیری از بازنویسی تغییرات هم‌زمان

مدیر Placement هنگام خواندن تنظیمات یک Revision Hash دریافت می‌کند. اگر مدیر دیگری پس از بارگذاری صفحه همان تنظیمات را تغییر دهد، ذخیره با خطای HTTP 409 رد می‌شود. در این حالت صفحه مقصد را دوباره بارگذاری کنید و تغییر موردنظر را مجدداً اعمال کنید؛ از Revision قدیمی استفاده نکنید.

### ۱۴.۳. اعتبارسنجی Placement

Backend کلیدهای ناشناخته یا غیرفعال Registry، مقادیر نامعتبر Placement، هویت تکراری Component/Placement/Slot، ترتیب نامعتبر، ساختار غیر Object برای Attributes یا Properties و نامعتبر بودن نام رویدادها را رد می‌کند.

مقدار `DASHBOARD` فقط برای `dashboard_page` پذیرفته می‌شود و این صفحه فقط Placement از نوع `DASHBOARD` می‌پذیرد.

## ۱۵. وضعیت پیاده‌سازی

API مدیریت Placement، مسیر احراز هویت‌شده Frontend، رابط ویرایش، رکورد Metadata صفحه مدیریت و مستندات مربوطه در مخزن پیاده‌سازی شده‌اند. آزمون قبلی Context Panel همچنان تأییدشده است؛ اما گردش‌کار جدید Manager تا زمان اجرای SQL به‌روزشده، تخصیص مجوزهای صفحه مدیریت و آزمون End-to-End در محیط محلی، تأییدشده محسوب نمی‌شود.
