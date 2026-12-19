#!/usr/bin/env bash
# ⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️ [STOCK-FLUTTER-QUARANTINE]
# [FLUTTER-RENDERER-FIDELITY] Google's real Flutter SDK draws every fixture of scripts/fidelity/fixtures.txt from
# fidelity-project/ into target/fidelity/<name>.flutter.png and copies its Material fonts to target/fidelity/fonts:
# the reference frames scripts/fidelity/run.sh scores Osprey's frames against.
set -euo pipefail
cd "$(dirname "$0")/../.."
source scripts/stock-flutter/banner.sh
here=$PWD
out=$here/target/fidelity
flutter=${FLUTTER:-flutter}
fonts=$("$flutter" --version --machine | sed -n 's/.*"flutterRoot": *"\([^"]*\)".*/\1/p')/bin/cache/artifacts/material_fonts
rm -rf "$out/reference" "$out/fonts"
mkdir -p "$out/reference"
cp -R scripts/stock-flutter/fidelity-project/. "$out/reference/"
cp scripts/fidelity/frame/fixtures/*.dart "$out/reference/lib/"
# The device pixel ratio must match run.sh's: flutter_tester's own view's, the ratio the engine sizes shadows by.
(cd "$out/reference" && FIDELITY_RATIO=3 FIDELITY_FONTS=$fonts FIDELITY_FRAMES=$out \
    FIDELITY_FIXTURES=$here/scripts/fidelity/fixtures.txt "$flutter" test)
cp -R "$fonts" "$out/fonts"
