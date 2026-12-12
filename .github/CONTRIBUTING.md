# Contributing to AI Mentor Mobile

Thank you for contributing to the **AI Mentor** Flutter mobile app (Android & iOS)!

## Local Development Setup

### 1. Mobile App (Flutter)
```bash
flutter pub get
flutter test --no-pub
```

Run on an Android Emulator against a local backend on port `5050`:
```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5050
```

Run on a USB-connected Android device:
```bash
adb reverse tcp:5050 tcp:5050
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5050
```

### 2. GitHub Actions Secrets & Variables (Installer Builds)
To produce signed Android (`.apk` / `.aab`) and iOS (`.ipa`) installer artifacts in `.github/workflows/build.yml`, add these secrets/variables under **Settings → Secrets and variables → Actions**:

| Name | Type | Purpose |
| --- | --- | --- |
| `API_BASE_URL` | Secret or Variable | Hosted HTTPS backend URL (`--dart-define=API_BASE_URL`) |
| `RAZORPAY_KEY_ID` | Secret | Razorpay public key ID (`--dart-define=RAZORPAY_KEY_ID`) |
| `FIREBASE_API_KEY` | Secret | Optional explicit Firebase API key (`--dart-define`) |
| `FIREBASE_APP_ID` | Secret | Optional explicit Firebase App ID (`--dart-define`) |
| `FIREBASE_MESSAGING_SENDER_ID` | Secret | Optional Firebase Messaging Sender ID (`--dart-define`) |
| `FIREBASE_PROJECT_ID` | Secret | Optional Firebase Project ID (`--dart-define`) |
| `GOOGLE_SERVICES_JSON_BASE64` | Secret | Base64-encoded `android/app/google-services.json` |
| `SIGNING_KEY` | Secret | Base64-encoded Android release keystore (`.jks`) |
| `ALIAS` | Secret | Android keystore `keyAlias` |
| `KEY_STORE_PASSWORD` | Secret | Android keystore `storePassword` |
| `KEY_PASSWORD` | Secret | Android keystore key password |
| `GOOGLE_SERVICE_INFO_PLIST_BASE64` | Secret | Base64-encoded `ios/Runner/GoogleService-Info.plist` |
| `IOS_CERTIFICATE_BASE64` | Secret | Base64-encoded Apple Distribution `.p12` certificate |
| `IOS_CERTIFICATE_PASSWORD` | Secret | Password for the Apple `.p12` certificate |
| `IOS_PROVISION_PROFILE_BASE64` | Secret | Base64-encoded `.mobileprovision` profile |
| `IOS_EXPORT_OPTIONS_PLIST_BASE64` | Secret | Base64-encoded `ExportOptions.plist` for IPA export |

> **Never commit** `.env`, `google-services.json`, `GoogleService-Info.plist`, `key.properties`, or `*.jks` files—they are excluded by `.gitignore`.

## Pull Requests

* Follow standard [Effective Dart](https://dart.dev/effective-dart) style and Riverpod/GoRouter conventions used in `lib/`.
* Keep bottom sheets safe-area aware (`showAppBottomSheet` / `ScreenInsets`) and test both light & dark themes.
* Run `flutter test --no-pub` and attach screenshots/recordings for UI updates.
