#!/usr/bin/env bash
# ⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️ [STOCK-FLUTTER-QUARANTINE]
# [FLUTTER-BENCH] Google's real Flutter SDK builds the reference side of scripts/bench/bench.py into target/bench: for
# each app, a macOS release build of the unmodified upstream file (flutter-<app>.app), plus the SDK's version line
# (flutter-version.txt) and Material font folder (fonts.txt) so the Osprey side never calls the Flutter tool.
#
# The runner is `flutter create`'s, with bench-project/'s app, window and fonts; it is an agent app (LSUIElement), so
# its window shows without taking focus, and unsandboxed, so it can write BENCH_OUT. Its framework is the SDK's own,
# copied with one change: `defaultTargetPlatform` is Android, the look the Osprey port draws.
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/stock-flutter/banner.sh
out=$PWD/target/bench project=$PWD/target/bench/flutter source=$PWD/scripts/stock-flutter/bench-project
flutter=${FLUTTER:-flutter}
root=$("$flutter" --version --machine | sed -n 's/.*"flutterRoot": *"\([^"]*\)".*/\1/p')
mkdir -p "$out"
"$flutter" --version | head -1 > "$out/flutter-version.txt"
echo "$root/bin/cache/artifacts/material_fonts" > "$out/fonts.txt"

echo "==> The SDK's framework, defaultTargetPlatform fixed to Android"
rm -rf "$out/framework" && mkdir -p "$out/framework"
cp -R "$root/packages/flutter/lib" "$out/framework/lib"
sed -e '/^resolution: workspace$/d' -e '/^dev_dependencies:/,$d' "$root/packages/flutter/pubspec.yaml" > "$out/framework/pubspec.yaml"
platform=$out/framework/lib/src/foundation/platform.dart
grep -qF 'TargetPlatform get defaultTargetPlatform => platform.defaultTargetPlatform;' "$platform" ||
    { echo "the SDK's defaultTargetPlatform moved"; exit 1; }
sed -i '' 's/=> platform\.defaultTargetPlatform;$/=> TargetPlatform.android;/' "$platform"

echo "==> flutter create's macOS runner with the bench's app"
[ -d "$project/macos" ] || (mkdir -p "$project" && cd "$project" && "$flutter" create --platforms=macos --project-name bench --org dev.ospreyflutter .)
rm -rf "${project:?}/lib" "${project:?}/test" && cp -R "$source/lib" "$project/lib"
cp -R scripts/stock-flutter/fidelity-project/lib/upstream "$project/lib/upstream"
cp "$source/pubspec.yaml" "$project/" && cp "$source/macos/MainFlutterWindow.swift" "$project/macos/Runner/"
plutil -replace LSUIElement -bool YES "$project/macos/Runner/Info.plist"
sed -i '' 's|<true/>|<false/>|' "$project/macos/Runner/Release.entitlements"
mkdir -p "$project/fonts" && cp "$root"/bin/cache/artifacts/material_fonts/Roboto-{Regular,Medium,Bold}.ttf "$project/fonts/"

for app in ${BENCH_APPS:-demo cards buttons}; do
    echo "==> $app"
    (cd "$project" && "$flutter" build macos --release "--dart-define=APP=$app")
    rm -rf "$out/flutter-$app.app" && cp -R "$project/build/macos/Build/Products/Release/bench.app" "$out/flutter-$app.app"
done
