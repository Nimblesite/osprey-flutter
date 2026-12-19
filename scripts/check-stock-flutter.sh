#!/usr/bin/env bash
# [STOCK-FLUTTER-QUARANTINE] Google's real Flutter and Dart tools run only from scripts/stock-flutter/, each script there
# carries the warning banner, and only `_stock-flutter-*` Make targets, labelled as such and needed by no other target,
# reach them. Usage: check-stock-flutter.sh [ROOT] checks a tree (default: this checkout); --self-test proves each
# rule fails on a tree that breaks it.
set -euo pipefail
quarantine=scripts/stock-flutter/
banner='⚠️⚠️⚠️ STOCK (FLUTTER|DART) SDK — NOT OSPREY ⚠️⚠️⚠️ \[STOCK-FLUTTER-QUARANTINE\]'
label='⚠️ STOCK FLUTTER SDK, NOT OSPREY:'
tool='(^|[[:space:];&|(`"'"'"'])("?\$\{?(FLUTTER|flutter|DART|dart)\}?"?|[^[:space:]"'"'"'`]*/?(flutter|dart)"?)[[:space:]]+(create|run|test|pub|build|analyze|doctor|format|compile|precache|config|--version)([[:space:]]|$)'
vendored='^src/osprey/(packages/[^/]+/lib|examples/bookstore)/'

files() {
    if [ "$(git -C "$1" rev-parse --show-toplevel 2>/dev/null)" = "$(cd "$1" && pwd -P)" ]; then
        git -C "$1" ls-files
    else
        (cd "$1" && find . -type f | sed 's|^\./||')
    fi
}

# The gate skips itself: its self-test writes stock calls into a scratch tree.
stock_calls() {
    files "$1" | grep -E '(\.(sh|py|mjs|rb|ya?ml)|(^|/)Makefile)$' | grep -vE "$vendored|^$quarantine|^scripts/check-stock-flutter.sh$" |
        while read -r file; do
            grep -nvE '^[[:space:]]*#' "$1/$file" | grep -E "$tool" | sed "s|^|$file:|"
        done
}

unlabelled_scripts() {
    for file in "$1/$quarantine"*.sh; do
        [ -e "$file" ] && [ "$(basename "$file")" != banner.sh ] || continue
        grep -qE "$banner" <<< "$(sed -n 2p "$file")" && grep -q '^source scripts/stock-flutter/banner.sh$' "$file" ||
            echo "${file#"$1/"}: no stock Flutter banner"
    done
}

make_targets() {
    awk -v q="$quarantine" -v label="$label" '
        /^## / { help = $0 }
        /^[A-Za-z_%$][^:=]*:([^=]|$)/ { split($0, parts, ":"); target = parts[1]; deps = parts[2]
            if (deps ~ /_stock-flutter-/) print "Makefile: " target " needs a stock Flutter target" }
        /^\t/ && index($0, q) { if (target !~ /^_stock-flutter-/) print "Makefile: " target " runs " q
            else if (index(help, label) == 0) print "Makefile: " target " lacks \"" label "\"" }
    ' "$1/Makefile"
}

check() {
    { stock_calls "$1"; unlabelled_scripts "$1"; make_targets "$1"; } | grep . >&2 && return 1
    return 0
}

self_test() {
    local tree status=0 case
    tree=$(mktemp -d)
    trap 'rm -rf "$tree"' RETURN
    mkdir -p "$tree/$quarantine"
    printf '#!/usr/bin/env bash\n# ⚠️⚠️⚠️ STOCK FLUTTER SDK — NOT OSPREY ⚠️⚠️⚠️ [STOCK-FLUTTER-QUARANTINE]\nsource scripts/stock-flutter/banner.sh\nflutter test\n' > "$tree/${quarantine}ok.sh"
    printf '## _stock-flutter-ok: %s run it.\n_stock-flutter-ok:\n\tbash %sok.sh\n## run: Osprey.\nrun:\n\tosprey run\n' "$label" "$quarantine" > "$tree/Makefile"
    check "$tree" 2>/dev/null || { echo "self-test: a clean tree failed" >&2; return 1; }
    # shellcheck disable=SC2016 # each case is evaluated inside the broken tree
    for case in 'echo "flutter run -d x" > scripts/run.sh' 'echo "  \"\$FLUTTER\" test" > scripts/a.sh' \
        'echo "dart pub get" > ci.yml' 'echo "#!/bin/sh" > scripts/stock-flutter/bad.sh' \
        'printf "app:\n\tbash scripts/stock-flutter/ok.sh\n" >> Makefile' 'printf "app: _stock-flutter-ok\n" >> Makefile' \
        'printf "## _stock-flutter-x: Runs.\n_stock-flutter-x:\n\tbash scripts/stock-flutter/ok.sh\n" >> Makefile'; do
        rm -rf "$tree.case" && cp -R "$tree" "$tree.case" && (cd "$tree.case" && mkdir -p scripts && eval "$case")
        check "$tree.case" 2>/dev/null && { echo "self-test: passed a tree after: $case" >&2; status=1; }
    done
    rm -rf "$tree.case"
    return "$status"
}

if [ "${1:-}" = --self-test ]; then self_test; else check "${1:-$(cd "$(dirname "$0")/.." && pwd)}"; fi
