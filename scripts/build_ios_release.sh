#!/usr/bin/env bash
# Phase 7 release placeholder: iOS / App Store Connect (macOS + Xcode required)
set -Eeuo pipefail
# 1. Install pinned Flutter/Dart SDK; run `flutter pub get` and `flutter test`.
# 2. Configure Apple team, bundle id, provisioning and signing in Xcode/CI secrets.
# 3. Set production API / crash-reporting configuration; validate privacy disclosures.
# 4. Verify icons, version/build number, store metadata and screenshots.
# 5. Build: flutter build ipa --release --dart-define=API_BASE_URL=...
# 6. Validate/archive the IPA and upload to TestFlight; promote only after QA approval.
echo "TODO: Configure Flutter iOS project/signing on macOS before release build."
