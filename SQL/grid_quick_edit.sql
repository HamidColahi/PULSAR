-- PULSAR Grid Quick Editing and Bulk Update
-- Additive translation seed for the staged Grid Editing Experience.
-- The bulk-update API uses existing page UPDATE access and per-field Grid metadata.

BEGIN;

INSERT INTO pulsar.translation_dictionary
(item_code, language_code, translated_text, context_type, owner_column_table, form_name)
VALUES
('pulsar.grid.quick_edit', 'en', 'Quick edit', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.quick_edit', 'fa', 'ویرایش سریع', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.save_changes', 'en', 'Save changes', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.save_changes', 'fa', 'ذخیره تغییرات', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.discard_changes', 'en', 'Discard changes', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.discard_changes', 'fa', 'لغو تغییرات', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.apply_selected', 'en', 'Apply to selected rows', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.apply_selected', 'fa', 'اعمال روی سطرهای انتخاب‌شده', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.shortcuts_help', 'en', 'Keyboard shortcuts', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.shortcuts_help', 'fa', 'راهنمای کلیدهای میان‌بر', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.pending_changes', 'en', 'Unsaved changes', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.pending_changes', 'fa', 'تغییرات ذخیره‌نشده', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.shortcut_prefix', 'en', 'Shortcut prefix: Ctrl/⌘ + Alt + Shift + G', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.shortcut_prefix', 'fa', 'پیشوند میان‌بر: Ctrl/⌘ + Alt + Shift + G', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.refresh', 'en', 'Refresh', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.refresh', 'fa', 'بازخوانی', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.move_in_column', 'en', 'Move in column', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.move_in_column', 'fa', 'حرکت در ستون', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.next_row', 'en', 'Next row', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.next_row', 'fa', 'سطر بعدی', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.discard_drafts', 'en', 'Discard drafts', 'grid', 'components_config', 'DefaultGrid'),
('pulsar.grid.discard_drafts', 'fa', 'لغو تغییرات پیش‌نویس', 'grid', 'components_config', 'DefaultGrid')
ON CONFLICT (item_code, language_code)
DO UPDATE SET translated_text = EXCLUDED.translated_text,
              context_type = EXCLUDED.context_type,
              owner_column_table = EXCLUDED.owner_column_table,
              form_name = EXCLUDED.form_name;

COMMIT;
