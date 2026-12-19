#!/usr/bin/env python3
"""Gate tests: ledger verdicts, coverage ratchet, and 3-phase CI workflow contracts."""

from __future__ import annotations

import importlib.util
import json
import re
import tempfile
import unittest
from pathlib import Path

import coverage
import test

_spec = importlib.util.spec_from_file_location("check_editor", Path(__file__).with_name("check-editor.py"))
check_editor = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(check_editor)

WORKFLOW = test.ROOT / ".github/workflows/ci.yml"


def workflow_jobs(text: str) -> dict[str, str]:
    jobs_section = text.split("\njobs:\n", 1)[1]
    blocks = re.split(r"(?m)^  ([a-z0-9_-]+):\s*$", jobs_section)
    return {blocks[i]: blocks[i + 1] for i in range(1, len(blocks), 2)}


def job_needs(block: str) -> list[str]:
    match = re.search(r"(?m)^    needs:\s*(.+)$", block)
    if not match:
        return []
    raw = match.group(1).strip().strip("[]")
    return [item.strip() for item in raw.split(",") if item.strip()]


def gated(floor: float) -> dict:
    """A thresholds file gating one project, `demo`, at `floor`."""
    return {"projects": {"demo": {"path": "src/osprey/packages/demo/src", "threshold": floor}}, "exempt": {}}


class Ledger(unittest.TestCase):
    def test_every_verdict(self):
        known = {
            "bookstore [arc]": "osprey#662",
            "check pkg": "osprey#692 [warnings: undocumented-export, unexampled-export]",
        }
        cases = [
            ("suite a [gc]", [], False, "PASS"),
            ("suite a [gc]", ["exit 1"], True, "FAIL"),
            ("bookstore [arc]", ["exit 1"], False, "KNOWN"),
            ("bookstore [arc]", [], True, "FIXED"),
            ("bookstore [arc]", ["  1:0  warning: unused\n1 warning (unused-parameter)"], True, "FAIL"),
            ("check pkg", ["  1:0  warning: missing example\n1 warning (unexampled-export)"], False, "KNOWN"),
            ("check pkg", ["  1:0  warning: unused\n2 warnings (unexampled-export, unused-parameter)"], True, "FAIL"),
            ("check pkg", ["  1:0  warning: raw without summary"], True, "FAIL"),
            ("check pkg", [], True, "FIXED"),
        ]
        for name, problems, bad, word in cases:
            with self.subTest(name=name, problems=problems):
                failed, line = test.verdict(name, problems, known)
                self.assertEqual(failed, bad)
                self.assertTrue(line.startswith(word), line)

    def test_the_ledger_names_only_real_checks(self):
        names = {name for name, _ in test.checks(test.ROOT / "missing-compiler")}
        self.assertEqual(set(test.ledger()) - names, set())
        self.assertTrue(test.ledger())


class CoverageGate(unittest.TestCase):
    def _write_json(self, path: Path, payload: dict) -> Path:
        path.write_text(json.dumps(payload), encoding="utf-8")
        return path

    def test_merged_reports_and_ratchet_failures(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            r1 = self._write_json(
                root / "a.json",
                {"files": {"/home/runner/work/x/src/osprey/packages/demo/src/a.dart": {"lines": {"1": 1, "2": 0}}}},
            )
            r2 = self._write_json(
                root / "b.json",
                {"files": {"/Users/dev/x/src/osprey/packages/demo/src/a.dart": {"lines": {"1": 0, "2": 2}}}},
            )
            owned = {"demo": "src/osprey/packages/demo/src"}
            config = gated(100.0)
            summary, problems = coverage.evaluate(config, [r1, r2], owned)
            self.assertEqual(problems, [])
            self.assertIn("100.0%", summary[0])

            _, missing_reports = coverage.evaluate(config, [], owned)
            self.assertTrue(missing_reports)

            low_cfg = gated(80.0)
            _, below_floor = coverage.evaluate(low_cfg, [r1], owned)
            self.assertTrue(any("below" in p for p in below_floor))

            baseline = self._write_json(root / "base.json", config)
            _, dropped = coverage.evaluate(low_cfg, [r1, r2], owned, baseline)
            self.assertTrue(any("below main" in p for p in dropped))

            _, unowned = coverage.evaluate(config, [r1, r2], {**owned, "extra": "src/osprey/packages/extra/src"})
            self.assertTrue(any("neither gated nor exempt" in p for p in unowned))


class CiContract(unittest.TestCase):
    def test_three_phases_caching_and_root_ci_needs_all(self):
        text = WORKFLOW.read_text(encoding="utf-8")
        jobs = workflow_jobs(text)
        self.assertIn("ci", jobs)
        others = sorted(name for name in jobs if name != "ci")
        self.assertEqual(sorted(job_needs(jobs["ci"])), others)
        self.assertIn("build", jobs)
        self.assertIn("analyze", jobs)
        self.assertIn("coverage", jobs)
        for name, block in jobs.items():
            if name.startswith("test-"):
                needs = job_needs(block)
                self.assertIn("build", needs, f"{name} must depend on Phase 1 build")
                self.assertNotIn("analyze", needs, f"{name} should not wait on analyze")
        self.assertIn("test-suites", job_needs(jobs["coverage"]))
        self.assertIn("actions/cache", text)
        self.assertIn("cargo clippy --release --all-targets -- -D warnings", jobs["build"])
        self.assertIn("cargo test --release --lib", jobs["test-suites"])
        self.assertIn("make _stock-flutter-fidelity", jobs["test-fidelity-reference"])
        self.assertIn("scripts/fidelity/run.sh", jobs["test-fidelity"])
        self.assertNotIn("_stock-flutter-", jobs["test-fidelity"])
        self.assertIn("enable-cache: false", jobs["analyze"])


class EditorGate(unittest.TestCase):
    def test_errors_in_owned_sources_fail_and_nothing_else_does(self):
        owned = (test.ROOT / "a.dart").as_uri()
        vendored = (test.ROOT / "lib/b.dart").as_uri()
        at = {"start": {"line": 2, "character": 4}}
        published = {
            owned: [
                {"range": at, "severity": 1, "message": "broken"},
                {"range": at, "message": "no severity is an error"},
                {"range": at, "severity": 2, "message": "a warning"},
                {"range": at, "severity": 3, "message": "information"},
            ],
            vendored: [{"range": at, "severity": 1, "message": "upstream bytes"}],
        }
        found = check_editor.errors(published, {owned})
        self.assertEqual(found, ["a.dart:3:5: broken", "a.dart:3:5: no severity is an error"])
        self.assertEqual(check_editor.errors({owned: []}, {owned}), [])
        self.assertEqual(check_editor.errors(published, set()), [])


if __name__ == "__main__":
    unittest.main()
