# ===============================================
# File: backend/documentation/routes.py
# Description: Permission-controlled Markdown documentation access
# Modified: 2026-12-14 (Asia/Baku)
# In collaboration with GPT4 Chat Assistant: Bahram
# ===============================================

import difflib
import hashlib
import mimetypes
import os
import re
import stat
import subprocess
import tempfile
import threading
from pathlib import Path, PurePosixPath
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query
from fastapi.responses import FileResponse
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy.ext.asyncio import AsyncSession

from core.audit_context import get_audited_session
from general.auth.dependencies import get_current_user
from general.permissions.service import has_permission


router = APIRouter(
    prefix="/documentation",
    tags=["Documentation"],
)

REPOSITORY_ROOT = Path(__file__).resolve().parents[2]
DOCUMENTATION_ROOTS = {
    "docs": REPOSITORY_ROOT / "docs",
    "product-campaign": REPOSITORY_ROOT / "product-campaign",
}
REPOSITORY_DOCUMENTATION_PATH = DOCUMENTATION_ROOTS["docs"]
DOCUMENTATION_ROOT = REPOSITORY_DOCUMENTATION_PATH.resolve()
MAX_MARKDOWN_BYTES = 1_500_000
MAX_ASSET_BYTES = 20_000_000
SUPPORTED_MARKDOWN_SUFFIXES = {".md"}
SUPPORTED_ASSET_SUFFIXES = {
    ".png", ".jpg", ".jpeg", ".webp", ".gif", ".pdf", ".docx"
}
COMMIT_PATTERN = re.compile(r"^[0-9a-f]{7,40}$", re.IGNORECASE)
_SAVE_LOCK = threading.Lock()


class DocumentationFileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    path: str = Field(min_length=1, max_length=1024)
    content: str = Field(max_length=MAX_MARKDOWN_BYTES)
    expected_sha256: str = Field(pattern=r"^[0-9a-f]{64}$")


def _resolve_document_path(
    relative_path: str,
    *,
    allowed_suffixes: set[str],
    must_exist: bool = True,
) -> Path:
    """Resolve a path inside one of the explicitly approved documentation roots."""
    if (
        not isinstance(relative_path, str)
        or not relative_path
        or "\\" in relative_path
        or "\x00" in relative_path
    ):
        raise HTTPException(status_code=400, detail="Invalid documentation path.")

    pure_path = PurePosixPath(relative_path)
    if pure_path.is_absolute() or any(
        part in {"", ".", ".."} or part.startswith(".")
        for part in pure_path.parts
    ):
        raise HTTPException(status_code=400, detail="Invalid documentation path.")

    root_name = pure_path.parts[0]
    root_path = DOCUMENTATION_ROOTS.get(root_name)
    if root_path is None or len(pure_path.parts) < 2:
        raise HTTPException(status_code=400, detail="Invalid documentation root.")

    if root_path.is_symlink():
        raise HTTPException(status_code=403, detail="Symbolic links are not allowed.")

    resolved_root = root_path.resolve()
    if not resolved_root.is_dir():
        raise HTTPException(status_code=503, detail="Documentation root is unavailable.")

    candidate = resolved_root.joinpath(*pure_path.parts[1:])
    current = resolved_root
    for part in pure_path.parts[1:]:
        current = current / part
        if current.is_symlink():
            raise HTTPException(status_code=403, detail="Symbolic links are not allowed.")

    try:
        resolved = candidate.resolve(strict=must_exist)
        resolved.relative_to(resolved_root)
    except (OSError, ValueError):
        raise HTTPException(status_code=404, detail="Documentation file was not found.")

    if resolved.suffix.lower() not in allowed_suffixes or not resolved.is_file():
        raise HTTPException(status_code=415, detail="This documentation file type is not supported.")

    return resolved


def _sha256(content: bytes) -> str:
    return hashlib.sha256(content).hexdigest()


def _git_output(*arguments: str, timeout: int = 5) -> str | None:
    """Run a fixed-argument Git read command without invoking a shell."""
    try:
        result = subprocess.run(
            ["git", "-C", str(REPOSITORY_ROOT), *arguments],
            check=True,
            capture_output=True,
            text=True,
            encoding="utf-8",
            timeout=timeout,
        )
        return result.stdout
    except (OSError, subprocess.SubprocessError):
        return None


def _git_status(relative_path: str) -> str | None:
    output = _git_output(
        "status",
        "--porcelain",
        "--untracked-files=no",
        "--",
        relative_path,
    )
    if output is None:
        return None
    return "MODIFIED" if output.strip() else "CLEAN"


async def _require_documentation_view(
    session: AsyncSession,
    user_id: str,
) -> None:
    """Allow view access to readers and editors; edit remains a separate grant."""
    can_view = await has_permission(
        session,
        user_id,
        "DOCUMENTATION.VIEW",
    )
    if not can_view:
        can_edit = await has_permission(
            session,
            user_id,
            "DOCUMENTATION.EDIT",
        )
        if not can_edit:
            raise HTTPException(
                status_code=403,
                detail="Documentation view permission is required.",
            )


async def _require_documentation_edit(
    session: AsyncSession,
    user_id: str,
) -> None:
    if not await has_permission(
        session,
        user_id,
        "DOCUMENTATION.EDIT",
    ):
        raise HTTPException(
            status_code=403,
            detail="Documentation edit permission is required.",
        )


def _scan_documentation_directory(
    directory: Path,
    root_name: str,
    relative_prefix: str = "",
) -> list[dict[str, Any]]:
    """Build a stable tree while excluding hidden entries and symbolic links."""
    nodes: list[dict[str, Any]] = []

    for entry in sorted(directory.iterdir(), key=lambda item: (not item.is_dir(), item.name.casefold())):
        if entry.name.startswith(".") or entry.is_symlink():
            continue

        relative_path = f"{relative_prefix}/{entry.name}".strip("/")
        relative_path = f"{root_name}/{relative_path}"

        if entry.is_dir():
            nodes.append({
                "name": entry.name,
                "path": relative_path,
                "type": "directory",
                "children": _scan_documentation_directory(
                    entry, root_name, f"{relative_prefix}/{entry.name}".strip("/")
                ),
            })
            continue

        if not entry.is_file():
            continue

        suffix = entry.suffix.lower()
        nodes.append({
            "name": entry.name,
            "path": relative_path,
            "type": "file",
            "format": suffix.lstrip("."),
            "editable": suffix in SUPPORTED_MARKDOWN_SUFFIXES,
            "previewable": suffix in SUPPORTED_MARKDOWN_SUFFIXES or suffix in SUPPORTED_ASSET_SUFFIXES,
            "size_bytes": entry.stat().st_size,
        })

    return nodes


@router.get("/tree")
async def read_documentation_tree(
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return approved documentation roots as a single navigable tree."""
    await _require_documentation_view(session, str(current_user.id))

    items = []
    for root_name, root_path in DOCUMENTATION_ROOTS.items():
        if root_path.is_symlink():
            raise HTTPException(
                status_code=403,
                detail="Symbolic links are not allowed.",
            )
        if not root_path.resolve().is_dir():
            raise HTTPException(
                status_code=503,
                detail=f"The repository {root_name} directory is unavailable.",
            )
        items.append({
            "name": root_name,
            "path": root_name,
            "type": "directory",
            "children": _scan_documentation_directory(root_path.resolve(), root_name),
        })

    return {
        "root": "repository",
        "items": items,
    }


@router.get("/file")
async def read_documentation_file(
    path: str = Query(min_length=1, max_length=1024),
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Read one Markdown file and return its optimistic-concurrency hash."""
    await _require_documentation_view(session, str(current_user.id))
    file_path = _resolve_document_path(
        path,
        allowed_suffixes=SUPPORTED_MARKDOWN_SUFFIXES,
    )

    if file_path.stat().st_size > MAX_MARKDOWN_BYTES:
        raise HTTPException(status_code=413, detail="Markdown file exceeds the supported size.")

    file_bytes = file_path.read_bytes()

    try:
        content = file_bytes.decode("utf-8")
    except UnicodeDecodeError:
        raise HTTPException(status_code=415, detail="Markdown files must use UTF-8 encoding.")

    return {
        "path": path,
        "content": content,
        "sha256": _sha256(file_bytes),
        "git_status": _git_status(path),
        "size_bytes": len(file_bytes),
    }


@router.put("/file")
async def update_documentation_file(
    payload: DocumentationFileUpdate,
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Save an existing Markdown file only when its previously-read hash still matches."""
    await _require_documentation_edit(session, str(current_user.id))
    file_path = _resolve_document_path(
        payload.path,
        allowed_suffixes=SUPPORTED_MARKDOWN_SUFFIXES,
    )

    encoded_content = payload.content.encode("utf-8")
    if len(encoded_content) > MAX_MARKDOWN_BYTES:
        raise HTTPException(status_code=413, detail="Markdown file exceeds the supported size.")

    with _SAVE_LOCK:
        if file_path.stat().st_size > MAX_MARKDOWN_BYTES:
            raise HTTPException(status_code=413, detail="Markdown file exceeds the supported size.")

        current_bytes = file_path.read_bytes()
        current_hash = _sha256(current_bytes)

        if current_hash != payload.expected_sha256:
            raise HTTPException(
                status_code=409,
                detail={
                    "message": "The documentation file changed after it was opened. Reload it before saving.",
                    "current_sha256": current_hash,
                },
            )

        temporary_path: Path | None = None
        try:
            descriptor, temporary_name = tempfile.mkstemp(
                prefix=".pulsar-doc-",
                suffix=".tmp",
                dir=str(file_path.parent),
            )
            temporary_path = Path(temporary_name)

            with os.fdopen(descriptor, "w", encoding="utf-8", newline="") as temporary_file:
                temporary_file.write(payload.content)
                temporary_file.flush()
                os.fsync(temporary_file.fileno())

            os.chmod(
                temporary_path,
                stat.S_IMODE(file_path.stat().st_mode),
            )
            os.replace(temporary_path, file_path)
        except OSError as exc:
            if temporary_path is not None:
                temporary_path.unlink(missing_ok=True)
            raise HTTPException(
                status_code=500,
                detail="The documentation file could not be saved.",
            ) from exc

    saved_bytes = file_path.read_bytes()
    return {
        "path": payload.path,
        "sha256": _sha256(saved_bytes),
        "git_status": _git_status(payload.path),
        "saved": True,
    }


@router.get("/asset")
async def read_documentation_asset(
    path: str = Query(min_length=1, max_length=1024),
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Serve approved image and publication assets referenced by Markdown files."""
    await _require_documentation_view(session, str(current_user.id))
    file_path = _resolve_document_path(
        path,
        allowed_suffixes=SUPPORTED_ASSET_SUFFIXES,
    )

    if file_path.stat().st_size > MAX_ASSET_BYTES:
        raise HTTPException(status_code=413, detail="Documentation asset exceeds the supported size.")

    media_type, _ = mimetypes.guess_type(file_path.name)
    return FileResponse(
        file_path,
        media_type=media_type or "application/octet-stream",
        headers={"X-Content-Type-Options": "nosniff"},
    )


@router.get("/history")
async def read_documentation_history(
    path: str = Query(min_length=1, max_length=1024),
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Return recent Git commits affecting one Markdown file."""
    await _require_documentation_view(session, str(current_user.id))
    _resolve_document_path(
        path,
        allowed_suffixes=SUPPORTED_MARKDOWN_SUFFIXES,
    )

    output = _git_output(
        "log",
        "-n",
        "20",
        "--format=%H%x1f%an%x1f%ad%x1f%s",
        "--date=iso-strict",
        "--",
        path,
    )
    if output is None:
        return {"available": False, "items": []}

    items = []
    for line in output.splitlines():
        parts = line.split("\x1f", 3)
        if len(parts) == 4:
            items.append({
                "commit": parts[0],
                "author": parts[1],
                "date": parts[2],
                "subject": parts[3],
            })

    return {"available": True, "items": items}


@router.get("/diff")
async def compare_documentation_revision(
    path: str = Query(min_length=1, max_length=1024),
    commit: str = Query(min_length=7, max_length=40),
    current_user=Depends(get_current_user),
    session: AsyncSession = Depends(get_audited_session),
):
    """Compare the current working-tree Markdown file with a validated Git revision."""
    await _require_documentation_view(session, str(current_user.id))
    file_path = _resolve_document_path(
        path,
        allowed_suffixes=SUPPORTED_MARKDOWN_SUFFIXES,
    )

    if not COMMIT_PATTERN.fullmatch(commit):
        raise HTTPException(status_code=400, detail="Invalid Git commit identifier.")

    previous_content = _git_output(
        "show",
        f"{commit}:{path}",
    )
    if previous_content is None:
        raise HTTPException(status_code=404, detail="The requested Git revision is unavailable.")

    if file_path.stat().st_size > MAX_MARKDOWN_BYTES:
        raise HTTPException(status_code=413, detail="Markdown file exceeds the supported size.")
    if len(previous_content.encode("utf-8")) > MAX_MARKDOWN_BYTES:
        raise HTTPException(status_code=413, detail="The selected Git revision exceeds the supported size.")

    current_content = file_path.read_text(encoding="utf-8")
    diff_lines = difflib.unified_diff(
        previous_content.splitlines(),
        current_content.splitlines(),
        fromfile=f"{commit[:12]}:{path}",
        tofile=f"working-tree:{path}",
        lineterm="",
    )

    return {
        "path": path,
        "commit": commit,
        "diff": "\n".join(diff_lines),
    }
