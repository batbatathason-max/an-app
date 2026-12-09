#!/usr/bin/env bash
# يولد مجلد android/ ويطبق التعديلات اللازمة. خاصك Flutter SDK مثبت.
set -euo pipefail
cd "$(dirname "$0")"

TMP="$(mktemp -d)"
cp pubspec.yaml "$TMP/pubspec.yaml"
cp lib/main.dart "$TMP/main.dart"

flutter create --org com.an --project-name mindfulness --platforms=android .

cp "$TMP/pubspec.yaml" pubspec.yaml
cp "$TMP/main.dart" lib/main.dart
cp android_patch/AndroidManifest.xml android/app/src/main/AndroidManifest.xml
python3 tools/patch_gradle.py
rm -rf test
flutter pub get
echo "جاهز. دير: flutter run   أو   flutter build apk --release"
