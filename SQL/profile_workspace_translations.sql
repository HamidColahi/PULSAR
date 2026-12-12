-- ============================================================
-- PULSAR Onboarding Workspace Translations
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('onboarding.workspace.title', 'en', 'My Workspace'),
    ('onboarding.workspace.title', 'fa', 'محیط کاری من'),
    ('onboarding.workspace.subtitle', 'en', 'Your personal identity and profile responsibilities'),
    ('onboarding.workspace.subtitle', 'fa', 'هویت شخصی و مسئولیت‌های پروفایل شما'),
    ('onboarding.personal_identity', 'en', 'Personal identity'),
    ('onboarding.personal_identity', 'fa', 'هویت شخصی'),
    ('onboarding.personal_identity.description', 'en', 'Your personal account identity is separate from your organization profile.'),
    ('onboarding.personal_identity.description', 'fa', 'اطلاعات هویتی حساب شما مستقل از اطلاعات پروفایل سازمانی است.'),
    ('onboarding.my_profile', 'en', 'My Profile'),
    ('onboarding.my_profile', 'fa', 'پروفایل من'),
    ('onboarding.profile_admin.description', 'en', 'As a profile administrator, you can manage profile information and submit access requests for its members.'),
    ('onboarding.profile_admin.description', 'fa', 'به‌عنوان ادمین پروفایل می‌توانید اطلاعات پروفایل را مدیریت کرده و برای اعضا درخواست دسترسی ثبت کنید.'),
    ('onboarding.profile_member.description', 'en', 'You can maintain your personal identity. Profile administration is handled by the profile administrators.'),
    ('onboarding.profile_member.description', 'fa', 'شما می‌توانید اطلاعات هویتی خود را تکمیل کنید. مدیریت پروفایل بر عهده ادمین‌های آن است.'),
    ('onboarding.menu.governance', 'en', 'Application menus and page permissions are managed only by the commercial system administrator. You may submit requests, but cannot edit user menus.'),
    ('onboarding.menu.governance', 'fa', 'مدیریت منوها و مجوز صفحات فقط بر عهده مدیر سیستم تجاری است. شما می‌توانید درخواست ثبت کنید، اما امکان ویرایش منوی کاربران را ندارید.')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;

COMMENT ON TABLE pulsar.translation_dictionary IS
    'Translation dictionary used by metadata-driven UI and onboarding workspace.';
