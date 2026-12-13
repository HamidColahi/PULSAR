# ===============================================
# File: backend/tests/test_documentation_security.py
# Description: Path and payload security tests for Documentation Manager
# Modified: 2026-12-14 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import pytest
from fastapi import HTTPException

from documentation import routes


def test_documentation_path_resolves_inside_docs_root(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    target = docs_root / "guide.md"
    target.write_text("# Guide", encoding="utf-8")
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    result = routes._resolve_document_path(
        "docs/guide.md",
        allowed_suffixes={".md"},
    )

    assert result == target


@pytest.mark.parametrize(
    "relative_path",
    [
        "../outside.md",
        "/etc/passwd",
        "folder/../../outside.md",
        r"folder\..\outside.md",
        "",
    ],
)
def test_documentation_path_rejects_traversal(relative_path, tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            relative_path if relative_path.startswith("/") else (f"docs/{relative_path}" if relative_path else relative_path),
            allowed_suffixes={".md"},
        )

    assert error.value.status_code in {400, 404}


def test_documentation_path_rejects_non_markdown_files(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    (docs_root / "source.pdf").write_bytes(b"%PDF")
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            "docs/source.pdf",
            allowed_suffixes={".md"},
        )

    assert error.value.status_code == 415


def test_documentation_path_rejects_symbolic_links(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    outside = tmp_path / "outside.md"
    outside.write_text("outside", encoding="utf-8")
    (docs_root / "linked.md").symlink_to(outside)
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            "docs/linked.md",
            allowed_suffixes={".md"},
        )

    assert error.value.status_code == 403


def test_documentation_tree_marks_markdown_editable(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    section = docs_root / "01-FOUNDATION"
    section.mkdir(parents=True)
    (section / "guide.md").write_text("# Guide", encoding="utf-8")
    (section / "source.pdf").write_bytes(b"%PDF")
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    result = routes._scan_documentation_directory(docs_root, "docs")

    assert result[0]["type"] == "directory"
    files = result[0]["children"]
    guide = next(item for item in files if item["name"] == "guide.md")
    assert guide["editable"] is True
    assert guide["path"] == "docs/01-FOUNDATION/guide.md"
    assert next(item for item in files if item["name"] == "source.pdf")["editable"] is False



def test_documentation_path_rejects_hidden_files(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    (docs_root / ".private.md").write_text("private", encoding="utf-8")
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            "docs/.private.md",
            allowed_suffixes={".md"},
        )

    assert error.value.status_code == 400


def test_documentation_path_rejects_symlinked_docs_root(tmp_path, monkeypatch):
    external_root = tmp_path / "external-docs"
    external_root.mkdir()
    linked_root = tmp_path / "repository-docs"
    linked_root.symlink_to(external_root, target_is_directory=True)
    (external_root / "guide.md").write_text("# Guide", encoding="utf-8")

    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": linked_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            "docs/guide.md",
            allowed_suffixes={".md"},
        )

    assert error.value.status_code == 403


def test_documentation_path_resolves_inside_product_campaign_root(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    campaign_root = tmp_path / "product-campaign"
    docs_root.mkdir()
    campaign_root.mkdir()
    target = campaign_root / "PRODUCT-POSITIONING-EN.md"
    target.write_text("# PULSAR Positioning", encoding="utf-8")
    monkeypatch.setattr(
        routes,
        "DOCUMENTATION_ROOTS",
        {"docs": docs_root, "product-campaign": campaign_root},
    )

    result = routes._resolve_document_path(
        "product-campaign/PRODUCT-POSITIONING-EN.md",
        allowed_suffixes={".md"},
    )

    assert result == target


def test_documentation_path_rejects_unregistered_repository_roots(tmp_path, monkeypatch):
    docs_root = tmp_path / "docs"
    docs_root.mkdir()
    monkeypatch.setattr(routes, "DOCUMENTATION_ROOTS", {"docs": docs_root})

    with pytest.raises(HTTPException) as error:
        routes._resolve_document_path(
            "private/secret.md",
            allowed_suffixes={".md"},
        )

    assert error.value.status_code == 400

