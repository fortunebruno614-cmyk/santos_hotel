# Firebase Authentication (Google sign-in)

Santo keeps its existing signed-cookie session system. Firebase is used **only**
to prove a Google identity; the app still issues and validates its own `session`
JWT, so `src/proxy.ts`, the access map, `requireGuest`, and audit logging work
unchanged.

## Flow

1. The visitor clicks **Continue with Google** (`src/components/auth/google-sign-in-button.tsx`).
2. Firebase opens the Google popup and returns a Firebase user with local
   persistence enabled (`src/lib/firebase/client.ts`).
3. The browser sends the Firebase **ID token** to `POST /api/auth/firebase`.
4. The server verifies it with Google's public JWKS (`src/server/auth/firebase.ts`):
   RS256 signature, `aud`/`iss` = the configured project, a verified email, and
   the `google.com` provider.
5. The server finds/creates a `Guest` row and calls the existing
   `setSessionCookie()`. The httpOnly `session` cookie is the app session.
6. `FirebaseSessionSync` restores that cookie after a browser restart if the
   7-day cookie expired but Firebase still has the Google user.

### Staff & admin console (separate door)

`/staff/login`, `/h/[orgSlug]/login` and `/platform/login` show the same button,
but it posts to `POST /api/auth/firebase/staff`
(`src/components/auth/staff-google-sign-in-button.tsx`):

1. The token is verified exactly as above, then matched to an **existing**
   active `users` row (`src/server/auth/firebase.ts:signInStaffWithFirebase`).
   Google sign-in never creates a staff account — an administrator must add the
   person first (`/admin/users` or the platform console).
2. The first Google sign-in binds `users.firebase_uid` to that row
   (`auth_provider = 'google'`). Later sign-ins must present the same uid.
3. The portal decides the requirement: the tenant door needs an ACTIVE
   organization membership (the `/h/[orgSlug]` door needs that specific
   organization), the platform door needs a `platform_role`.
4. The server issues the same signed `session` cookie as password sign-in, so
   `proxy.ts`, the access map, tenancy checks and audit logging are unchanged.

Password sign-in keeps working for every account; Google is an additional way in,
not a replacement.

Sign-out clears Firebase first, then the app cookie through the audited
`logout` server action (`src/components/auth/sign-out-button.tsx`).

## Setup

1. Firebase console → **Authentication** → Sign-in method → enable **Google**.
2. Authentication → Settings → **Authorized domains** → add `localhost` and the
   production host.
3. Public web config is read from `NEXT_PUBLIC_FIREBASE_*` (see `.env.example`).
   The `santos-hotel-final` defaults are built into
   `src/lib/firebase/config.ts`, so local development works immediately.

No Firebase Admin SDK or service-account key is required.

## Data model

The migration `20261109000000_firebase_google_auth` adds to `guests`:

- `firebase_uid` — unique; links the Google identity to one guest.
- `avatar_url` — Google profile picture.
- `auth_provider` — `google` for linked accounts.

An existing password guest with the same **verified** Google email is linked,
not duplicated. A guest already linked to a different Firebase uid is rejected
(`identity_conflict`) rather than silently overwritten.

The migration `20261122120000_staff_google_auth` adds the same link to `users`:

- `firebase_uid` — unique; links the Google identity to one staff/admin account.
- `auth_provider` — `google` once the account has used the Google button.

Staff accounts are never created by Google sign-in. An administrator provisions
the row first, and the first Google sign-in binds the uid to it.

## Error handling

Both endpoints return `{ ok: false, error }` with a specific HTTP status:

| Code | Status | Meaning |
| ---- | ------ | ------- |
| `invalid_body` | 400 | Missing/oversized token or wrong content type |
| `invalid_token` | 401 | Bad signature, issuer, audience, subject |
| `email_unverified` | 403 | Google email not verified |
| `provider_not_allowed` | 403 | Not a Google Firebase sign-in |
| `account_disabled` | 403 | Guest/User `is_active = false` |
| `signup_disabled` | 403 | New guests blocked by `GUEST_ACCOUNTS_ENABLED=false` |
| `staff_account` | 403 | Staff e-mail used at the guest door; use staff sign-in |
| `not_provisioned` | 403 | Staff door: no active `users` row uses this Google e-mail |
| `no_membership` | 403 | Staff door: no active membership (or the wrong organization) |
| `not_operator` | 403 | Platform door: the account has no `platform_role` |
| `identity_conflict` | 409 | Email linked to another Firebase identity |
| `rate_limited` | 429 | Shared login throttle (5-minute window) |
| `server_error` | 500 | Unexpected failure (details are not leaked) |

The guest button translates these via `auth.google.error.*` dictionary keys; the
console buttons use plain English copy (`staff-google-sign-in-button.tsx`).

## Deliberate boundaries

- The guest door (`/api/auth/firebase`) still refuses staff e-mails, so a
  social login can never mint an admin console session by accident.
- The staff door (`/api/auth/firebase/staff`) only issues **staff** sessions and
  never creates accounts: no Google user can self-promote into the console.
- Registration still respects `GUEST_ACCOUNTS_ENABLED`; the Google button is
  hidden on `/signup` when guest accounts are disabled.
- The APIs check `Origin`, require JSON, cap token length, use separate throttle
  buckets (guest vs staff), and reuse the existing audit trail.
