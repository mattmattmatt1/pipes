#!/usr/bin/env python3
"""Local playtest ingest. Testers POST JSON; events append to store/playtest/events.jsonl."""

from __future__ import annotations

import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "store" / "playtest"
ROOT.mkdir(parents=True, exist_ok=True)
LOG = ROOT / "events.jsonl"


class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt: str, *args) -> None:
        print("%s - %s" % (self.address_string(), fmt % args))

    def do_POST(self) -> None:
        n = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(n)
        try:
            data = json.loads(raw.decode("utf-8"))
        except json.JSONDecodeError:
            self.send_response(400)
            self.end_headers()
            return
        events = data.get("events", [data])
        with LOG.open("a", encoding="utf-8") as f:
            for ev in events:
                f.write(json.dumps(ev, separators=(",", ":")) + "\n")
        self.send_response(204)
        self.end_headers()
        print("wrote", len(events), "events ->", LOG)

    def do_GET(self) -> None:
        body = b'{"ok":true,"log":"store/playtest/events.jsonl"}\n'
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    host, port = "0.0.0.0", 8787
    print(f"playtest ingest on http://{host}:{port}")
    print("point analytics.cfg endpoint at this URL + /")
    ThreadingHTTPServer((host, port), Handler).serve_forever()
