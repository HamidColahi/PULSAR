-- ===============================================
-- PULSAR Administration Navigation Translations
-- Purpose: Localize the centralized Administration workspace and searchable access tools.
-- Modified: 2026-12-10 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('navigation.administration', 'en', 'Administration'),
    ('navigation.administration', 'fa', 'مدیریت سامانه'),
    ('navigation.administration_workspace', 'en', 'Administration Workspace'),
    ('navigation.administration_workspace', 'fa', 'محیط مدیریت'),
    ('administration.title', 'en', 'Administration'),
    ('administration.title', 'fa', 'مدیریت سامانه'),
    ('administration.subtitle', 'en', 'Centralized administration and access management'),
    ('administration.subtitle', 'fa', 'مدیریت متمرکز سامانه و دسترسی‌ها'),
    ('administration.refresh', 'en', 'Refresh'),
    ('administration.refresh', 'fa', 'بازخوانی'),
    ('administration.permissions', 'en', 'Permission Management'),
    ('administration.permissions', 'fa', 'مدیریت مجوزها'),
    ('administration.permissionsDescription', 'en', 'Search users and permission definitions, grant or revoke scoped permissions.'),
    ('administration.permissionsDescription', 'fa', 'جستجوی کاربران و تعاریف مجوز و اعطا یا لغو مجوزهای محدوده‌دار.'),
    ('administration.renderer', 'en', 'Renderer Access Management'),
    ('administration.renderer', 'fa', 'مدیریت دسترسی Renderer'),
    ('administration.rendererDescription', 'en', 'Manage export and rendering permissions for users on a selected page.'),
    ('administration.rendererDescription', 'fa', 'مدیریت مجوزهای خروجی‌گیری و Renderer کاربران در صفحه انتخاب‌شده.'),
    ('administration.externalComponents', 'en', 'External Component Management'),
    ('administration.externalComponents', 'fa', 'مدیریت کامپاننت‌های خارجی'),
    ('administration.externalComponentsDescription', 'en', 'Manage registered external component placements.'),
    ('administration.externalComponentsDescription', 'fa', 'مدیریت محل استقرار کامپاننت‌های خارجی ثبت‌شده.'),
    ('administration.open', 'en', 'Open'),
    ('administration.open', 'fa', 'باز کردن'),
    ('administration.searchPages', 'en', 'Search pages...'),
    ('administration.searchPages', 'fa', 'جستجوی صفحات...'),
    ('administration.selectPage', 'en', 'Select a page'),
    ('administration.selectPage', 'fa', 'انتخاب صفحه'),
    ('administration.manageRendererAccess', 'en', 'Manage Renderer Access'),
    ('administration.manageRendererAccess', 'fa', 'مدیریت دسترسی Renderer'),
    ('administration.noAccess', 'en', 'You do not have access to Administration.'),
    ('administration.noAccess', 'fa', 'شما به بخش مدیریت سامانه دسترسی ندارید.'),
    ('administration.loading', 'en', 'Loading...'),
    ('administration.loading', 'fa', 'در حال بارگذاری...'),
    ('administration.error', 'en', 'Unable to load Administration access.'),
    ('administration.error', 'fa', 'بارگذاری دسترسی‌های مدیریت امکان‌پذیر نیست.'),
    ('security.userSearch', 'en', 'Search user name, email or ID...'),
    ('security.userSearch', 'fa', 'جستجوی نام، ایمیل یا شناسه کاربر...'),
    ('security.permissionSearch', 'en', 'Search code, title, scope or page...'),
    ('security.permissionSearch', 'fa', 'جستجوی کد، عنوان، محدوده یا صفحه...'),
    ('security.historySearch', 'en', 'Search permission history...'),
    ('security.historySearch', 'fa', 'جستجو در سوابق مجوز...'),
    ('renderer.access.no_matches', 'en', 'No users match this search.'),
    ('renderer.access.no_matches', 'fa', 'کاربری با این عبارت جستجو یافت نشد.'),
    ('renderer.access.search_users', 'en', 'Search name, email or user ID...'),
    ('renderer.access.search_users', 'fa', 'جستجوی نام، ایمیل یا شناسه کاربر...'),
    ('renderer.access.search', 'en', 'Search'),
    ('renderer.access.search', 'fa', 'جستجو'),
    ('renderer.access.page', 'en', 'Page'),
    ('renderer.access.page', 'fa', 'صفحه'),
    ('renderer.access.previous', 'en', 'Previous'),
    ('renderer.access.previous', 'fa', 'قبلی'),
    ('renderer.access.next', 'en', 'Next'),
    ('renderer.access.next', 'fa', 'بعدی')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;
