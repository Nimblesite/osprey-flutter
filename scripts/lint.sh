#!/usr/bin/env bash
# [CI-LINT] Every check but the tests; any finding fails. Tools run at pinned versions through uvx, so a laptop and CI
# agree. Every project's compiler check runs in scripts/test.py, against the known-failures ledger.
set -euo pipefail
cd "$(dirname "$0")/.."

tool() { uvx --quiet --from "$1" "${@:2}"; }
tracked() { git ls-files -co --exclude-standard -- "$@"; }
# Arrays by a loop, not mapfile: macOS ships bash 3.2.
shell=() python=() flavored=()
while IFS= read -r file; do shell+=("$file"); done < <(tracked '*.sh')
# Python-flavor Osprey (`# osprey: flavor=python` on line 1) is Osprey, checked by the compiler, not ruff.
while IFS= read -r file; do
  if [ "$(head -1 "$file")" = "# osprey: flavor=python" ]; then flavored+=("$file"); else python+=("$file"); fi
done < <(tracked 'scripts/*.py')

echo "==> No build output, weights or registry copies in git [REPO-NO-ARTIFACTS]"
bad=$(git ls-files -ci --exclude-standard; tracked '*.wasm' '*.o' '*.a' '*.so' '*.dylib' '*.dll' '*.exe' '*.ll' '*.zip' '*.gz')
[ -z "$bad" ] || { echo "$bad"; exit 1; }
raw=$(git -c core.hooksPath=/dev/null lfs fsck --pointers 2>&1) || { echo "$raw"; exit 1; }

echo "==> One copy of each skill and rule: .claude links to .agents"
for skill in .agents/skills/*/; do
  name=$(basename "$skill")
  [ -f ".claude/skills/$name/SKILL.md" ] && [ -L ".claude/skills/$name" ] || { echo ".claude/skills/$name must link to ../../.agents/skills/$name"; exit 1; }
done
[ -L .claude/rules ] || { echo ".claude/rules must link to ../.agents/rules"; exit 1; }

echo "==> Vendored upstream files are byte-identical to their pinned source [FLUTTER-VENDORED]"
node scripts/packages/verify-vendored-upstreams.mjs
python3 scripts/check-packages.py
python3 scripts/check-links.py
(cd scripts && python3 -m unittest -q test_scripts)

echo "==> Shell, Python, Ruby, workflows"
tool shellcheck-py==0.12.0.1 shellcheck "${shell[@]}"
tool ruff==0.17.7 ruff check "${python[@]}"
tool ruff==0.17.7 ruff format --check "${python[@]}"
for file in "${flavored[@]}"; do "$(scripts/osprey-compiler.sh)" "$file" --check --warnings-as-errors; done
ruby -c scripts/tests/flutter-upstream-deps.rb >/dev/null
tool actionlint-py==1.7.12.24 actionlint
unpinned=$(grep -rnE 'uses: [^./]' .github | grep -vE '@[0-9a-f]{40} # ' || true)
[ -z "$unpinned" ] || { echo "pin each action to a commit SHA with its version in a comment:"; echo "$unpinned"; exit 1; }

echo "==> Duplication (.deslop.toml)"
[ "$(target/bin/deslop --version 2>/dev/null)" = "deslop $(sed -n 's/^version=//p' scripts/install-deslop.sh)" ] || scripts/install-deslop.sh target/bin
target/bin/deslop . --nohtml --nojson --output target/deslop-report --log-to-console --log-level error --no-color
sed -n 2p target/deslop-report.txt

echo "==> Stock Flutter and Dart run only from scripts/stock-flutter/, labelled, reached by no Osprey target [STOCK-FLUTTER-QUARANTINE]"
scripts/check-stock-flutter.sh --self-test
scripts/check-stock-flutter.sh

echo "==> The editor shows no error in any source this repository owns [CI-EDITOR]"
python3 scripts/check-editor.py --compiler "$(scripts/osprey-compiler.sh)"
