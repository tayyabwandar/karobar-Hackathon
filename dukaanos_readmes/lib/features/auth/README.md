# Authentication and Business Access (`features/auth/`)

This feature manages user sign-in and the user's relationship to one or more businesses. It is responsible for presenting authentication state and selecting an authorized business context; backend Row Level Security remains the final access-control boundary.

## Product responsibilities

- Sign in and sign out using the configured Supabase Auth methods.
- Restore and observe the current authentication session.
- Present appropriate states for signed-out, loading, signed-in, and expired sessions.
- Retrieve the businesses and memberships available to the authenticated user.
- Support the initial owner/admin and staff permission model.
- Handle invitation or membership onboarding if included in the approved PRD.
- Provide a safe business-selection flow if a user belongs to multiple businesses.

## Suggested structure

```text
auth/
├── data/
│   ├── models/
│   ├── repositories/
│   └── services/
├── domain/
│   ├── entities/
│   ├── repositories/
│   └── use_cases/
└── presentation/
    ├── screens/
    ├── viewmodels/
    └── widgets/
```

## Security requirements

- Never trust a business ID merely because it was selected in the UI.
- Every backend request must be authorized against the authenticated user and business membership.
- Enforce role and business access using Supabase RLS and server-side checks.
- Do not store passwords or privileged tokens in application preferences.
- Handle session expiry and revoked membership gracefully.
- Ensure sign-out clears sensitive in-memory business data and cached views.

## Acceptance criteria

- A valid user can sign in and sign out.
- An invalid or expired session is handled without exposing protected screens or data.
- A user can access only businesses for which they have valid membership.
- Staff permissions do not expose owner-only operations.
- Switching business context refreshes or invalidates business-scoped data.
- Database tests prove that one business cannot read or modify another business's records.

## Testing

Test authentication state transitions, session restoration, sign-out, business selection, membership changes, role-based UI behavior, and backend RLS policies. UI hiding alone is not proof of authorization.
