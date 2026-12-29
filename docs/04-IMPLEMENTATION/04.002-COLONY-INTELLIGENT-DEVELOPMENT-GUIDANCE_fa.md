# مسیر اجرای راهنمای Colony

- **وضعیت:** محیط اختصاصی Colony بازنشسته شده است.
- **روش فعلی:** اجرای مستقیم `pulsar.fn_colony_guidance` از ورودی ثبت‌شده‌ی آن در Context Panel مربوط به Cartable.

## تصمیم معماری

دکمه‌ی اختصاصی Colony Development Guidance و پنجره‌ی Workspace حذف شدند. این دو مسیر، ورودی استاندارد Panel Function را تکرار می‌کردند و بدون ایجاد ارزش کافی، مسیر جداگانه‌ای برای دسترسی و اجرا به وجود آورده بودند.

از این پس Context Panel تنها نقطه ورود رابط کاربری برای این فانکشن است:

1. فانکشن به‌عنوان یک Panel Function استاندارد برای Cartable مربوطه ثبت می‌شود.
2. نمایش آن در Context Panel بر اساس Metadata ثبت و مجوزهای موجود پنل انجام می‌شود.
3. انتخاب فانکشن از جریان استاندارد `/functions/prepare`، `/functions/metadata` و `/functions/execute` استفاده می‌کند.
4. Binding پارامترها، مجوز اجرا و تنظیمات خروجی تحت کنترل زیرساخت استاندارد Panel Function باقی می‌مانند.
5. نمایشگر خروجی و Pali Analyst پیکربندی‌شده، بخشی از تجربه عمومی نمایش نتیجه فانکشن هستند و در Workspace اختصاصی Colony پیاده‌سازی نمی‌شوند.

## مرز توسعه

قواعد Methodology، تحلیل، گزینه‌های توسعه، پیشنهادها و ارزیابی شواهد Colony باید در تابع دیتابیسی `pulsar.fn_colony_guidance` و Metadata مرتبط با آن توسعه یابند. Frontend باید یک مصرف‌کننده عمومی Panel Function باقی بماند و منطق تصمیم‌گیری اختصاصی Colony در آن قرار نگیرد.

## وضعیت تأیید

- کامپوننت Workspace و دکمه اختصاصی آن از Frontend حذف شده‌اند.
- تابع Colony دیگر توسط منطق اختصاصی Context Panel پنهان یا به مسیر دیگری هدایت نمی‌شود.
- اجرای Build فرانت‌اند، تست مرورگر و تأیید End-to-End باید در محیط PULSAR انجام شوند.


## منابع و مراجع
- Agile Manifesto: https://agilemanifesto.org/
- PostgreSQL Functions: https://www.postgresql.org/docs/current/sql-createfunction.html
