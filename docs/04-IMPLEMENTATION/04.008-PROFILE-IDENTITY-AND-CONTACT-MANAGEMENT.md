# Profile Identity and Contact Management

## Purpose

This implementation provides separate, authenticated editors for personal identity and organization profile identity. Both editors use the shared identity and JSONB contact structures introduced by `SQL/profile_identity_credentials_foundation.sql`.

## User Experience

### Personal Identity

Route: `/profile`

The authenticated user can maintain:

- Account full name in `pulsar.t_user.c_user_full_name`.
- First name, last name, date of birth, national identifier, and description in `pulsar.t_profile_identity`.
- Multiple postal addresses and communication channels in `pulsar.t_profile_contact_info.c_contact_data`.

The account email remains read-only because it is the authentication identifier.

### Organization Profile Identity

Route: `/profile/governance`

An active profile OWNER or ADMIN can maintain:

- Legal organization name.
- Legal national identifier.
- Economic code and registration number/date.
- Organization description.
- Multiple organization addresses and communication channels.

The same page retains profile membership administration and access-request workflows.

## API Contract

Personal identity:

- `GET /profile/identity/me`
- `PUT /profile/identity/me`
- `GET /profile/identity/me/contact`
- `PUT /profile/identity/me/contact`
- `PATCH /profile/identity` for the account display name.

Organization identity:

- `GET /profile/{profile_id}/identity`
- `PUT /profile/{profile_id}/identity`
- `GET /profile/{profile_id}/contact`
- `PUT /profile/{profile_id}/contact`

All endpoints derive the acting user from the authenticated session. Personal endpoints do not accept a target user identifier. Organization endpoints verify active OWNER/ADMIN membership against `t_profile_user`; client-provided profile identifiers are never treated as proof of authorization.

## Data and Validation

- Identity records use the shared `t_profile_identity` table with a constrained subject type.
- Addresses and contacts are stored as JSONB, with API-level shape and length validation.
- Contact types are allow-listed: PHONE, MOBILE, EMAIL, WEBSITE, OTHER.
- Organization identity endpoints reject personal-only fields.
- Personal identity endpoints reject organization-only fields.
- Account email and membership roles are not editable through these forms.

## Deployment

Apply the following SQL files in order if they have not already been applied:

1. `SQL/profile_identity_credentials_foundation.sql`
2. `SQL/profile_identity_editor_translations.sql`

The existing personal identity and profile governance translation files remain required for their original screens.

## Verification

Run from the backend directory:

```bash
./venv/bin/python -m pytest tests/test_profile_identity_search.py tests/test_navigation_routes.py -v
```

Run from the frontend directory:

```bash
yarn build
```

The implementation commit is not a substitute for running these commands against the local database and environment. The foundation migration must be applied before using the new identity and contact endpoints.

## Scope Boundary

Document type administration, binary document upload, and the commercial-system document review inbox are separate workflow capabilities. The current schema contains document metadata and review tables, but no verified platform-wide file upload/storage contract was found during this implementation. The identity editors therefore do not invent a file-upload mechanism or store binary files in these JSONB records.
