# PULSAR Security and Authorization Model

**Document ID:** PULSAR-SEC-001  
**Status:** Source-aligned security architecture reference.

## 1. Purpose
This document describes the authorization boundaries used by PULSAR. User identity, page access, and system permissions are separate concepts. Frontend visibility is never proof of authorization.

## 2. Security layers
1. **Authentication:** establishes the caller identity. Backend routes derive the user from the authenticated session/JWT; client-supplied user IDs are not authoritative.
2. **Page access:** pulsar.t_page_usracc determines whether a user may view or perform page-level CRUD and other page capabilities.
3. **System permission:** pulsar.t_permission defines reusable permission identities; pulsar.t_permit_usracc records user grants, scope, validity, and lifecycle.
4. **Capability visibility:** a capability permission may enable entry to a management tool, but does not automatically authorize every operation performed by that tool.
5. **Operation enforcement:** the backend revalidates the exact required page access and permission for each protected request.

## 3. Permission catalog and assignments
pulsar.t_permission is the unique catalog. permission_code is its stable business identifier and permission_id is its internal key.

pulsar.t_permit_usracc references the catalog through numeric permission_id. It records the target user, optional page_key, explicit global confirmation, active state, validity interval, and grant/revocation audit information.

A page-scoped grant uses a non-NULL page_key referencing pulsar.dynamic_page and must not be interpreted as global.

A global grant is valid only when both conditions hold:
- page_key IS NULL
- global_confirmed IS TRUE

A NULL page key without explicit confirmation must not authorize a global operation. The confirmation is a second safeguard against accidental global grants.

## 4. Capability permissions versus operation permissions
A management capability permission controls access to the relevant management entry point. It does not replace the permission required for the underlying operation.

| Capability | Entry-point permission | Additional operation boundary |
|---|---|---|
| Permission Management | SECURITY.PERMISSION.MANAGE | SECURITY.PERMISSION.GRANT in the relevant scope |
| Renderer Access Management | RENDERER.ACCESS.MANAGE | SECURITY.PERMISSION.GRANT for the target scope |
| External Component Management | EXTERNAL_COMPONENT.MANAGE | Independent page view/update flags for the manager page |
| Navigation Management | NAVIGATION.MANAGE | Page-view grants remain independently enforced by navigation/runtime |

System-wide capability permissions are intended to be explicitly confirmed GLOBAL grants. Their presence does not grant access to the pages or records managed by the tool.

## 5. Backend enforcement
Frontend visibility is a usability feature, not a security boundary. Every protected backend endpoint must independently verify authenticated identity, active and currently valid page access where required, active and currently valid permission grant, correct scope, and operation-specific conditions.

Permission checks must use the numeric permission_id relationship from assignment to catalog. permission_code remains the stable catalog key, not a column on the grant record.

## 6. Lifecycle and audit
Grant revocation/deactivation should preserve the historical assignment record and audit context. Duplicate active assignments must be prevented at the appropriate scope. Changes to global authorization require deliberate review and verification.

## 7. Verification checklist
- Confirm caller identity is derived from authentication.
- Test missing, inactive, expired, and wrong-scope grants.
- Test NULL page_key with global_confirmed = FALSE is denied.
- Test confirmed GLOBAL grants separately from page-scoped grants.
- Verify frontend-hidden actions are rejected by direct backend requests.
- Verify capability permission does not bypass the operation permission.
- Verify assignment joins use permission_id.

## References
- NIST SP 800-218, Secure Software Development Framework: https://csrc.nist.gov/pubs/sp/800/218/final
- OWASP Application Security Verification Standard 5.0: https://asvs.owasp.org/
- OWASP Authorization Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Authorization_Cheat_Sheet.html
