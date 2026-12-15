# ناوبری مبتنی بر Metadata

**وضعیت مرجع:** پیاده‌سازی در Source؛ Migration دیتابیس و آزمون یکپارچه محلی نیازمند تأیید.  
**نسخه مرجع:** [Metadata-Driven Navigation](../../../04-IMPLEMENTATION/METADATA-DRIVEN-NAVIGATION.md)

## تجربه کاربر
- Drawer سراسری و جمع‌شونده از Toolbar مشترک در صفحات احراز هویت‌شده باز می‌شود.
- جستجوی سریع، صفحات مجاز را بر اساس عنوان ترجمه‌شده و page_key فیلتر می‌کند.
- کاربر می‌تواند صفحه را Favorite کند یا از Favorite خارج کند.
- Recent Pages هنگام ورود کاربر به صفحه پویا ثبت می‌شود؛ از جمله Subpage مجاز که از Context Panel باز شده باشد.
- Dashboard دارای Hero بصری PULSAR و شمارنده‌های فشرده صفحات، Favoriteها و Recentها است.
- متن Hero از Translation Dictionary خوانده می‌شود؛ Wordmark برند PULSAR ترجمه نمی‌شود.
- انیمیشن‌ها به prefers-reduced-motion احترام می‌گذارند.
- صفحه‌ای که به گروهی تخصیص داده نشده، در گروه General نمایش داده می‌شود.

Navigation جایگزین Dashboard یا Dynamic Page Runtime نیست. Dashboard همچنان محل Shortcutهای شخصی و فعالیت اخیر باقی می‌ماند.

## مدل داده
Migration مربوط به SQL/navigation_metadata.sql این ساختارها را ایجاد می‌کند:
- t_navigation_group: گروه سلسله‌مراتبی، عنوان، آیکون، ترتیب و وضعیت.
- t_navigation_item: محل قرارگیری صفحه، عنوان/آیکون اختیاری، ترتیب و وضعیت.
- t_user_navigation_favorite: Favoriteهای هر کاربر.
- t_user_navigation_recent: زمان آخرین بازدید و شمارنده بازدید.

گروه‌های اولیه به‌صورت Seed ثبت می‌شوند. الگوی page_key فقط برای Seed اولیه استفاده می‌شود؛ تخصیص‌های بعدی از t_navigation_item کنترل می‌شوند. صفحه بدون Placement فعال توسط API در General قرار می‌گیرد. چند Placement فعال به‌صورت قطعی بر اساس ترتیب و شناسه حل می‌شوند.

## جریان Runtime
1. GET /navigation گروه‌های فعال و فقط صفحات قابل مشاهده کاربر را می‌خواند.
2. API وضعیت فعال، دسترسی مشاهده، نوع صفحه و بازه اعتبار را از t_page_usracc بررسی می‌کند.
3. Dashboard Metadata را نمایش و Labelها را ترجمه می‌کند.
4. PUT /navigation/favorites/{page_key} پیش از ذخیره Favorite دسترسی را دوباره بررسی می‌کند.
5. POST /navigation/recent/{page_key} پیش از ثبت بازدید مجوز را دوباره بررسی می‌کند.
6. Query مربوط به Recent نیز مجوز جاری را مستقلاً کنترل می‌کند و Subpage را به‌عنوان Navigation سطح بالا افشا نمی‌کند.

## مرز امنیتی
- هویت از JWT احراز هویت‌شده استخراج می‌شود؛ User ID ارسالی Client معتبر تلقی نمی‌شود.
- نمایش Navigation مجوز دسترسی ایجاد نمی‌کند.
- Favorite و Recent نیز پیش از نوشتن، دسترسی را دوباره بررسی می‌کنند.
- Migration هیچ Grant جدیدی در t_page_usracc ایجاد یا تغییر نمی‌دهد.

## منابع و مراجع
- ISO/IEC/IEEE 42010:2022: https://www.iso.org/standard/74393.html
- OWASP ASVS: https://asvs.owasp.org/
- WAI-ARIA Authoring Practices: https://www.w3.org/WAI/ARIA/apg/
