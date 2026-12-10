# Flutter Application (`lib/`)

This directory contains the DukaanOS mobile application written in Dart and Flutter. It owns presentation and client-side coordination; trusted financial rules, authorization, and privileged integrations remain on the backend.

## Architectural approach

Use a feature-first structure with MVVM and repository boundaries:

- **View:** Flutter widgets that render state and forward user actions. Keep widgets focused on presentation.
- **ViewModel:** owns screen state, coordinates use cases or repositories, and exposes loading, success, empty, and error states.
- **Repository:** provides a stable interface for reading and writing feature data and coordinates data sources.
- **Service:** wraps a specific external or infrastructure capability, such as Supabase access, file selection, or an API client.
- **Use case/domain service:** captures reusable business workflows when they are complex enough to justify a separate domain layer.

Do not put invoice, ledger, stock-posting, or authorization rules inside widgets.

## Suggested structure

```text
lib/
├── main.dart
├── app/
│   ├── app.dart
│   ├── router.dart
│   ├── theme.dart
│   └── app_providers.dart
├── core/
│   ├── config/
│   ├── constants/
│   ├── errors/
│   ├── services/
│   ├── utils/
│   └── widgets/
├── features/
│   ├── auth/
│   ├── dashboard/
│   ├── orders/
│   ├── suppliers/
│   ├── ledger/
│   └── shelf_audit/
└── shared/
    ├── models/
    ├── providers/
    └── widgets/
```

Adjust this structure only when there is a clear reason and record consequential changes in the architecture decision log.

## Dependency direction

Prefer dependencies flowing from presentation toward domain abstractions and data implementations:

```text
View → ViewModel → Repository interface → Repository implementation → Data source/service
```

Keep feature modules from importing another feature's private implementation files. Share stable types and reusable UI through explicit shared interfaces or common modules.

## State and navigation

- Use the project-approved Provider setup for state management and dependency injection.
- Use `go_router` for route definitions, redirects, and guarded navigation.
- Keep authentication and business-membership checks consistent between routes and backend authorization. A route guard is not a security boundary.
- Model async screen states explicitly; do not leave stale data displayed as though a failed refresh succeeded.

## Data and security boundaries

- The client may use only public client configuration intended for mobile use.
- Never ship service-role keys, Gemini secrets, Meta tokens, or privileged database credentials in the app.
- Treat all client input as untrusted and validate it again on the backend.
- Treat AI extraction as untrusted draft data requiring review.
- Do not trust a locally calculated balance or stock quantity as authoritative.

## Code quality

- Prefer immutable model objects and explicit types.
- Avoid untyped `dynamic` outside narrow parsing boundaries.
- Centralize date, currency, and error presentation rules.
- Use exact decimal representations for money; never rely on `double` for authoritative calculations.
- Add unit tests for ViewModels and domain logic, widget tests for important UI states, and integration tests for critical user journeys.
- Run `dart format .`, `flutter analyze`, and `flutter test` before submitting changes.
