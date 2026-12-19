#!/usr/bin/env bash
# ⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️ [STOCK-FLUTTER-QUARANTINE]
# [FLUTTER-BOOKSTORE] Tests the unchanged Bookstore app with Google's real Flutter SDK, the reference for the port.
# DEVICE (first argument) runs the device navigation journey; without it, the widget tests.
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/stock-flutter/banner.sh
device=${1:-}
app="$PWD/src/osprey/examples/bookstore"
mkdir -p target
host=$(mktemp -d "$PWD/target/stock-flutter-bookstore.XXXXXXXX")
trap 'rm -rf "$host"' EXIT
if [[ -n "$device" ]]; then
    flutter create --empty --no-pub --platforms=android,ios --project-name bookstore "$host"
fi
cp -R "$app/lib" "$app/test" "$app/integration_test" "$app/pubspec.yaml" "$app/pubspec.lock" "$host/"
cd "$host"
flutter pub get --enforce-lockfile
if [[ -n "$device" ]]; then
    flutter test --no-pub -d "$device" integration_test/navigation_test.dart
else
    flutter test --no-pub test
fi
