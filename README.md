# Hatef Mobile (Mad06 – Phase 5)

Flutter scaffold of the Hatef school app: exactly 6 approved home sections
(اعلانات، پیام‌ها، آموزش، رسانه، کلاس آنلاین، فرهنگی).

## Structure
- `pubspec.yaml` — http, provider, shared_preferences, flutter_secure_storage
- `lib/main.dart` — app entry, ThemeProvider fetching school skin from `GET /schools/<code>/`
- `lib/screens/` — splash, login (OTP), home (6-section grid)
- `lib/modules/` — announcements, messages, education, media, skyroom, cultural screens
- `lib/services/api_client.dart` — JWT/OTP REST client

## Run
```bash
flutter pub get
flutter run --dart-define=API_BASE=https://api.hatef.example
```


## Crash reporting placeholder (Phase 7)
Crashlytics/Sentry is not wired into the Flutter app yet. Before enabling, select the provider, add its official Flutter SDK, configure platform credentials (Firebase files / Sentry DSN through secure build configuration), and verify consent/privacy requirements. Do not commit production secrets.
