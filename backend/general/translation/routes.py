# =============================================================
# File:
# Pulsar/backend/general/translation/routes.py
#
# Description:
# Translation API based on item_code and language metadata
#
# Author: MHKolahi@gmail.com
# In collaboration with GPT4 Chat Assistant: Bahram
# =============================================================
from fastapi import (
    APIRouter,
    Depends,
    Query
)
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from core.database import get_async_session
from general.translation.models import (
    TranslationDictionary
)
from core.error_logging import log_runtime_error

router = APIRouter(
    prefix="/utils",
    tags=["translation"]
)

# =============================================================
# Translation Response
# =============================================================
class TranslationResponse(BaseModel):
    translated_text: str

# =============================================================
# Manual Translation Test
# =============================================================
@router.get(
    "/test-translation"
)
async def test_translation(
    db: AsyncSession = Depends(
        get_async_session
    )
):
    stmt = (
        select(
            TranslationDictionary.translated_text
        )
        .where(
            TranslationDictionary.item_code ==
            "login.title",
            TranslationDictionary.language_code ==
            "en"
        )
        .limit(1)
    )

    result = await db.execute(
        stmt
    )

    translated_text = (
        result.scalar_one_or_none()
    )

    return {
        "status":
            (
                "Found"
                if translated_text
                else "Not Found"
            ),
        "translated_text":
            translated_text or None
    }

# =============================================================
# Translation API
# =============================================================
@router.get(
    "/translate",
    response_model=TranslationResponse
)
async def get_translation(
    item_code: str = Query(
        ...,
        description="Translation item code"
    ),
    language_code: str = Query(
        "en",
        description="Language code"
    ),
    db: AsyncSession = Depends(
        get_async_session
    )
):
    stmt = (
        select(
            TranslationDictionary.translated_text
        )
        .where(
            TranslationDictionary.item_code ==
            item_code,
            TranslationDictionary.language_code ==
            language_code
        )
        .limit(1)
    )

    result = await db.execute(
        stmt
    )

    translated_text = result.scalar_one_or_none()

    if not translated_text:
        await log_runtime_error(
            error_code="TRANSLATION_NOT_FOUND",
            user_message="A translation entry is missing from the translation dictionary.",
            error_text=(
                f"Missing translation: item_code={item_code!r}, "
                f"language_code={language_code!r}"
            ),
            severity="WARNING",
            error_type="MISSING_TRANSLATION",
            user_action="Add the missing item_code and language_code entry to pulsar.translation_dictionary.",
            module_name="TRANSLATION",
            component_name="translation_dictionary",
            file_name="backend/general/translation/routes.py",
            function_name="get_translation",
            operation_name="LOOKUP",
            request_method="GET",
            request_path="/utils/translate",
            schema_name="pulsar",
            table_name="translation_dictionary",
            parameters={
                "item_code": item_code,
                "language_code": language_code,
            },
        )

    return {
        "translated_text": translated_text or item_code
    }

# =============================================================
# Important Learning Points
# =============================================================
# 1. Translation lookup is driven by item_code + language_code.
# 2. TranslationDictionary remains the source of translated text.
# 3. Language behavior is defined independently by language metadata.
# 4. Missing translations fall back to item_code.
# 5. No language-specific UI behavior is implemented here.
# 6. This route does not interpret primary_key.
# 7. This route does not interpret where_clause.
# 8. This route does not create or resolve parm[n].