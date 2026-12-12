-- ============================================================
-- PULSAR Personal Identity Translations
-- Modified: 2026-12-12 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ============================================================

INSERT INTO pulsar.translation_dictionary
    (item_code, language_code, translated_text)
VALUES
    ('identity.account', 'en', 'Account'),
    ('identity.account', 'fa', 'حساب کاربری'),
    ('identity.title', 'en', 'Personal Identity'),
    ('identity.title', 'fa', 'هویت شخصی'),
    ('identity.subtitle', 'en', 'Maintain your own personal account identity.'),
    ('identity.subtitle', 'fa', 'اطلاعات هویتی حساب شخصی خود را تکمیل و نگهداری کنید.'),
    ('identity.email', 'en', 'Account email'),
    ('identity.email', 'fa', 'ایمیل حساب کاربری'),
    ('identity.email.notice', 'en', 'Email is used for authentication and cannot be changed here.'),
    ('identity.email.notice', 'fa', 'ایمیل برای احراز هویت استفاده می‌شود و از این قسمت قابل تغییر نیست.'),
    ('identity.full_name', 'en', 'Full name'),
    ('identity.full_name', 'fa', 'نام و نام خانوادگی'),
    ('identity.saving', 'en', 'Saving...'),
    ('identity.saving', 'fa', 'در حال ذخیره...'),
    ('identity.save', 'en', 'Save identity'),
    ('identity.save', 'fa', 'ذخیره اطلاعات هویتی'),
    ('identity.profile_context', 'en', 'Profile context'),
    ('identity.profile_context', 'fa', 'اطلاعات پروفایل'),
    ('identity.profile_role', 'en', 'Your profile role'),
    ('identity.profile_role', 'fa', 'نقش شما در پروفایل'),
    ('identity.success', 'en', 'Personal identity updated successfully.'),
    ('identity.success', 'fa', 'اطلاعات هویتی با موفقیت به‌روزرسانی شد.'),
    ('identity.error', 'en', 'Unable to update personal identity.'),
    ('identity.error', 'fa', 'به‌روزرسانی اطلاعات هویتی انجام نشد.'),
    ('onboarding.complete_identity', 'en', 'Complete personal identity'),
    ('onboarding.complete_identity', 'fa', 'تکمیل اطلاعات هویتی')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text;
