# ⚠️⚠️⚠️ STOCK FLUTTER SDK: NOT OSPREY ⚠️⚠️⚠️

Everything in this folder runs Google's real `flutter` and `dart` tools. The Osprey compiler is never involved. This code exists only to produce the **reference**: what upstream Flutter draws or prints, which the Osprey port is then compared against. None of it is Osprey Flutter, and it is never a way to run an app.

| Script | Make target | Produces |
|---|---|---|
| `fidelity.sh` with `fidelity-project/` | `make _stock-flutter-fidelity` | `target/fidelity/*.flutter.png` and the Material fonts that `make _fidelity` scores Osprey against |
| `bookstore.sh` | `make _stock-flutter-bookstore [DEVICE=<id>]` | Bookstore's own tests on stock Flutter |
| `adaptive.sh` | `make _stock-flutter-adaptive` | Bookstore's adaptive widget suites on stock Flutter, checked against Flutter Gold |
| `material-color-oracle.sh` | none (run it by hand) | `material_color_utilities/tests/expected_output.txt`, from upstream code in the Dart VM |

## Quarantine rules [STOCK-FLUTTER-QUARANTINE]

- The stock `flutter` and `dart` tools run only from this folder.
- Line 2 of every script here is the ⚠️ banner, and each one sources `banner.sh`, which prints the warning to stderr before it does anything.
- Only `_stock-flutter-*` Make targets reach this folder. Each one's `make _help` line begins `⚠️ STOCK FLUTTER SDK, NOT OSPREY:`, and no other target depends on it. Every public Make target is an Osprey app.

`scripts/check-stock-flutter.sh` enforces these rules in `make _lint` and CI, and its `--self-test` proves that each rule fails when broken.
