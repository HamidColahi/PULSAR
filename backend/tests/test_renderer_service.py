# Renderer service verification tests.
# Modified: 2026-12-05 (Asia/Baku)

import pytest
from fastapi import HTTPException

from renderer.service import (
    HANDLER_FORMATS,
    append_total_row,
    render_export,
    resolve_handler,
    safe_filename,
)


def test_renderer_registry_uses_only_known_handlers():
    assert resolve_handler("renderer_pdf") == ("pdf", "application/pdf")
    assert resolve_handler("renderer_xlsx")[0] == "xlsx"
    assert resolve_handler("renderer_csv")[0] == "csv"
    assert resolve_handler("renderer_md")[0] == "md"
    assert resolve_handler("renderer_docx")[0] == "docx"
    assert set(HANDLER_FORMATS) == {
        "renderer_pdf",
        "renderer_xlsx",
        "renderer_csv",
        "renderer_md",
        "renderer_docx",
    }


def test_csv_renderer_exports_all_supplied_rows_and_unicode():
    columns = [
        {"field": "name", "label": "نام"},
        {"field": "amount", "label": "مبلغ"},
    ]
    rows = [
        {"name": "آزمایش", "amount": 125},
        {"name": "دوم", "amount": 250},
    ]

    content, extension, content_type = render_export(
        "renderer_csv",
        columns,
        rows,
        "گزارش",
    )

    assert extension == "csv"
    assert content_type.startswith("text/csv")
    decoded = content.decode("utf-8-sig")
    assert "نام" in decoded
    assert "آزمایش" in decoded
    assert "250" in decoded


def test_markdown_renderer_escapes_table_delimiters():
    columns = [{"field": "value", "label": "عنوان"}]
    rows = [{"value": "A|B\nC"}]

    content, extension, _ = render_export(
        "renderer_md",
        columns,
        rows,
        "نمونه",
    )

    assert extension == "md"
    output = content.decode("utf-8")
    assert "A\\|B C" in output
    assert output.startswith("# نمونه")


def test_safe_filename_removes_path_and_control_characters():
    assert safe_filename("../../Payroll Report", "csv") == "Payroll_Report.csv"
    assert safe_filename("گزارش فروش", "pdf") == "گزارش_فروش.pdf"



def test_csv_renderer_neutralizes_spreadsheet_formulas():
    content, _, _ = render_export(
        "renderer_csv",
        [{"field": "user_value", "label": "Value"}],
        [{"user_value": "  =HYPERLINK(\"https://example.invalid\")"}],
        "Formula safety",
    )
    decoded = content.decode("utf-8-sig")
    assert "'  =HYPERLINK(" in decoded



def test_aggregate_footer_is_appended_without_replacing_visible_columns():
    columns = [
        {"field": "name", "label": "Name"},
        {"field": "amount", "label": "Amount"},
    ]
    rows = [{"name": "A", "amount": 12}, {"name": "B", "amount": 18}]

    output_columns, output_rows = append_total_row(
        columns,
        rows,
        {"amount": 30},
        rtl=True,
    )

    assert output_columns[0] == {"field": "__renderer_total_label", "label": ""}
    assert output_columns[1:] == columns
    assert output_rows[-1]["__renderer_total_label"] == "مجموع کل"
    assert output_rows[-1]["amount"] == 30
    assert output_rows[-1]["name"] == ""



def test_unknown_database_handler_is_rejected():
    with pytest.raises(HTTPException) as error:
        resolve_handler("os.system")

    assert error.value.status_code == 409
