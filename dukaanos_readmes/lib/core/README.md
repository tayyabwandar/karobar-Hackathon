# Core Application Infrastructure (`lib/core/`)

`core/` contains cross-cutting infrastructure used by multiple DukaanOS features. It must not become a dumping ground for feature-specific business logic.

## Responsibilities

Potential contents include:

- App configuration and environment access.
- Shared constants and formatters.
- Common error and result types.
- Logging abstractions that avoid sensitive data.
- Supabase client initialization.
- Connectivity and retry helpers where appropriate.
- Shared UI primitives and design tokens.
- Common file validation helpers.
- Permission and device capability wrappers.

## Suggested structure

```text
core/
├── config/
├── constants/
├── errors/
├── services/
├── utils/
└── widgets/
```

## Boundaries

- Core utilities should be generic and reusable by more than one feature.
- Do not place order-specific, supplier-specific, ledger-specific, or shelf-audit-specific rules here.
- Do not make direct network calls from shared UI widgets.
- Keep external packages behind small wrappers when that reduces coupling or makes testing easier.
- Avoid premature abstractions. Add a shared utility when there is a real repeated need.

## Configuration and secrets

The Flutter app may contain the Supabase URL and client-side publishable/anonymous key intended for mobile clients. These values do not replace database security: RLS must be enabled and tested.

Never store privileged credentials in this directory or in any bundled asset. Gemini and WhatsApp credentials must remain server-side. Do not log access tokens, passwords, full customer conversations, private receipt contents, or other sensitive data.

## Error handling

Use consistent, user-safe error presentation. Keep technical details in appropriately protected development logs, but do not expose stack traces or secret values to the user. Distinguish validation errors, permission errors, network failures, unavailable integrations, and unexpected server failures.

## Testing expectations

- Unit-test formatters, validators, result types, and retry behavior.
- Test configuration failure paths without requiring production credentials.
- Verify logs redact sensitive fields.
- Test shared widgets in loading, empty, disabled, and error states.
