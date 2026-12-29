# تصویر چهره آواتار Pali

**نسخه مرجع:** [Pali Avatar Portrait](../../../04-IMPLEMENTATION/PALI-AVATAR-PORTRAIT.md)

## هدف
استفاده از تصویر پرتره تأییدشده برای آواتار دیجیتال Pali، در حالی که انتخاب Presentation و پیکربندی تصویر همچنان Metadata-Driven باقی می‌ماند.

## رفتار Runtime
- Presentation پیش‌فرض فعال از طریق Mapping موجود AI Avatar Definition انتخاب می‌شود.
- فیلد Metadata به نام visual.image_url نشانی تصویر پرتره را فراهم می‌کند.
- AIAvatarPanel.vue تصویر را در Avatar سربرگ پنل و تصویر خوشامدگویی نمایش می‌دهد.
- اگر Metadata وجود نداشته یا نامعتبر باشد، SVG Avatar موجود به‌عنوان Fallback نمایش داده می‌شود.
- URL تصویر به مسیر مطلق همان Origin محدود است؛ URL خارجی و Path Traversal رد می‌شود.
- وضعیت Animation، رفتار Chat و کنترل‌های Presentation بدون تغییر می‌مانند.

## محل Asset
تصویر بهینه‌شده و تأییدشده در frontend/public/avatars/pali.webp قرار دارد و از مسیر /avatars/pali.webp ارائه می‌شود.

## پیکربندی دیتابیس
SQL/pali_avatar_image.sql را اجرا کنید. Migration فقط Presentation پیش‌فرض فعال متناظر با PULSAR_AVATAR در Avatar Manager 3 را تغییر می‌دهد، Metadata موجود visual را حفظ و image_url را اضافه می‌کند.

Migration عمداً در صورتی شکست می‌خورد که دقیقاً یک Presentation پیش‌فرض متناظر به‌روزرسانی نشود. ابهام Metadata را پیش از اجرای مجدد رفع کنید.

## راستی‌آزمایی
1. وجود فایل pali.webp پس از Pull بررسی شود.
2. Migration بدون خطا اجرا شود.
3. Backend Restart و Frontend Build/Restart انجام شود.
4. تصویر سربرگ و تصویر خوشامدگویی Pali بررسی شوند.
5. در محیط آزمایشی، image_url حذف و Fallback SVG بررسی شود.
6. Chat، Animation، Drag، Resize و Close بدون تغییر باقی بمانند.

## مرز معماری
مسیر داده از AI Avatar Definition و Presentation پیش‌فرض فعال به t_ai_presentation.c_definition.visual.image_url، سپس useAIAvatarDefinition و AIAvatarPanel.vue می‌رسد. تصویر فقط Asset مربوط به Presentation است و Model، Provider، Prompt، Policy یا Runtime Context را تغییر نمی‌دهد.

## منابع و مراجع
- MDN Content Security Policy: https://developer.mozilla.org/en-US/docs/Web/HTTP/CSP
- OWASP Path Traversal: https://owasp.org/www-community/attacks/Path_Traversal
