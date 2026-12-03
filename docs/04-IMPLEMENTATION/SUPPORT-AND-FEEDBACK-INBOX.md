# Support and Feedback Inbox

**Status:** Initial implementation committed; database deployment and runtime verification remain pending.

## Purpose

The Support & Feedback Inbox is an asynchronous, email-like reporting channel between PULSAR users and the support team. It is intentionally not a chat module.

- A user submits one text report and may attach one image.
- A support operator records one formal text response and may attach one image.
- The report lifecycle is tracked independently from the user's seen/archive state.
- There is no presence, typing indicator, real-time conversation, or requirement for an immediate response.

A follow-up that requires another support cycle should be submitted as a new report. The response table enforces one formal response per report.

## Database

Apply `SQL/support_feedback_inbox.sql` to the PULSAR database.

Tables:

- `pulsar.t_support_request`: report owner, page context, report text, and operational status.
- `pulsar.t_support_response`: one formal response per report.
- `pulsar.t_support_attachment`: image bytes and metadata for either the report or response.
- `pulsar.t_support_user_state`: per-owner seen and archive timestamps.
- `pulsar.t_support_event`: lifecycle event history.

Supported image types are PNG, JPEG, and WEBP. The server validates the declared MIME type against the file signature and limits each image to 8 MB.

The migration adds the system permission `SUPPORT.INBOX.VIEW`. After applying the SQL, grant this permission to the support operators through PULSAR Permission Management. Ordinary authenticated users can submit reports and read only their own reports.

## API

All endpoints are under `/support` and require JWT authentication.

| Method | Endpoint | Purpose |
|---|---|---|
| POST | `/requests` | Submit a report and optional image |
| GET | `/requests` | List the caller's non-archived reports |
| GET | `/requests/{request_id}` | Read a report and its response |
| POST | `/requests/{request_id}/seen` | Mark the owner's response as seen |
| POST | `/requests/{request_id}/archive` | Archive the report for its owner |
| GET | `/unread-count` | Return the caller's unread response count |
| GET | `/inbox` | List reports for authorized support operators |
| POST | `/requests/{request_id}/response` | Record the single formal support response |
| PATCH | `/requests/{request_id}/status` | Change the support operational status |
| GET | `/attachments/{attachment_id}` | Read an image after ownership/permission validation |

Operational statuses: `OPEN`, `IN_PROGRESS`, `ANSWERED`, `CLOSED`.

Seen and archive state belongs to the report owner and does not change the support team's operational status.

## Frontend behavior

The global toolbar exposes Support & Feedback to authenticated users and Support Inbox only to users with `SUPPORT.INBOX.VIEW`.

- Users can submit a report from any page.
- Clipboard images can be pasted with Ctrl+V / Cmd+V.
- When the report panel opens, the frontend attempts to prepare a page screenshot. The screenshot is shown as a preview and is not sent until the user submits the report. Form controls and the global toolbar are excluded from the capture.
- The user can remove the generated screenshot or replace it by pasting another image.
- The toolbar badge shows the user's unread response count without opening a popup or interrupting the workflow.

The frontend uses `html2canvas`; install frontend dependencies after pulling the change.

## Privacy and security

- User identity is taken from the authenticated JWT-backed account, not from submitted form fields.
- Report ownership is enforced on list, detail, seen, archive, and attachment access.
- Support inbox and response operations require the system-level `SUPPORT.INBOX.VIEW` permission.
- Page context sent by the toolbar is deliberately limited to route/page metadata; record values and form values are not included.
- Screenshot capture excludes form controls, but visible page content can still contain business data. The user must review the screenshot preview and remove it when it contains information that should not be shared.

## Verification boundary

The source implementation and route registration are present in the repository. The SQL has not been applied to a live database in this work item, and backend/frontend runtime tests have not yet been executed. Treat deployment as pending until the migration is applied and the smoke tests below pass.

## Smoke tests

1. Apply the SQL migration and verify all five tables and the permission definition.
2. Grant `SUPPORT.INBOX.VIEW` to one support operator.
3. Submit a text-only report as an ordinary user.
4. Submit a report with a pasted PNG/JPEG/WEBP image.
5. Verify the report is visible to the support operator and not to another ordinary user.
6. Record a text-only response and a response with an image.
7. Verify the owner sees the response, the unread badge increments before viewing, and the seen timestamp is recorded after viewing.
8. Archive the report and verify it no longer appears in the default user list.
9. Verify an unauthorized user cannot read another user's report or attachment.
10. Verify unsupported MIME types, invalid image signatures, and images larger than 8 MB are rejected.
