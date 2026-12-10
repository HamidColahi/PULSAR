# محیط یکپارچه توسعه Colony

- **وضعیت:** پیاده‌سازی رابط کاربری انجام شده؛ تأیید اجرایی محلی باقی مانده است.
- **دامنه:** یک نقطه ورود مجاز برای راهنمای توسعه Colony، اجرای راهنمای Product Backlog و امکانات تحلیلی Pali Analyst.

## تجربه کاربری

آیکن Colony در نوار بالای صفحه، یک پنجره‌ی تمام‌صفحه با دو بخش باز می‌کند:

### ۱. Development Guidance
- دریافت راهنمای فعلی پروژه، PB یا SB از API موجود.
- نمایش ارزیابی، خلاصه Backlog، هشدارها و اقدامات پیشنهادی.
- امکان انتخاب PB و بازخوانی راهنمای همان PB.
- حفظ رفتار فعلی تأیید صریح و اجرای Actionهای Colony.

### ۲. PB Analysis & Pali
- اجرای فانکشن ثبت‌شده‌ی `pulsar.fn_colony_guidance` برای PB انتخاب‌شده.
- استفاده از جریان استاندارد `/functions/prepare`، `/functions/metadata` و `/functions/execute`.
- نمایش خروجی پیکربندی‌شده با `FunctionResultViewer`.
- کنترل Pali Analyst همچنان بر اساس Metadata خروجی (شناسه Avatar Manager و Output Configuration) فعال می‌شود؛ قابلیت Pali در Workspace به‌صورت Hardcode پیاده‌سازی نشده است.
- اگر Metadata فانکشن پارامتر ورودی کاربر تعریف کرده باشد، فیلدهای آن در همین Workspace نمایش داده می‌شوند و با Handler استاندارد Panel Function ارسال می‌شوند.

## Context و مسیر اجرا

- Context از صفحه Colony، رکورد انتخاب‌شده در Grid، رکورد ناوبری، Runtime Context و Parent Record Context استخراج می‌شود.
- انتخاب PB در بخش راهنما، شناسه PB انتخاب‌شده را به Context اجرای فانکشن منتقل می‌کند.
- برای کاربرانی که مجوز مؤثر `COLONY.GUIDANCE.VIEW` دارند، گزینه‌ی تکراری `pulsar.fn_colony_guidance` از Context Panel پنهان می‌شود؛ زیرا آیکن Workspace نقطه ورود یکپارچه است. اگر این فانکشن از وضعیت قدیمی پنل فراخوانی شود، به بخش **PB Analysis & Pali** هدایت خواهد شد. کاربرانی که مجوز اجرای Panel Function را دارند ولی مجوز Workspace را ندارند، همچنان پنجره‌ی عمومی Panel Function را دریافت می‌کنند.
- سایر Panel Functionها همچنان از پنجره‌ی عمومی قبلی استفاده می‌کنند.
- نام فانکشن و Cartable Key از Metadata واقعی و مجاز Context Panel دریافت می‌شوند؛ Workspace نام فانکشن را Hardcode نمی‌کند و Cartable را حدس نمی‌زند.
- اگر برای Cartable جاری ثبت مجاز Panel Function دریافت نشود، اجرای فانکشن غیرفعال می‌شود و پیام توضیحی نمایش داده می‌شود؛ درخواست غیرمجاز ارسال نخواهد شد.
- اگر Metadata خروجی شامل Avatar Manager ID و Output Configuration ID معتبر باشد، Pali Analyst به‌صورت خودکار در Workspace باز می‌شود.

## امنیت

- آیکن Workspace فقط در صفحات Colony، با مجوز مؤثر `COLONY.GUIDANCE.VIEW` و Context معتبر پروژه نمایش داده می‌شود.
- کنترل دسترسی APIهای Colony همچنان مرجع نهایی است.
- کنترل دسترسی و اعتبارسنجی پارامترهای Panel Function در Backend انجام می‌شود؛ Workspace مسیر اجرای ثبت‌شده را دور نمی‌زند.

## استقرار

پس از دریافت تغییرات Git، فایل ترجمه را اجرا کنید:

```bash
psql -d <database> -f SQL/colony_development_workspace_translations.sql
```

این Migration تکرارپذیر است و ترجمه‌های فارسی و انگلیسی را Upsert می‌کند.

## وضعیت تأیید

- تغییرات منبع در GitHub ثبت شده‌اند.
- Build فرانت‌اند، تست مرورگر، اجرای Backend یا اجرای Migration توسط دستیار انجام نشده است.
- تأیید End-to-End در محیط PULSAR کاربر باقی مانده است.
