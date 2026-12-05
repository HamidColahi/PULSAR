# Pali Avatar Portrait

## Purpose

Use a supplied portrait image for the Pali Analyst digital avatar while keeping presentation selection and image configuration metadata-driven.

## Runtime behavior

- The active default presentation remains selected through the existing AI Avatar definition mapping.
- The presentation metadata field `visual.image_url` supplies the portrait URL.
- `AIAvatarPanel.vue` renders that image in both the panel header avatar and the welcome portrait.
- If the metadata field is absent or invalid, the existing SVG avatar remains as a fallback.
- The image URL is restricted to a same-origin absolute path; external URLs and path traversal are rejected.
- Existing avatar animation state, chat behavior, and presentation controls remain unchanged.

## Asset placement

The approved, optimized portrait is committed at `frontend/public/avatars/pali.webp`. The frontend serves this file as `/avatars/pali.webp`.

## Database configuration

Run `SQL/pali_avatar_image.sql`. The migration updates only the active default presentation mapped to `PULSAR_ANALYST` under Avatar Manager 5. It preserves all existing `visual` metadata and adds `image_url`.

The migration deliberately fails unless exactly one matching default presentation is updated. Resolve any metadata ambiguity before retrying.

## Verification

1. Confirm `frontend/public/avatars/pali.webp` is present after pulling the branch.
2. Run the SQL migration and confirm it completes without error.
3. Restart the backend and rebuild/restart the frontend as required by the local workflow.
4. Open Pali Analyst and verify the header portrait and welcome portrait.
5. Remove `visual.image_url` temporarily in a non-production test to verify the SVG fallback.
6. Confirm chat, loading/idle animation classes, drag, resize, and close behavior remain intact.

## Architecture trace

AI Avatar definition -> active default presentation mapping -> `t_ai_presentation.c_definition.visual.image_url` -> `useAIAvatarDefinition` -> `AIAvatarPanel.vue` image rendering.

The portrait is a presentation asset, not a model/provider setting. It does not change Pali's model, prompts, policies, or runtime context.
