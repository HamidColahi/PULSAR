# Runtime کامپوننت‌های وب خارجی

**نسخه مرجع:** [External Web Component Runtime](../../../04-IMPLEMENTATION/EXTERNAL-WEB-COMPONENT-RUNTIME.md)

## هدف
PULSAR می‌تواند کامپوننت‌های مستقل مرورگر را بدون افزودن Vue Component یا شرط اختصاصی صفحه در Frontend میزبانی کند. قرارداد اتصال بر پایه استاندارد Web Components / Custom Elements مرورگر است.

سه مقدار Placement پشتیبانی می‌شوند:
- PAGE: محتوای Dynamic Page
- PANEL: Context Panel صفحه
- DASHBOARD: داشبورد فضای کاری کاربر احراز هویت‌شده

## مرز اعتماد
تعریف صفحه اجازه ارائه URL اجرایی دلخواه را ندارد. هر کامپوننت ابتدا باید در pulsar.external_component_registry ثبت شود. Runtime، Metadata صفحه را به رکورد فعال Registry متصل می‌کند و Tag Name، Module URL تأییدشده و SRI Hash را برمی‌گرداند.

URL ماژول باید HTTPS یا مسیر Root-relative امن در همان Origin باشد. مسیرهای دارای Protocol-relative، Dot Traversal، Query String یا Fragment پذیرفته نمی‌شوند. ماژول به‌صورت ES Module همراه Subresource Integrity بارگذاری می‌شود و باید Custom Element را به‌صورت هم‌زمان با customElements.define ثبت کند.

Registry هویت و محل اجرای کد را تعیین می‌کند؛ بنابراین تغییر آن باید مانند Deployment کد بازبینی شود. ماژول شخص ثالث غیرقابل اعتماد را ثبت نکنید.

## ثبت و Placement
1. ماژول را در Registry ثبت کنید؛ Tag، URL و Digest واقعی SRI لازم‌اند.
2. Placement را در pulsar.dynamic_page.c_external_components تعریف کنید.
3. Placement فقط به component_key اشاره می‌کند، نه URL اجرایی دلخواه.
4. Placement شامل نوع، Slot، ترتیب، وضعیت، Attributes، Properties، Events و ابعاد اختیاری است.
5. Runtime فقط Registry فعال و معتبر را Resolve می‌کند.

## امنیت
SRI یکپارچگی فایل بارگذاری‌شده را بررسی می‌کند اما Sandbox اجرای کد نیست. Web Component خارجی در محیط مرورگر میزبان اجرا می‌شود؛ از این قابلیت به‌عنوان محیط ایزوله برای کد غیرقابل اعتماد استفاده نکنید. برای عملیات حساس Backend باید از APIهای احراز هویت‌شده و مجوزدهی‌شده استفاده شود.

## منابع و مراجع
- W3C Web Components: https://www.w3.org/TR/2016/WD-custom-elements-20160609/
- MDN Custom Elements: https://developer.mozilla.org/en-US/docs/Web/API/Web_components/Using_custom_elements
- MDN Subresource Integrity: https://developer.mozilla.org/en-US/docs/Web/Security/Subresource_Integrity
