# راهنمای پیکربندی Panel Function

**نسخه مرجع:** [Panel Function Configuration Guide](../../../04-IMPLEMENTATION/PANEL-FUNCTION-USER-GUIDE.md)

این راهنما ثبت، مجوزدهی، Binding پارامترها و اجرای PostgreSQL Function از Cartable Panel را توضیح می‌دهد.

## ۱. پیش‌نیازهای Runtime
برای اجرای Panel Function همه موارد زیر لازم‌اند:
- Function ثبت‌شده در pulsar.t_function_definition؛
- ورودی فعال از نوع FUNCTION در pulsar.t_cartable_panel؛
- Grant فعال کاربر در pulsar.t_function_usracc؛
- دسترسی مشاهده صفحه میزبان در pulsar.t_page_usracc؛
- Binding فعال برای هر پارامتر ورودی الزامی؛
- حداقل یک Output Configuration فعال در pulsar.t_function_output_config.

مقدار c_panel_key باید دقیقاً با function_name ثبت‌شده برابر باشد.

## ۲. ثبت Function
1. Function را در Schema مقصد ایجاد و آزمایش کنید.
2. Source دقیق، Schema، Call Template، توضیح و مستندات را در Registry ثبت کنید.
3. از نصب Trigger همگام‌سازی Metadata و تولید parameter_definition اطمینان حاصل کنید.
4. فقط پس از اعتبارسنجی، state را ACTIVE و is_active را TRUE کنید.

قرارداد پارامتر باید حداقل name، type، mode و required را داشته باشد و با امضای واقعی PostgreSQL تطبیق کند. نام یا نوع پارامتر را حدس نزنید. Registry فعلی Function را با function_name شناسایی می‌کند؛ از Overload یا نام تکراری بین Schemaها استفاده نکنید.

## ۳. افزودن به Cartable
در pulsar.t_cartable_panel ردیفی با مشخصات زیر ایجاد یا تنظیم کنید:
- c_cartable_key: کلید صفحه/Cartable میزبان؛
- c_panel_key: نام دقیق Function ثبت‌شده؛
- c_panel_type: FUNCTION؛
- c_panel_state: active.

Panel باید به Cartableای تعلق داشته باشد که Grid Context فراخوانی Function را فراهم می‌کند.

## ۴. اعطای دسترسی
برای هر کاربر مجاز:
- رکورد فعال pulsar.t_function_usracc ایجاد شود.
- c_func_renderer برابر TRUE باشد.
- بازه c_func_acc_start و c_func_acc_end معتبر و صریح باشد.
- دسترسی مشاهده فعال صفحه میزبان در t_page_usracc نیز وجود داشته باشد.

به Default زمان پایان طولانی‌مدت تکیه نکنید. Backend دسترسی را هم هنگام دریافت Metadata و هم هنگام اجرا دوباره بررسی می‌کند؛ مخفی‌کردن Panel در UI کنترل امنیتی نیست.

## ۵. Binding پارامتر
Migration مربوط به pulsar.t_cartable_panel_function_parameter باید نصب شده باشد. هر ردیف، یک پارامتر دقیق Function را به یک Source برای یک Cartable Panel متصل می‌کند. Sourceهای مستندشده شامل رکورد انتخاب‌شده و رکورد والد هستند؛ مسیر Source باید با نام فیلد واقعی و Context سازگار باشد. برای هر پارامتر ورودی الزامی دقیقاً یک Binding فعال لازم است.

## ۶. خروجی و اجرا
Output Configuration فعال باید متناسب با قرارداد بازگشت Function وجود داشته باشد. خروجی را از طریق Renderer ثبت‌شده نمایش دهید. قبل از فعال‌سازی، امضا، پارامترها، Bindingها، دسترسی‌ها و قرارداد خروجی را جداگانه بررسی کنید.

## منابع و مراجع
- PostgreSQL Functions: https://www.postgresql.org/docs/current/sql-createfunction.html
- PostgreSQL JSON: https://www.postgresql.org/docs/current/datatype-json.html
- OWASP ASVS: https://asvs.owasp.org/
