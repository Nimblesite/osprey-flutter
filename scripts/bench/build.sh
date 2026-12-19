#!/usr/bin/env bash
# [FLUTTER-BENCH] Builds the Osprey side of scripts/bench/bench.py into target/bench: for each app, the desktop host
# linked with its Osprey port (osprey-<app>), plus the window finder and the comparer. The stock Flutter side is
# `make _stock-flutter-bench` (scripts/stock-flutter/bench.sh), which this never runs.
set -euo pipefail
cd "$(dirname "$0")/../.."
out=$PWD/target/bench
[ -f "$out/fonts.txt" ] || { echo "no stock Flutter side in $out: make _stock-flutter-bench first"; exit 1; }
for app in ${BENCH_APPS:-demo cards buttons}; do
    echo "==> $app: the Osprey port in the desktop host"
    BUILD_ONLY=1 OSPREY_FLUTTER_APP="scripts/fidelity/live/$app" OSPREY_FLUTTER_FONTS="$(cat "$out/fonts.txt")" \
        bash scripts/desktop/flutter-macos.sh
    cp target/ferroui-host/release/desktop "$out/osprey-$app"
done
swiftc -O scripts/bench/window.swift -o "$out/window"
(cd src/toolchain/hosts/ferroui && cargo build --release --bin compare)
