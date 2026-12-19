---
name: update-docs
description: Brings Osprey Flutter's user docs (README and package READMEs, plus its pages on ospreylang.dev) in line with the code and the messaging brief. Fixes wrong and stale facts first, runs every documented step, cuts fluff, and structures each page concept → examples → screenshots. Use when the user says "update docs" or "fix the docs", after a feature lands, and from /submit-pr before every push.
---
# Update Docs 📝

🎯 Accuracy first: wrong docs are bugs. Fluff second, style last. 📣 Read [Osprey's messaging brief](https://github.com/Nimblesite/osprey/blob/main/docs/messaging/osprey.md) (this repo has none of its own) first; every word follows it.

**Scope:** the branch's diff (`git diff origin/main...HEAD --stat`): each changed behaviour needs its page. Standalone: everything since the docs last changed. **Mostly** the user docs (no website of its own): `README.md` and the package READMEs, plus the Dart and Flutter pages of [ospreylang.dev](https://www.ospreylang.dev/docs/dart/) (owned by osprey: send fixes to its agent on TMC); then `docs/specs/flutter.md`, `docs/plans/flutter.md`, `scripts/known-failures.txt`.

1. 🔎 **Facts** from the code, never memory:
- **Ported API:** what `@osprey/flutter` actually exports vs Flutter's; every gap named with its issue
- **What works:** only checks passing on the released compiler (`scripts/osprey-version`); failing ones are in the ledger
- **Licences and the non-affiliation notice** stay intact
   Wrong → fix. Removed → delete. Not shipped → `🚧 not released yet` or remove
2. ✅ **Run every step** exactly as written: every `make` launcher and code sample works on the pinned compiler. A failing step is a doc bug or a `/fix-bug`
3. 🧱 **Each page:** the concept in 1–3 sentences, then real examples with real output, then screenshots or video where there is UI (descriptive `alt`), then rules
4. ✂️ **Cut** filler ("seamlessly", "robust", "powerful", "leverage", "simply", "comprehensive"), hedges and repetition. Numbers over adjectives
5. 🌐 **Light audit** of changed pages: title and meta description, links, headings, `alt` text. `python3 scripts/check-links.py` passes
6. 📋 Commit with explicit paths; report facts fixed, steps run, pages changed
