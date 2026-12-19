#!/usr/bin/env bash
# [FLUTTER-RENDERER-FIDELITY] Osprey compiles every fixture of fixtures.txt, FerroUI's ProGPU renderer draws it, and
# each frame is scored against stock Flutter's reference frame. Frames, difference images and scores land in
# target/fidelity. Fails when a fixture has fewer than LEAST of its pixels within TOLERANCE (CIEDE2000).
# Runs no stock Flutter: the reference frames and fonts come from `make _stock-flutter-fidelity` (quarantined in
# scripts/stock-flutter/) or CI's reference artifact.
set -euo pipefail
cd "$(dirname "$0")/../.."
here=$PWD
out=$here/target/fidelity
# The device pixel ratio of flutter_tester's own view: the engine sizes shadows by it whatever a test asks for,
# so only at this ratio is the reference what a device draws.
ratio=3
tolerance=${FIDELITY_TOLERANCE:-2}
least=${FIDELITY_LEAST:-0.995}
# Half a logical pixel, in device pixels: how far a glyph's ink may sit from the reference's.
slack=1.5
fonts=${FIDELITY_FONTS:-$out/fonts}
case "$(uname -s)-$(uname -m)" in
    Darwin-*) default_target=macos ;;
    Linux-aarch64|Linux-arm64) default_target=linux-arm64 ;;
    Linux-*) default_target=linux-x64 ;;
    *) default_target=native ;;
esac
target=${OSPREY_TARGET:-$default_target}
[ -d "$fonts" ] || { echo "No reference frames or fonts in $out: run make _stock-flutter-fidelity first" >&2; exit 1; }

echo "==> Osprey compiles the fixtures; FerroUI's ProGPU draws them"
scripts/ferroui.sh >/dev/null
ar_bin=${OSPREY_AR:-$(command -v llvm-ar || command -v ar)}
OSPREY_AR="$ar_bin" "${OSPREY_BIN:-$(scripts/osprey-compiler.sh)}" build scripts/fidelity/frame --target="$target" --memory=arc -o "$out/frame.a"
# From the crate's folder: its .cargo/config.toml puts the build in target/ferroui-host.
(cd src/toolchain/hosts/ferroui && OSPREY_FLUTTER_FRAME=$out/frame.a cargo build --release --bins 2> "$out/host-build.log") ||
    { cat "$out/host-build.log"; exit 1; }
host=$here/target/ferroui-host/release

failed=0
while read -r name width height; do
    "$host/frame" "$name" "$width" "$height" "$ratio" "$fonts" "$out/$name.osprey.png" >/dev/null &&
        "$host/compare" "$out/$name.flutter.png" "$out/$name.osprey.png" "$out/$name.difference.png" "$tolerance" "$least" "$slack" ||
        failed=1
done < scripts/fidelity/fixtures.txt
exit "$failed"
