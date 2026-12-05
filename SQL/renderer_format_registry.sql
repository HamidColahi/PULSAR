-- ===============================================
-- PULSAR Renderer Format Registry
-- Purpose: Register the additional allowlisted export formats.
-- Modified: 2026-12-05 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- ===============================================

INSERT INTO pulsar.t_renderer_type
(
    c_renderer_type,
    c_title,
    c_handler_name,
    c_description,
    c_state
)
VALUES
    ('xlsx', 'Excel', 'renderer_xlsx', 'Microsoft Excel workbook export (.xlsx)', 'active'),
    ('csv', 'CSV', 'renderer_csv', 'Comma-separated values export (.csv)', 'active'),
    ('md', 'Markdown', 'renderer_md', 'Markdown table export (.md)', 'active'),
    ('docx', 'Word', 'renderer_docx', 'Microsoft Word document export (.docx)', 'active')
ON CONFLICT (c_renderer_type) DO NOTHING;

-- The existing PDF registry row is preserved.
-- User/page grants are intentionally not created here:
-- access must be assigned explicitly in pulsar.t_renderer_usracc.
