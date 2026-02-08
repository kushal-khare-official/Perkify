# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run Commands

```bash
# Install dependencies
flutter pub get

# Run on Android device (requires Android 14+ / API 34+)
flutter run

# Build release APK
flutter build apk --release

# Run tests
flutter test

# Run a single test file
flutter test test/ml/sms_ai_agent_test.dart

# Analyze code (linting)
flutter analyze
```

## Architecture Overview

Perkify is an Android-only SMS manager that uses on-device AI to classify messages, extract deals/coupons, and track financial transactions.

### Dual-Layer AI Pipeline

The app has a **Dart orchestration layer** and a **Kotlin native AI layer**:

1. **Dart side** (`lib/ml/`):
   - `SmsAiAgent` - Entry point for SMS analysis. Calls native AI via `AiPlatformService`, falls back to keyword/regex heuristics when AI unavailable
   - `SmsProcessor` - Orchestrates batch processing, manages database writes for messages, deals, and transactions

2. **Kotlin side** (`android/app/src/main/kotlin/com/example/perkify/ai/`):
   - `AiEngineManager` - Selects best available AI engine
   - `GeminiNanoEngine` - Primary engine using ML Kit Prompt API (Android 14+ flagships)
   - `MediaPipeEngine` - Fallback using MediaPipe LLM Inference with Gemma 2B model
   - Communication via MethodChannel `com.example.perkify/sms`

### State Management

Uses **Riverpod** for state. Providers in `lib/providers/`:
- `aiProvider` - AI engine status
- `dealProviders` - Deals by category, expiring soon, top ranked
- `financeProviders` - Transaction aggregations, spend analytics

### Routing

Uses **GoRouter** with `StatefulShellRoute.indexedStack` for tab persistence. Four main tabs:
- Home (`/home`) - Dashboard with savings hero, deal carousel
- Deals (`/deals`) - Browse by category, search
- Messages (`/messages`) - Conversation threads, compose, search
- Finance (`/finance`) - Transaction analytics, spend tracking

### Database Schema

SQLite via sqflite. Key tables in `lib/data/database/app_database.dart`:
- `messages` - All SMS with type classification, direction (sent/received)
- `deals` - Extracted deals with coupon code, discount, expiry, quality score
- `transactions` - Financial transactions with merchant, category, payment method
- `custom_categories` - User-defined spend categories
- `category_overrides` - AI learning from user corrections (merchant → category mappings)

### Native Bridge (MethodChannel)

`MainActivity.kt` exposes native APIs:
- SMS read/send via content provider
- Contact name resolution
- Permission checking
- AI engine initialization and inference

`SmsReceiver.kt` handles incoming SMS broadcasts, queues them in `SmsStore` for Flutter to process.

### Message Classification Types

Defined in `lib/data/models/sms_message.dart`:
- `personal` - From phone numbers (real contacts)
- `promotional` - Marketing from corporate senders
- `transactional` - OTPs, delivery updates, bank alerts
- `deal` - Promotions with extractable coupon/discount

Corporate senders are detected by alphanumeric patterns (e.g., `VM-AMZN`, `AD-FLIPKRT`).

## Testing Strategy

Tests focus on the fallback (non-AI) code paths since the native AI engines aren't available in test environment:
- `test/ml/sms_ai_agent_test.dart` - Keyword classification, regex extraction, category assignment
- `test/data/models_test.dart` - Model serialization

When testing AI-related code, **do not call `agent.initialize()`** to exercise the fallback path.
