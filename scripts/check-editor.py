#!/usr/bin/env python3
"""[CI-EDITOR] Every error the editor would show breaks the build.

Runs the pinned compiler's language server (`osprey lsp --stdio`) over every tracked source this repository owns,
opens each one as VS Code does, and fails on any diagnostic of severity Error. Vendored upstream trees are left out:
they are upstream bytes, and their compile gaps are in scripts/known-failures.txt.

    scripts/check-editor.py --compiler BIN
"""

from __future__ import annotations

import argparse
import json
import queue
import subprocess
import threading
import time
from pathlib import Path
from typing import IO

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ("*.dart", "*.ospml", "*.osp", "osprey.toml")
VENDORED = (
    "src/osprey/packages/*/lib/**",
    "src/osprey/examples/bookstore/**",
    "src/osprey/packages/flutter_test/tests/material/**",
    "src/osprey/packages/flutter_test/tests/widgets/**",
    "src/osprey/packages/adaptive_*/**",
)
ERROR = 1
QUIET_SECONDS = 8.0
LIMIT_SECONDS = 900.0


def owned_sources() -> list[Path]:
    excludes = [f":(exclude,glob){pattern}" for pattern in VENDORED]
    listed = subprocess.run(
        ["git", "ls-files", "--", *[f":(glob)**/{name}" for name in SOURCES], *excludes],
        cwd=ROOT,
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    return [ROOT / line for line in listed.splitlines() if line]


def send(stream: IO[bytes], message: dict[str, object]) -> None:
    body = json.dumps(message).encode()
    stream.write(f"Content-Length: {len(body)}\r\n\r\n".encode() + body)
    stream.flush()


def read_messages(stream: IO[bytes], inbox: queue.Queue[dict[str, object] | None]) -> None:
    while header := stream.readline():
        length = int(header.split(b":")[1]) if header.lower().startswith(b"content-length") else None
        while stream.readline() not in (b"\r\n", b""):
            pass
        if length is not None:
            inbox.put(json.loads(stream.read(length)))
    inbox.put(None)


def language_id(path: Path) -> str:
    return {".dart": "dart", ".toml": "toml"}.get(path.suffix, "osprey")


def open_all(stdin: IO[bytes], files: list[Path]) -> None:
    send(stdin, {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"processId": None, "rootUri": ROOT.as_uri(), "capabilities": {}}})
    send(stdin, {"jsonrpc": "2.0", "method": "initialized", "params": {}})
    for path in files:
        document = {"uri": path.as_uri(), "languageId": language_id(path), "version": 1, "text": path.read_text(encoding="utf-8")}
        send(stdin, {"jsonrpc": "2.0", "method": "textDocument/didOpen", "params": {"textDocument": document}})


def collect(inbox: queue.Queue[dict[str, object] | None]) -> dict[str, list[dict[str, object]]]:
    published: dict[str, list[dict[str, object]]] = {}
    start = last = time.monotonic()
    while time.monotonic() - last < QUIET_SECONDS and time.monotonic() - start < LIMIT_SECONDS:
        try:
            message = inbox.get(timeout=1.0)
        except queue.Empty:
            continue
        if message is None:
            break
        last = time.monotonic()
        if message.get("method") == "textDocument/publishDiagnostics":
            params = message["params"]
            published[params["uri"]] = params["diagnostics"]
    return published


def errors(published: dict[str, list[dict[str, object]]], owned: set[str]) -> list[str]:
    found = []
    for uri, diagnostics in sorted(published.items()):
        if uri not in owned:
            continue
        for item in diagnostics:
            if item.get("severity", ERROR) == ERROR:
                line = item["range"]["start"]["line"] + 1
                column = item["range"]["start"]["character"] + 1
                found.append(f"{uri.removeprefix(ROOT.as_uri() + '/')}:{line}:{column}: {item['message']}")
    return found


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--compiler", required=True)
    compiler = parser.parse_args().compiler
    files = owned_sources()
    server = subprocess.Popen([compiler, "lsp", "--stdio"], cwd=ROOT, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    inbox: queue.Queue[dict[str, object] | None] = queue.Queue()
    threading.Thread(target=read_messages, args=(server.stdout, inbox), daemon=True).start()
    open_all(server.stdin, files)
    found = errors(collect(inbox), {path.as_uri() for path in files})
    server.kill()
    print("\n".join(found) if found else f"{len(files)} sources: the editor shows no errors")
    return 1 if found else 0


if __name__ == "__main__":
    raise SystemExit(main())
