# طراحی Binding پارامتر Panel Function

**وضعیت:** پیاده‌سازی اولیه Commit شده؛ اعتبارسنجی یکپارچه با دیتابیس هدف باقی است.  
**نسخه مرجع:** [Panel Function Parameter Binding — Architecture Audit](../../../04-IMPLEMENTATION/PANEL-FUNCTION-PARAMETER-BINDING-DESIGN.md)

## ۱. تصمیم معماری
مدل موجود Function و Cartable Metadata باید گسترش یابد؛ Registry موازی Function ساخته نشود.

مسئولیت‌ها:
1. t_function_definition: هویت Canonical تابع، امضای PostgreSQL، قرارداد پارامتر، Lifecycle و Metadata بازگشت.
2. t_cartable_panel: محل قرارگیری Function در Cartable.
3. t_function_usracc: مجوز کاربر برای نمایش/استفاده از Function.
4. t_cartable_panel_function_parameter: رابطه پیشنهادی برای اتصال هر پارامتر ورودی به Source مقدار در همان Cartable Panel.

قرارداد Function در سطح خود Function عمومی است؛ Binding به Context یک Panel مشخص وابسته است.

## ۲. Registry موجود
t_function_definition شامل function_name به‌عنوان Primary Key، schema_name، source_code، call_template، parameter_definition از نوع JSONB، return_type، output_definition، state، version و is_active است.

Trigger پس از INSERT یا UPDATE منبع، Metadata پارامتر را همگام می‌کند.

## ۳. محدودیت‌های هویت تابع
- Primary Key فعلی فقط function_name است.
- دو Function هم‌نام در Schemaهای متفاوت پشتیبانی نمی‌شوند.
- Overloadهای دارای Signature متفاوت با نام یکسان پشتیبانی نمی‌شوند.
- Output Configuration نیز Function را فقط با function_name ارجاع می‌دهد.
- Executor فعلی بر اساس function_name انتخاب می‌کند و Schema یا Signature را برای رفع ابهام در نظر نمی‌گیرد.

بنابراین Registry فعلی را به‌عنوان یک هویت ثبت‌شده برای هر نام Function در نظر بگیرید. پشتیبانی از Overload یا چند Schema نیازمند طراحی و Migration مستقل است.

## ۴. قرارداد Binding
Binding به Cartable Panel مشخص تعلق دارد، نه به تعریف عمومی Function. هر پارامتر باید به یک Source معتبر در Context همان Panel متصل شود. Source باید صریح، نوع‌سازگار و قابل ردیابی باشد؛ حدس‌زدن نام فیلد یا کپی خودکار مقادیر هم‌نام مجاز نیست.

## ۵. پیامدهای طراحی
- یک Registry و یک منبع حقیقت برای قرارداد Function حفظ می‌شود.
- Bindingهای یک Function می‌توانند در Cartableهای مختلف متفاوت باشند.
- مجوز Function، دسترسی صفحه میزبان و Binding پارامتر سه کنترل مستقل‌اند.
- تغییر قرارداد Function باید با Bindingهای موجود بررسی شود.
- اجرا فقط پس از اعتبارسنجی قرارداد، دسترسی و Binding انجام می‌شود.

## منابع و مراجع
- PostgreSQL Function Identity and Overloading: https://www.postgresql.org/docs/current/sql-createfunction.html
- PostgreSQL JSONB: https://www.postgresql.org/docs/current/datatype-json.html
- ISO/IEC/IEEE 42010:2022: https://www.iso.org/standard/74393.html
