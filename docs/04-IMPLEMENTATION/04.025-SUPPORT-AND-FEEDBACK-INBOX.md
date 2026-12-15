# Support and Feedback Inbox

**Status:** Implemented; database deployment and the core user/support workflows were executed and confirmed by the project owner. The page-specific toolbar status-color enhancement is committed but still requires a local frontend build and runtime verification.
**Scope:** PULSAR asynchronous support reporting. This subsystem is not a chat module.
**Implementation branch:** `feature/colony-deterministic-guidance`

## 1. Purpose and interaction model

The Support & Feedback Inbox provides a low-interruption, email-like channel between authenticated PULSAR users and the support team.

The interaction is intentionally asynchronous:

- A user submits a textual report and may attach an image.
- A support operator reviews the report and records one formal textual response, optionally with an image.
- The user can later review the response, mark it as seen through the normal viewing workflow, and archive the report.
- Operational status and the report owner's seen/archive state are separate concerns.

This feature is **not chat**. It does not provide live messaging, presence, typing indicators, or a continuous conversation stream. A new support cycle should be submitted as a new report; the response data model permits one formal response per report.

## 2. User workflow

1. The authenticated user opens Support & Feedback from the global toolbar.
2. The panel prepares a screenshot of the current application page when possible.
3. The screenshot appears as a preview. It is not uploaded until the user explicitly submits the report.
4. The user may remove the screenshot or paste a different image from the clipboard.
5. The user submits the report text, with an optional image.
6. The support team sees the report in its inbox, reviews the content, and may update its operational status.
7. The support operator records the formal response text and may attach an image.
8. The user opens the report to review the response; the response's seen state is tracked.
9. The user may archive the report. Archiving affects the owner's report list, not the support lifecycle status.

## 3. Database model

Apply `SQL/support_feedback_inbox.sql` to the PULSAR database.

| Table | Responsibility |
|---|---|
| `pulsar.t_support_request` | Report owner, page context, report text, and operational status |
| `pulsar.t_support_response` | One formal support response per report |
| `pulsar.t_support_attachment` | Image bytes and metadata associated with a report or response |
| `pulsar.t_support_user_state` | Per-owner seen and archive timestamps |
| `pulsar.t_support_event` | Lifecycle event history |

Operational statuses:

- `OPEN`: report submitted and awaiting handling.
- `IN_PROGRESS`: support team is handling the report.
- `ANSWERED`: a formal response is available.
- `CLOSED`: support lifecycle is closed.

The report status is distinct from owner-specific state. Seen/archive operations do not change the support team's operational status.

### Attachments

Supported image formats are PNG, JPEG, and WEBP. The backend validates the declared MIME type against the file signature and limits each image to 8 MB.

The migration adds the `SUPPORT.INBOX.VIEW` permission. Grant it through PULSAR Permission Management to support operators who need access to the support inbox and response/status operations.

## 4. Backend API

All endpoints are registered under `/support` and require JWT authentication.

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/requests` | Submit a report and optional image |
| GET | `/requests` | List the caller's non-archived reports |
| GET | `/requests/{request_id}` | Read a report and its response |
| POST | `/requests/{request_id}/seen` | Mark the owner's response as seen |
| POST | `/requests/{request_id}/archive` | Archive the report for its owner |
| GET | `/unread-count` | Return the caller's unread response count |
| GET | `/inbox` | List reports for authorized support operators |
| POST | `/requests/{request_id}/response` | Record the formal support response |
| PATCH | `/requests/{request_id}/status` | Change the support operational status |
| GET | `/attachments/{attachment_id}` | Read an image after ownership/permission validation |

### Authorization boundaries

- User identity is derived from the authenticated JWT-backed account, not from submitted form fields.
- Ordinary users can access only their own reports and attachments.
- Support inbox, response, and status-management operations require `SUPPORT.INBOX.VIEW`.
- The toolbar sends page/route metadata as context; it must not send record values or form values as report context.

## 5. Frontend behavior

The global toolbar exposes Support & Feedback to authenticated users. The Support Inbox entry is shown only when the effective `SUPPORT.INBOX.VIEW` permission is present.

### Report composition and image capture

- Clipboard images can be pasted using Ctrl+V / Cmd+V.
- On opening the report panel, the frontend attempts to capture the `.pulsar-shell` page region using `html2canvas`.
- The capture excludes the support panel, global toolbar, and form controls such as input, textarea, select, and contenteditable elements.
- The screenshot is displayed for review and is not submitted automatically.
- The user can remove the screenshot or replace it with a pasted image.
- Frontend dependency: `html2canvas` (declared in `frontend/package.json`).

**Privacy note:** Excluding form controls does not guarantee that all visible business data is removed from a screenshot. The user must inspect the preview and remove or replace it if it contains information that should not be shared.

### Unread response badge

The global toolbar displays the authenticated user's unread response count. The count is retrieved from `GET /support/unread-count`; it is a passive badge and does not interrupt the user's workflow.

## 6. Page-specific Support icon status

A follow-up enhancement makes the Support & Feedback toolbar icon reflect the status of the current page's report for the currently authenticated user.

The implementation is in `frontend/src/components/top_controls.vue` and reuses the existing `GET /support/requests` endpoint. It filters the caller's reports by exact `page_key` equality with the current page key; no new database table or backend endpoint is introduced.

| Icon state | Meaning |
|---|---|
| Normal/default | No matching report for the current page |
| Orange | A matching report is `OPEN` |
| Red | A matching report is `IN_PROGRESS` |
| Blue | A matching report is `ANSWERED`, whether or not its response has been seen |

If multiple reports exist for the same page, the selection priority is:

1. An unread `ANSWERED` response.
2. `IN_PROGRESS`.
3. `OPEN`.
4. Any other `ANSWERED` report.
5. No matching status.

An unread response is detected from the list response using `answered_at` and `seen_at` (an answer timestamp exists and the seen timestamp is absent).

The page status is refreshed:

- when the toolbar component is mounted;
- every 30 seconds;
- when authentication state changes;
- when the route or resolved page key changes; and
- when the user closes the Support & Feedback panel.

The icon color is an informational cue only. Authorization and access checks remain enforced by the backend; color does not grant access to a report.

## 7. Source files

| Path | Responsibility |
|---|---|
| `SQL/support_feedback_inbox.sql` | Database objects and permission seed |
| `backend/support/__init__.py` | Support package |
| `backend/support/routes.py` | Authenticated support API and access enforcement |
| `backend/main.py` | Support router registration |
| `frontend/src/components/support/SupportFeedbackPanel.vue` | User report panel and support inbox UI |
| `frontend/src/components/top_controls.vue` | Toolbar entry, unread badge, page-specific status color |
| `frontend/package.json` | `html2canvas` dependency |
| `docs/04-IMPLEMENTATION/SUPPORT-AND-FEEDBACK-INBOX.md` | This implementation reference |

## 8. Verification record and remaining checks

### Confirmed by the project owner

- The SQL migration was executed successfully and committed in the database.
- The support panel and the main report/response workflow were exercised by the project owner.
- The user confirmed that the implemented interaction matched the intended email-like, non-chat behavior.
- The frontend dependency installation and production build for the support inbox implementation completed successfully before the page-specific icon-color enhancement.

### Pending verification

The page-specific status-color enhancement is committed to `feature/colony-deterministic-guidance`, but its local build and runtime behavior have not yet been confirmed after that change. Verify it after pulling the latest branch.

Recommended checks:

1. Run `yarn install` and `yarn build` from `frontend/`.
2. Submit a report from a page and verify its icon becomes orange.
3. Change that report to `IN_PROGRESS` in the support inbox and verify the same user's icon on that page becomes red.
4. Add a response and verify the icon becomes blue.
5. Verify the icon state is scoped to the current authenticated user and exact page key; a report on another page must not color the current page's icon.
6. Navigate between pages and verify the icon status refreshes.
7. Verify the periodic refresh updates status without requiring a full page reload.
8. Verify the support inbox remains hidden from users without `SUPPORT.INBOX.VIEW`.
9. Recheck screenshot preview and ensure no sensitive visible data is sent without explicit user review.

## 9. Design constraints

- Keep this subsystem asynchronous and email-like; do not introduce chat semantics.
- Keep one formal response per report. A further support cycle is a new report.
- Keep owner-specific seen/archive state separate from support operational status.
- Keep screenshot capture opt-in at submission time through an explicit preview-and-send workflow.
- Preserve server-side authentication, ownership, and permission checks regardless of frontend visibility or icon styling.
- Update this document whenever the API, schema, lifecycle, security boundaries, or user-facing behavior changes.
