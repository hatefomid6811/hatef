#!/usr/bin/env bash
# Phase 7 release placeholder: Android / Google Play
set -Eeuo pipefail
# 1. Install pinned Flutter/Dart SDK; run `flutter pub get` and `flutter test`.
# 2. Configure signing securely via android/key.properties and CI secrets (never commit keys).
# 3. Set production API / crash-reporting configuration using CI-provided dart-defines.
# 4. Validate app id, version/build number, launcher icon, privacy policy and store listing.
# 5. Build: flutter build appbundle --release --dart-define=API_BASE_URL=...
# 6. Verify the signed AAB, archive it with checksums, upload to Play internal testing first.
echo "TODO: Configure Flutter Android project/signing before release build."
