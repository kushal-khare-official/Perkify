# Perkify - Smart SMS Manager for Android

Perkify is an intelligent Android SMS manager that acts as your default SMS app. It uses on-device AI to automatically filter spam, extract deals and coupons from promotional messages, organize them by category, and help you never miss a great offer.

## Features

- **Smart SMS Inbox** — Automatically classifies incoming messages into personal, transactional, promotional, and deal categories using on-device AI.
- **Deal Extraction & Categories** — Extracts brand, coupon code, discount amount, expiry date, and category from promotional SMS. Organizes deals into Food & Dining, Shopping, Travel, Entertainment, Finance, Health, and more.
- **Deal Discovery Dashboard** — Home screen with a savings hero card, expiring-soon carousel, top AI-ranked deals, and a recent deals feed.
- **Expiry & Validity Tracking** — Tracks deal expiration dates and sends local notifications before deals expire.
- **Savings Tracker** — Tracks redeemed deals and shows total savings with charts, category breakdowns, and achievement badges.
- **Personal Message Notifications** — Sends instant notifications for incoming personal messages (from real phone numbers, not corporate senders), with contact name resolution.
- **Contact Name Resolution** — Displays saved contact names instead of raw phone numbers throughout the app.
- **Cloud Backup (Optional)** — Back up messages and deals to Firebase with Google Sign-In.

## Tech Stack

| Layer | Technology |
|---|---|
| **Framework** | Flutter (Dart) |
| **On-device AI (Primary)** | Gemini Nano via ML Kit Prompt API |
| **On-device AI (Fallback)** | MediaPipe LLM Inference (Gemma 2B) |
| **Local Storage** | SQLite (sqflite) |
| **State Management** | Riverpod |
| **Navigation** | GoRouter |
| **Cloud Backend** | Firebase Auth + Cloud Firestore |
| **Notifications** | flutter_local_notifications |
| **Native Bridge** | Kotlin via MethodChannel |

## Architecture

```
lib/
├── core/              # Theme, router, constants, widgets
├── data/
│   ├── database/      # SQLite database, DAOs
│   ├── models/        # Data models (SmsMessage, Deal, SavingsRecord)
│   ├── repositories/  # Repository layer (SMS, Deal, Backup)
│   └── services/      # Platform services (SMS, contacts, notifications, Firebase)
├── features/
│   ├── deals/         # Deal browsing, categories, detail screens
│   ├── home/          # Dashboard with savings hero, deal sections
│   ├── messages/      # SMS inbox with filtering
│   ├── onboarding/    # Default SMS app setup flow
│   ├── savings/       # Savings detail, charts, badges
│   └── settings/      # App settings, AI status
├── ml/                # AI agent, SMS processor, platform bridge
├── providers/         # Riverpod providers (AI, deals, theme, onboarding)
├── app.dart           # App root widget
└── main.dart          # Entry point

android/app/src/main/kotlin/com/example/perkify/
├── MainActivity.kt        # MethodChannel handlers (SMS, AI, contacts, permissions)
├── SmsReceiver.kt         # BroadcastReceiver for incoming SMS
├── SmsStore.kt            # SharedPreferences-based pending message queue
└── ai/
    ├── AiEngineManager.kt # AI engine orchestrator
    ├── GeminiNanoEngine.kt# ML Kit Prompt API (Gemini Nano)
    └── MediaPipeEngine.kt # MediaPipe LLM Inference (Gemma 2B)
```

## On-device AI Agent

Perkify uses a **fully offline, on-device AI agent** for all SMS intelligence:

1. **Gemini Nano** (primary) — Available on Android 14+ flagships via ML Kit Prompt API. Zero model download needed.
2. **MediaPipe Gemma 2B** (fallback) — Downloaded on first launch (~500MB) for devices without Gemini Nano support.
3. **Keyword/Regex fallback** — Inlined fallback when neither AI engine is available, ensuring the app always works.

The AI agent performs classification, deal extraction, categorization, and quality scoring in a single inference pass, returning structured JSON.

## Requirements

- **Android 14+** (API level 34)
- ~500MB storage for MediaPipe model download (only if Gemini Nano is unavailable)

## Getting Started

```bash
# Clone and install dependencies
git clone <repo-url>
cd perkify
flutter pub get

# Run on a connected Android 14+ device
flutter run

# Build release APK
flutter build apk --release
```

On first launch, the app will guide you through setting Perkify as your default SMS app and granting the necessary permissions (SMS, Contacts, Notifications).

## License

This project is proprietary. All rights reserved.
