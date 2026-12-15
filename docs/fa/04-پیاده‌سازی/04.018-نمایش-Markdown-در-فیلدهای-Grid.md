# نمایش Markdown در فیلدهای Grid

**وضعیت:** در جریان Expanded Field گرید پویا و کنترل‌های Dynamic Form پیاده‌سازی شده؛ Build محلی و بررسی مرورگر باقی است.  
**نسخه مرجع:** [Grid Markdown Field Rendering](../../../04-IMPLEMENTATION/GRID-MARKDOWN-FIELD-RENDERING.md)

## هدف
فیلد متنی می‌تواند به‌صورت متن عادی ذخیره شود اما هنگام بازکردن Dialog گسترش‌یافته از سلول Grid، در صورت تنظیم Metadata به شکل Markdown نمایش داده شود.

این قابلیت از تعامل Double-click موجود در dynamic_dw_grid.vue، نمایشگر مشترک field_expander.vue و وابستگی‌های موجود marked و DOMPurify استفاده می‌کند؛ Editor یا Modal موازی ایجاد نمی‌شود.

## پیکربندی فیلد
قالب نمایش، Metadata فیلد است و نوع ستون دیتابیس نیست. مقدار پیش‌فرض TEXT است. تنظیم در pulsar.components_config.content_format و بر اساس کلید مرکب component_name، field_name و field_mode نگهداری می‌شود.

Migration مربوط به SQL/grid_content_format.sql ستون و Default را ایجاد می‌کند. سپس فقط ردیف فیلد هدف در Grid/list به‌روزرسانی می‌شود.

| مقدار | رفتار |
|---|---|
| TEXT | نمایش متن عادی موجود با حفظ Line Break و Whitespace |
| MARKDOWN | Render کردن Markdown در Viewer گسترش‌یافته |

مقدار نامعتبر یا خالی به TEXT بازمی‌گردد. بنابراین یک ستون فیزیکی TEXT می‌تواند در Componentهای مختلف قالب نمایش متفاوتی داشته باشد، بدون تغییر داده ذخیره‌شده.

## جهت متن
جهت متن مستقل از زبان رابط و به‌ازای هر فیلد در is_rtl تنظیم می‌شود:
- TRUE: راست‌به‌چپ و تراز شروع متن.
- FALSE: چپ‌به‌راست و تراز شروع متن.

ستون دیتابیس BOOLEAN NOT NULL DEFAULT FALSE است. Backend مقدار Boolean غیرتهی را ارائه می‌کند. Grid و Dynamic Form مقدار را به Field Expander می‌دهند. Dynamic Form جهت را برای کنترل‌های Text، URL، Date، Textarea و Select نیز اعمال می‌کند.

## امنیت Render
Markdown باید قبل از درج در DOM به HTML امن تبدیل شود و از Sanitization با DOMPurify عبور کند. محتوای ذخیره‌شده را HTML قابل اعتماد تلقی نکنید. قالب نمایش نباید نوع داده یا قرارداد ذخیره‌سازی را تغییر دهد.

## منابع و مراجع
- Marked Documentation: https://marked.js.org/
- DOMPurify: https://github.com/cure53/DOMPurify
- OWASP Cross Site Scripting Prevention Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html
