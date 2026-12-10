# Karobaar (کاروبار)

**AI-powered retail & wholesale shop operations assistant built with Flutter.**

Karobaar helps small retailers and wholesalers manage everyday operations—from converting English/Urdu customer DMs into invoices, detecting supplier price hikes, and tracking customer credit (*udhaar*) risk, to drafting bulk reorder RFQs and chatting with a live-context Gemini AI assistant.

---

## Features

1. **Animated Splash Screen** (`lib/screens/splash_screen.dart`)
   - Lottie-powered Karobaar intro screen with smooth transition to the main workspace.
2. **DM Order-to-Invoice Automator** (`lib/services/dm_order_parser.dart`, `lib/services/dm_automator_controller.dart`)
   - Parses English and Urdu customer messages into structured, reviewable draft orders and posts invoices.
3. **Invoices & Receipts** (`lib/screens/home_screen.dart`, `lib/screens/invoice_receipt_dialog.dart`, `lib/services/karobar_store.dart`)
   - Tracks sales, collections, receivables (*udhaar*), and generates invoice receipts.
4. **Supplier Bill & Price-Hike Detector** (`lib/screens/supplier_bill_tab.dart`, `lib/services/supplier_bill_detector.dart`)
   - Flags supplier unit-price increases and calculates extra cost impact.
5. **Smart Reorder & Negotiation** (`lib/screens/reorder_tab.dart`, `lib/services/reorder_negotiation_engine.dart`)
   - Tracks stock levels vs. targets, surfaces reorder urgency, drafts bulk RFQs, and handles restocking.
6. **Customer Credit (*Udhaar*) Ledger & Risk Engine** (`lib/screens/ledger_risk_tab.dart`, `lib/services/credit_risk_engine.dart`)
   - Scores overdue credit profiles with explainable risk reasons and runs auto-reminder sweeps.
7. **Karobaar AI Chatbot** (`lib/screens/ai_chat_screen.dart`, `lib/services/gemini_business_service.dart`)
   - Connects to the Google Gemini REST API (`gemini-2.5-flash`, `gemini-2.5-pro`) and injects live `KarobarStore` business metrics into every prompt.

---

## Tech Stack

- **Framework:** Flutter / Dart (`sdk: ^3.14.0`)
- **UI:** Material 3 (`material_ui`), custom dark violet & gold theme (`lib/theme/karobar_theme.dart`)
- **State Management:** `provider`
- **Networking & Storage:** `http`, `shared_preferences`
- **Animations:** `lottie`

---

## Project Structure

```text
karobar-Hackathon/
├── assets/
│   ├── animations/
│   └── images/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   └── karobar_models.dart
│   ├── screens/
│   │   ├── ai_chat_screen.dart
│   │   ├── home_screen.dart
│   │   ├── invoice_receipt_dialog.dart
│   │   ├── ledger_risk_tab.dart
│   │   ├── reorder_tab.dart
│   │   ├── splash_screen.dart
│   │   └── supplier_bill_tab.dart
│   ├── services/
│   │   ├── ai_chat_controller.dart
│   │   ├── credit_risk_controller.dart
│   │   ├── credit_risk_engine.dart
│   │   ├── dm_automator_controller.dart
│   │   ├── dm_order_parser.dart
│   │   ├── gemini_business_service.dart
│   │   ├── karobar_store.dart
│   │   ├── reorder_controller.dart
│   │   ├── reorder_negotiation_engine.dart
│   │   ├── supplier_bill_detector.dart
│   │   └── supplier_detector_controller.dart
│   ├── theme/
│   │   └── karobar_theme.dart
│   └── widgets/
│       └── karobar_widgets.dart
├── test/
│   └── widget_test.dart
├── dukaanos_readmes/        # Product & architecture planning docs
└── pubspec.yaml
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** (`3.50.x` / Dart `^3.14.0`) added to your `PATH`
- **Windows:** Enable **Developer Mode** (`start ms-settings:developers`) so Flutter can create plugin symlinks
- **Target environment:**
  - **Web (Chrome/Edge):** Ready out of the box
  - **Windows desktop:** Requires Visual Studio with the *Desktop development with C++* workload
  - **Android:** Requires Android Studio / Android SDK

### Run the App

```bash
cd karobar-Hackathon
flutter pub get
flutter run -d chrome
```

*(Replace `-d chrome` with `-d windows` or an Android device ID if those toolchains are installed.)*

### Using Karobaar AI Chat

1. Tap the **AI Chat** button (floating button or top-right sparkle icon).
2. Enter your **Google Gemini API key** when prompted in the app.
3. Ask questions about your live sales, overdue *udhaar*, supplier price hikes, or stock reorders.

> **Note:** For hackathon/demo convenience, the Gemini API key is configured in-app on the client. For production deployment, move AI calls to a secure backend as outlined in [`dukaanos_readmes/`](dukaanos_readmes/README.md).

---

## Verification & Testing

```bash
flutter analyze
flutter test
```

- `flutter analyze` — static analysis & lints
- `flutter test` — unit & widget tests in `test/widget_test.dart`
