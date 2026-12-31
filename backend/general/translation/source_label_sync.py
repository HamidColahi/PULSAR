# =============================================================
# File:
# backend/general/translation/source_label_sync.py
#
# Description:
# Discover static independent UI translation labels from source code
# and register their English source text in the LCMS dictionary.
#
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# =============================================================
from __future__ import annotations

import ast
import json
import re
from collections import defaultdict
from pathlib import Path
from typing import Any

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession


_SOURCE_ROOT = (
    Path(__file__).resolve().parents[3] / "frontend" / "src"
)
_SOURCE_EXTENSIONS = {".vue", ".js", ".jsx", ".ts", ".tsx"}

# Supported authoring contract:
# translate('stable.key', 'English source text')
# t('stable.key', 'English source text')
# Dynamic keys and dynamic fallback expressions are intentionally ignored.
_STATIC_LABEL_CALL = re.compile(
    r"""
    (?:\btranslate|\bt)\s*\(\s*
    (?:
        '(?P<key_single>(?:\\.|[^'\\])*)'
        |
        "(?P<key_double>(?:\\.|[^"\\])*)"
    )
    \s*,\s*
    (?:
        '(?P<text_single>(?:\\.|[^'\\])*)'
        |
        "(?P<text_double>(?:\\.|[^"\\])*)"
    )
    """,
    re.VERBOSE | re.DOTALL,
)

_ARABIC_SCRIPT = re.compile(r"[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]")


def _decode_source_string(value: str, quote: str) -> str:
    """Decode a JavaScript-style quoted literal using Python-compatible escapes."""
    return str(ast.literal_eval(f"{quote}{value}{quote}"))


def _is_english_source_text(value: str) -> bool:
    """Reject empty or Arabic-script fallback text from the English source set."""
    return bool(
        value
        and value.strip()
        and any(char.isalpha() for char in value)
        and not _ARABIC_SCRIPT.search(value)
    )


def _discover_source_labels(
    source_root: Path,
) -> tuple[dict[str, dict[str, Any]], list[dict[str, Any]], int]:
    """Collect stable key/fallback pairs and report keys with conflicting source text."""
    occurrences: dict[str, list[dict[str, str]]] = defaultdict(list)
    scanned_files = 0

    if not source_root.is_dir():
        raise RuntimeError(f"Frontend source directory was not found: {source_root}")

    for source_file in sorted(source_root.rglob("*")):
        if not source_file.is_file() or source_file.suffix.lower() not in _SOURCE_EXTENSIONS:
            continue

        try:
            if source_file.stat().st_size > 1_000_000:
                continue
            source = source_file.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue

        # Restrict t() matching to files that participate in the translation layer.
        if "useTranslation" not in source and "translate(" not in source:
            continue

        scanned_files += 1
        relative_path = source_file.relative_to(source_root.parent.parent).as_posix()
        form_name = relative_path if len(relative_path) <= 100 else source_file.name

        for match in _STATIC_LABEL_CALL.finditer(source):
            key_raw = match.group("key_single")
            key_quote = "'"
            if key_raw is None:
                key_raw = match.group("key_double")
                key_quote = '"'

            text_raw = match.group("text_single")
            text_quote = "'"
            if text_raw is None:
                text_raw = match.group("text_double")
                text_quote = '"'

            try:
                item_code = _decode_source_string(key_raw or "", key_quote).strip()
                english_text = _decode_source_string(text_raw or "", text_quote).strip()
            except (SyntaxError, ValueError):
                continue

            if (
                not item_code
                or len(item_code) > 255
                or not _is_english_source_text(english_text)
            ):
                continue

            occurrences[item_code].append({
                "translated_text": english_text,
                "form_name": form_name,
            })

    candidates: dict[str, dict[str, Any]] = {}
    conflicts: list[dict[str, Any]] = []

    for item_code, entries in sorted(occurrences.items()):
        distinct_texts = sorted({entry["translated_text"] for entry in entries})
        if len(distinct_texts) != 1:
            conflicts.append({
                "item_code": item_code,
                "english_values": distinct_texts,
                "sources": sorted({entry["form_name"] for entry in entries}),
            })
            continue

        candidates[item_code] = {
            "item_code": item_code,
            "translated_text": distinct_texts[0],
            "form_name": sorted({entry["form_name"] for entry in entries})[0],
        }

    return candidates, conflicts, scanned_files


async def scan_and_register_independent_labels(
    session: AsyncSession,
) -> dict[str, Any]:
    """
    Scan static translation calls and insert only missing English LABEL entries.

    Existing English rows and all non-English translations are left unchanged.
    """
    language_exists = await session.execute(text("""
        SELECT 1
        FROM pulsar.t_language
        WHERE language_code = 'en'
        LIMIT 1
    """))
    if language_exists.scalar_one_or_none() is None:
        raise RuntimeError(
            "English language code 'en' is not registered in pulsar.t_language."
        )

    candidates, conflicts, scanned_files = _discover_source_labels(_SOURCE_ROOT)
    candidate_rows = list(candidates.values())
    inserted_codes: list[str] = []

    if candidate_rows:
        result = await session.execute(
            text("""
                INSERT INTO pulsar.translation_dictionary
                    (item_code, language_code, translated_text,
                     context_type, owner_column_table, form_name)
                SELECT
                    source.item_code,
                    'en',
                    source.translated_text,
                    'LABEL',
                    NULL,
                    source.form_name
                FROM jsonb_to_recordset(CAST(:payload AS jsonb))
                    AS source(
                        item_code TEXT,
                        translated_text TEXT,
                        form_name TEXT
                    )
                ON CONFLICT (item_code, language_code) DO NOTHING
                RETURNING item_code
            """),
            {"payload": json.dumps(candidate_rows, ensure_ascii=False)},
        )
        inserted_codes = [row[0] for row in result.all()]

    return {
        "status": "SUCCESS",
        "source_root": "frontend/src",
        "scanned_files": scanned_files,
        "discovered_labels": len(candidates) + len(conflicts),
        "eligible_labels": len(candidate_rows),
        "inserted": len(inserted_codes),
        "already_registered": len(candidate_rows) - len(inserted_codes),
        "conflicts": conflicts,
        "inserted_item_codes": inserted_codes,
        "policy": (
            "Only missing English LABEL rows are inserted. Existing English "
            "rows and every non-English translation remain unchanged."
        ),
    }
