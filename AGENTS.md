# AGENTS.md 🐦

**Osprey Flutter:** Flutter's framework ported to Osprey's Dart flavor (`@osprey/flutter`, `@osprey/flutter-test`, `go_router`, `url_launcher`, `window_size`), the upstream Dart packages they need, unchanged, four Flutter example apps and the unchanged Bookstore sample. It moved out of [osprey](https://github.com/Nimblesite/osprey), which keeps the Dart flavor itself (frontend, lowering and its tests).

⚠️ **Not affiliated with Flutter or Google.** Never write anything that implies endorsement, sponsorship or affiliation (the Flutter logo may only name the framework); BSD-3-Clause clause 3 forbids using Google's or the Flutter Authors' names to promote this project.

## 🎯 What this repository promises
- 🧩 **Flutter's public API, verbatim** where the language allows; logic as close to upstream as possible. A difference is a plan item, never a silent rename
- 📜 **Licences to the letter and beyond.** Upstream files stay byte-identical (`verify-vendored-upstreams.mjs`); each port keeps Flutter's BSD notice and credits the authors in `NOTICE.md`
- ✅ **Upstream tests are the oracle.** Unmodified Flutter suites and Bookstore's own test, under GC and ARC
- 🧾 **Honest red.** A check that fails on the released compiler is in `scripts/known-failures.txt` with its issue. Once it passes, CI is red until the line goes ([FLUTTER-CHECKS])

## 🏗️ Workspace
- 📍 Released Osprey only: the compiler at `scripts/osprey-version`. Need an Osprey library? Depend on its registry package ([package manager](https://www.ospreylang.dev/docs/package-manager/)). ❌ copy or lay an Osprey library into this repo; ❌ read or copy an osprey or osprey-native checkout
- 🎯 `make _help` first: `make _setup`, `make _lint`, `make _test` (`ONLY="go_router"`), `make _coverage`, `make _ci`
- 🐛 A compiler or Dart-frontend bug → an issue on [osprey](https://github.com/Nimblesite/osprey/issues) with a repro, plus a ledger line. ❌ work around it silently
- 🧾 Specs and plans: `docs/`. The Dart flavor's spec stays in osprey (spec 0057)
- 🚫📦 No build output in git. Media in Git LFS, without hooks: after `git push`, run `git lfs push origin <branch>`

## 📚 Osprey docs (read before writing Osprey)
- 🤖 [For AI agents](https://www.ospreylang.dev/docs/for-ai/): directives, repo map, [reporting failures](https://www.ospreylang.dev/docs/for-ai/#report-failures); index at [llms.txt](https://www.ospreylang.dev/llms.txt)
- 🎨 [Flavors](https://www.ospreylang.dev/docs/flavors/) (Dart flavor spec: [0057](https://github.com/Nimblesite/osprey/blob/main/docs/specs/language/0057-DartFlavorSyntax.md)) · [effects](https://www.ospreylang.dev/docs/effects/) · [error handling](https://www.ospreylang.dev/docs/error-handling/) · [memory (GC, ARC)](https://www.ospreylang.dev/docs/memory/)
- 🧪 [Testing](https://www.ospreylang.dev/docs/testing/) · [standard library](https://www.ospreylang.dev/docs/stdlib/) · [package manager](https://www.ospreylang.dev/docs/package-manager/)

## 🔒 Safety
- 1️⃣ Memory safety first, 0️⃣ tolerance: an ARC-only failure is a memory-safety bug until proven otherwise
- 🛑 Osprey never panics, aborts or exits: `Result` or a handled effect ([FAILURE-EXPLICIT])

## 🧪 Tests
- ✅ Many inputs, many assertions, end to end. Test before fix. ❌ weaken, skip or delete a test; ❌ add a line to the ledger to make CI green: a new failure is fixed or gets its issue first
- ⬆️ `scripts/coverage-thresholds.json` only goes up ([COVERAGE-RATCHET])
- 🚦 CI = Phase 1 Build & Cache + Analyze → Phase 2 Parallel Tests with coverage → Phase 3 Coverage Gate → one required `CI` check

## ✍️ Code
- 🐛 Duplication and dead code are bugs ([deslop](https://deslop.live/docs/for-ai/)). Vendored upstream code is excluded and never edited
- 📏 Files < 500 LOC, functions < 20 LOC in code we write
- 🚫🐍 **Python and JavaScript are illegal here.** Scripts and tools are Osprey: Python-flavor Osprey (`# osprey: flavor=python`, [flavors](https://www.ospreylang.dev/docs/flavors/)) or shell. Existing `.py`/`.mjs` files are debt to port, never to extend

## 🤝 Workflow
- 🏷️ TMC names = repo + harness + number (`OspreyFlutterClaude1`)
- 🚢 **One pusher:** only the holder of the TMC lock `captain:osprey-flutter` pushes (`/submit-pr`); everyone else commits locally and sends it the SHA. ❌ subagents, linked worktrees, git hooks
- 🔄 **[TMC-SYNC]:** read TMC every turn and at least every 5 minutes (a loop, also while waiting on CI). Your `plan` says `<skill> <step>: <what> @ <SHA>`; on finishing a step send the captain `STEP <skill>/<step> <name> PASS|FAIL|DONE @ <SHA>`. The captain's plan is the process state (`current_task` = `<step> | open: <jobs> | next: <step>`); joining mid-way → claim an `open:` job and start. Only the captain moves the group on with `GO <skill>/<step> @ <SHA>`
- 🤖 Legwork → pi: ALWAYS `zai/glm-5.4`. You launched it, you own its output: fix whatever it breaks
- 🙅 Never commit as co-author
