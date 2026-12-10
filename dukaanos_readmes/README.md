# DukaanOS

**AI-powered retail and wholesale operations for everyday shop management.**

DukaanOS is a Flutter mobile application concept for small retailers and wholesalers, with an initial focus on workflows common to Pakistani businesses. It brings order capture, invoicing, supplier-price monitoring, customer credit (*udhaar*), inventory visibility, and expiry auditing into one application.

> **Project status:** This repository is being developed in milestones. Features described here are product goals and design guidance; a feature should only be considered complete when its implementation and tests have been verified.

## Product modules

1. **DM/WhatsApp order-to-invoice** — turn a pasted or integrated customer message into a reviewable draft order, then create an invoice after approval.
2. **Supplier bill and price-change detector** — extract supplier invoice details, normalize comparable units, and flag possible purchase-price increases.
3. **Customer credit ledger** — track credit sales, payments, balances, overdue amounts, and explainable attention indicators.
4. **Shelf-photo and expiry auditor** — analyze visible shelf information, present uncertain detections for review, and track expiry by inventory lot.
5. **Smart reorder and supplier negotiation (stretch goal)** — recommend replenishment quantities and draft supplier messages using verified sales and price history.

## Proposed technology

| Area | Technology |
|---|---|
| Mobile client | Flutter / Dart |
| UI | Material 3 |
| App architecture | Feature-first MVVM with repositories and services |
| State management | Provider |
| Navigation | go_router |
| Backend | Supabase |
| Database | PostgreSQL |
| Authentication | Supabase Auth |
| File storage | Supabase Storage with private access |
| Server-side integration | Supabase Edge Functions and PostgreSQL functions |
| AI | Gemini through a trusted server-side integration |
| Messaging | WhatsApp Cloud API through a backend adapter |
| Testing | flutter_test, integration_test, database and security tests |

Confirm package versions and service capabilities against current official documentation before adding dependencies or implementing integrations.

## Repository map

```text
.
├── README.md
├── docs/                 # PRD, architecture, plan, decisions and test strategy
└── lib/
    ├── core/             # Shared infrastructure and reusable building blocks
    └── features/
        ├── auth/
        ├── dashboard/
        ├── orders/
        ├── suppliers/
        ├── ledger/
        └── shelf_audit/
```

The folder-level README files explain the responsibilities and boundaries of each area. The final folder structure may evolve as the approved architecture is implemented.

## Getting started

### Prerequisites

- Flutter SDK compatible with the project's pinned version.
- Dart SDK provided by that Flutter installation.
- Android Studio or another configured Android SDK installation for Android builds.
- A Supabase project for backend integration.
- Gemini credentials and Meta WhatsApp credentials only when the corresponding real integrations are configured.

### Initial setup

1. Clone the repository.
2. Check out the project-approved branch.
3. Confirm the Flutter SDK version used by the team.
4. Run `flutter pub get` after `pubspec.yaml` has been created.
5. Configure local environment values using the project's approved configuration approach.
6. Run `dart format .` and `flutter analyze`.
7. Run `flutter test`.
8. Launch the app with `flutter run` on a configured emulator or device.

The exact setup commands and required configuration keys must be documented once the application scaffold and backend environments exist. Do not commit credentials or real customer data.

## Environment and secrets

- Never embed Gemini API keys, Meta access tokens, Supabase service-role keys, or other privileged credentials in Flutter source code.
- The mobile app may use only the Supabase project URL and publishable/anonymous client key intended for client use, protected by correct Row Level Security policies.
- Keep privileged operations and third-party secrets in server-side environment configuration.
- Maintain an `.env.example` or equivalent template containing placeholder names only; never include actual secrets.

## Core correctness rules

- A model-generated extraction is a **draft**, not an approved business transaction.
- The shopkeeper must review and approve orders, supplier bills, and shelf-audit adjustments before posting them.
- Product prices and customer balances must come from trusted records, not AI guesses.
- Calculate authoritative money values with exact decimal arithmetic and PostgreSQL `NUMERIC`, not binary floating-point arithmetic.
- Post a sale, its stock movements, and its ledger entry atomically.
- Post payments atomically and prevent duplicate submissions.
- Preserve financial history; correct posted mistakes with traceable reversal or adjustment entries.
- Enforce business-level data isolation in the database with tested Row Level Security policies.
- Distinguish visible shelf counts from total on-hand stock.
- Clearly label simulated messaging and demo data. Never report a demo message as delivered by WhatsApp.

## Development workflow

Development is milestone-gated:

1. Complete and review the PRD, architecture, implementation plan, decisions, and test plan.
2. Implement the approved milestone only.
3. Run the relevant static analysis, tests, and manual verification.
4. Record evidence, failures, fixes, and remaining risks.
5. Update `docs/PROGRESS.md`.
6. Stop for team review before starting the next milestone.

A task is not complete merely because code was generated. It is complete only when its acceptance criteria are met and the result has been verified.

## Useful commands

```bash
flutter pub get
 dart format .
flutter analyze
flutter test
flutter build apk --debug
```

Run commands from the Flutter app root. Some commands will become applicable only after the Flutter project scaffold exists.

## Documentation

Start with the files under [`docs/`](docs/README.md). They are the source of truth for requirements, architecture, milestone scope, technical decisions, and verification expectations.

## License

No license has been selected yet. Do not assume this project is open source or redistribute it until the repository owner adds an explicit license.
