# ===============================================
# File: backend/renderer/service.py
# Description: Allowlisted multi-format export handlers
# Modified: 2026-12-05 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

from __future__ import annotations

import csv
import io
import os
from datetime import date, datetime, timezone
from decimal import Decimal
from typing import Any

MAX_EXPORT_ROWS = 50000
MAX_EXPORT_CELLS = 1000000

HANDLER_FORMATS = {
    "renderer_pdf": ("pdf", "application/pdf"),
    "renderer_xlsx": ("xlsx", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"),
    "renderer_csv": ("csv", "text/csv; charset=utf-8"),
    "renderer_md": ("md", "text/markdown; charset=utf-8"),
    "renderer_docx": ("docx", "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
}


def resolve_handler(handler_name: str) -> tuple[str, str]:
    """Resolve a database handler name through a fixed allow-list."""
    handler = HANDLER_FORMATS.get(str(handler_name or "").strip())
    if handler is None:
        from fastapi import HTTPException
        raise HTTPException(status_code=409, detail="The selected Renderer handler is not installed.")
    return handler


def _safe_value(value: Any) -> str:
    if value is None:
        return ""
    if isinstance(value, (datetime, date)):
        return value.isoformat(sep=" ") if isinstance(value, datetime) else value.isoformat()
    if isinstance(value, (dict, list, tuple)):
        import json
        return json.dumps(value, ensure_ascii=False, default=str)
    if isinstance(value, (bytes, bytearray, memoryview)):
        return ""
    return str(value)


def _markdown_cell(value: Any) -> str:
    return _safe_value(value).replace("|", "\\|").replace("\r", " ").replace("\n", " ")


def _csv_value(value: Any) -> str:
    rendered = _safe_value(value)
    if isinstance(value, str) and rendered.lstrip().startswith(("=", "+", "-", "@")):
        return "'" + rendered
    return rendered


def _xlsx_value(value: Any) -> Any:
    if isinstance(value, datetime) and value.tzinfo is not None:
        return value.astimezone(timezone.utc).replace(tzinfo=None)
    if value is None or isinstance(value, (bool, int, float, Decimal, date, datetime)):
        return value
    rendered = _safe_value(value)
    if isinstance(value, str) and rendered.lstrip().startswith(("=", "+", "-", "@")):
        return "'" + rendered
    return rendered


def _render_csv(columns: list[dict], rows: list[dict]) -> bytes:
    output = io.StringIO(newline="")
    writer = csv.writer(output)
    writer.writerow([_csv_value(column["label"]) for column in columns])
    for row in rows:
        writer.writerow([_csv_value(row.get(column["field"])) for column in columns])
    return output.getvalue().encode("utf-8-sig")


def _render_markdown(columns: list[dict], rows: list[dict], title: str) -> bytes:
    safe_title = str(title or "PULSAR").replace(chr(13), " ").replace(chr(10), " ")
    lines = [f"# {safe_title}", "", "| " + " | ".join(_markdown_cell(c["label"]) for c in columns) + " |"]
    lines.append("| " + " | ".join("---" for _ in columns) + " |")
    for row in rows:
        lines.append("| " + " | ".join(_markdown_cell(row.get(c["field"])) for c in columns) + " |")
    return ("\n".join(lines) + "\n").encode("utf-8")


def _render_xlsx(columns: list[dict], rows: list[dict], title: str, rtl: bool) -> bytes:
    from openpyxl import Workbook
    from openpyxl.styles import Alignment, Font
    from openpyxl.utils import get_column_letter

    workbook = Workbook()
    sheet = workbook.active
    sheet.title = "PULSAR"
    sheet.sheet_view.rightToLeft = rtl
    sheet.freeze_panes = "A2"
    sheet.append([_xlsx_value(column["label"]) for column in columns])
    for cell in sheet[1]:
        cell.font = Font(bold=True)
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    for row in rows:
        sheet.append([_xlsx_value(row.get(column["field"])) for column in columns])
    if columns:
        sheet.auto_filter.ref = sheet.dimensions
    for index, column in enumerate(columns, start=1):
        values = [len(str(column["label"]))]
        values.extend(len(_safe_value(row.get(column["field"]))) for row in rows[:500])
        sheet.column_dimensions[get_column_letter(index)].width = min(max(max(values, default=12) + 2, 12), 48)
    output = io.BytesIO()
    workbook.save(output)
    return output.getvalue()


def _render_docx(columns: list[dict], rows: list[dict], title: str, rtl: bool) -> bytes:
    from docx import Document
    from docx.enum.section import WD_ORIENT
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.shared import Inches, Pt
    from docx.oxml import OxmlElement

    document = Document()
    section = document.sections[0]
    section.orientation = WD_ORIENT.LANDSCAPE
    section.page_width, section.page_height = section.page_height, section.page_width
    section.left_margin = Inches(0.45)
    section.right_margin = Inches(0.45)
    heading = document.add_heading(title, level=1)
    heading.alignment = WD_ALIGN_PARAGRAPH.RIGHT if rtl else WD_ALIGN_PARAGRAPH.LEFT
    table = document.add_table(rows=1, cols=max(1, len(columns)))
    table.style = "Table Grid"
    if rtl:
        table_properties = table._tbl.tblPr
        table_direction = OxmlElement("w:bidiVisual")
        table_properties.append(table_direction)
    for index, column in enumerate(columns):
        cell = table.rows[0].cells[index]
        cell.text = str(column["label"])
        for paragraph in cell.paragraphs:
            paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT if rtl else WD_ALIGN_PARAGRAPH.LEFT
            if rtl:
                paragraph_properties = paragraph._p.get_or_add_pPr()
                paragraph_properties.append(OxmlElement("w:bidi"))
            for run in paragraph.runs:
                if rtl:
                    run_properties = run._r.get_or_add_rPr()
                    run_properties.append(OxmlElement("w:rtl"))
                run.bold = True
                run.font.size = Pt(8)
    for row in rows:
        cells = table.add_row().cells
        for index, column in enumerate(columns):
            cells[index].text = _safe_value(row.get(column["field"]))
            for paragraph in cells[index].paragraphs:
                paragraph.alignment = WD_ALIGN_PARAGRAPH.RIGHT if rtl else WD_ALIGN_PARAGRAPH.LEFT
                if rtl:
                    paragraph_properties = paragraph._p.get_or_add_pPr()
                    paragraph_properties.append(OxmlElement("w:bidi"))
                for run in paragraph.runs:
                    if rtl:
                        run_properties = run._r.get_or_add_rPr()
                        run_properties.append(OxmlElement("w:rtl"))
                    run.font.size = Pt(8)
    output = io.BytesIO()
    document.save(output)
    return output.getvalue()


def _render_pdf(columns: list[dict], rows: list[dict], title: str, rtl: bool) -> bytes:
    from reportlab.lib import colors
    from reportlab.lib.enums import TA_LEFT, TA_RIGHT
    from reportlab.lib.pagesizes import A4, landscape
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib.units import mm
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
    from xml.sax.saxutils import escape

    font_name = "Helvetica"
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/dejavu/DejaVuSans.ttf",
        "/System/Library/Fonts/Supplemental/Arial Unicode.ttf",
    ]
    for font_path in candidates:
        if os.path.isfile(font_path):
            try:
                pdfmetrics.registerFont(TTFont("PulsarUnicode", font_path))
                font_name = "PulsarUnicode"
                break
            except Exception:
                continue

    if rtl:
        try:
            import arabic_reshaper
            from bidi.algorithm import get_display
            def rtl_text(value: Any) -> str:
                raw = _safe_value(value)
                try:
                    return get_display(arabic_reshaper.reshape(raw))
                except Exception:
                    return raw
        except ImportError:
            def rtl_text(value: Any) -> str:
                return _safe_value(value)
    else:
        def rtl_text(value: Any) -> str:
            return _safe_value(value)

    output = io.BytesIO()
    document = SimpleDocTemplate(
        output,
        pagesize=landscape(A4),
        rightMargin=10 * mm,
        leftMargin=10 * mm,
        topMargin=12 * mm,
        bottomMargin=12 * mm,
        title=title,
    )
    styles = getSampleStyleSheet()
    text_alignment = TA_RIGHT if rtl else TA_LEFT
    title_style = ParagraphStyle("PulsarTitle", parent=styles["Title"], fontName=font_name, alignment=text_alignment)
    cell_style = ParagraphStyle("PulsarCell", parent=styles["BodyText"], fontName=font_name, fontSize=7, leading=9, alignment=text_alignment)
    story = [Paragraph(escape(rtl_text(title)), title_style), Spacer(1, 5 * mm)]
    ordered_columns = list(reversed(columns)) if rtl else columns
    matrix = [[Paragraph(escape(rtl_text(column["label"])), cell_style) for column in ordered_columns]]
    for row in rows:
        matrix.append([Paragraph(escape(rtl_text(row.get(column["field"]))), cell_style) for column in ordered_columns])
    if matrix and columns:
        table = Table(matrix, repeatRows=1, hAlign="RIGHT" if rtl else "LEFT")
        table.setStyle(TableStyle([
            ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#E8EDF5")),
            ("TEXTCOLOR", (0, 0), (-1, 0), colors.HexColor("#172033")),
            ("FONTNAME", (0, 0), (-1, -1), font_name),
            ("GRID", (0, 0), (-1, -1), 0.35, colors.HexColor("#9AA4B2")),
            ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
            ("LEFTPADDING", (0, 0), (-1, -1), 4),
            ("RIGHTPADDING", (0, 0), (-1, -1), 4),
            ("TOPPADDING", (0, 0), (-1, -1), 3),
            ("BOTTOMPADDING", (0, 0), (-1, -1), 3),
        ]))
        story.append(table)
    document.build(story)
    return output.getvalue()


def append_total_row(
    columns: list[dict],
    rows: list[dict],
    aggregates: dict[str, Any],
    rtl: bool = False,
) -> tuple[list[dict], list[dict]]:
    """Append the Grid's all-rows aggregate footer when aggregate columns exist."""
    aggregate_fields = {
        column["field"]
        for column in columns
        if column["field"] in aggregates
    }
    if not aggregate_fields:
        return columns, rows

    label_field = "__renderer_total_label"
    existing_fields = {column["field"] for column in columns}
    while label_field in existing_fields:
        label_field = "_" + label_field

    output_columns = [{"field": label_field, "label": ""}, *columns]
    for row in rows:
        row[label_field] = ""

    total_row = {label_field: "مجموع کل" if rtl else "All total"}
    for column in columns:
        field_name = column["field"]
        total_row[field_name] = aggregates.get(field_name, "")
    rows.append(total_row)
    return output_columns, rows


def render_export(
    handler_name: str,
    columns: list[dict],
    rows: list[dict],
    title: str,
    rtl: bool = False,
) -> tuple[bytes, str, str]:
    """Render a bounded, already-authorized row set using a fixed handler."""
    extension, content_type = resolve_handler(handler_name)
    normalized_columns = [
        {
            "field": str(column["field"]),
            "label": str(column.get("label") or column["field"]),
        }
        for column in columns
    ]
    if len(rows) * len(normalized_columns) > MAX_EXPORT_CELLS:
        from fastapi import HTTPException
        raise HTTPException(
            status_code=413,
            detail=f"Export exceeds the {MAX_EXPORT_CELLS:,}-cell limit. Narrow the filters or reduce visible columns.",
        )
    if extension == "csv":
        content = _render_csv(normalized_columns, rows)
    elif extension == "md":
        content = _render_markdown(normalized_columns, rows, title)
    elif extension == "xlsx":
        content = _render_xlsx(normalized_columns, rows, title, rtl)
    elif extension == "docx":
        content = _render_docx(normalized_columns, rows, title, rtl)
    elif extension == "pdf":
        content = _render_pdf(normalized_columns, rows, title, rtl)
    else:
        raise ValueError("Unsupported Renderer extension.")
    return content, extension, content_type


def safe_filename(value: str, extension: str) -> str:
    raw = str(value or "PULSAR")
    stem = "".join(
        character if character.isalnum() or character in "._-" else "_"
        for character in raw
    ).strip("._-")
    stem = (stem or "PULSAR")[:100]
    return f"{stem}.{extension}"
