#!/usr/bin/python3
"""Starts the installed app on a local page with ads and checks that they are gone.

Usage: xvfb-run smoke.py [screenshot.png]    (as a package: /usr/share/forgetube, else FORGETUBE=<folder>)
"""

import http.server
import json
import os
import subprocess
import sys
import tempfile
import threading
from pathlib import Path

sys.path.insert(0, os.environ.get("FORGETUBE", "/usr/share/forgetube"))

from forgetube.app import App
from gi.repository import GLib

PAGE = b"""<!doctype html><title>fixture</title><body style="background:#fff">
<h1 id="title">A video</h1>
<div id="masthead-ad">AD</div>
<button aria-label="Skip ad" onclick="window.skipped = true">Skip</button>
<script>window.onload = () => document.body.insertAdjacentHTML('beforeend', '<div id="player-ads">LATE AD</div>')</script>
<script src="/pagead/ad.js"></script><script src="/normal.js"></script>"""
CHECK = """JSON.stringify({
  title: document.getElementById('title').offsetHeight > 0,
  ad: document.getElementById('masthead-ad').offsetHeight > 0,
  late: document.getElementById('player-ads').offsetHeight > 0,
  skipped: window.skipped === true})"""
asked = []


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        asked.append(self.path)
        self.send_response(200)
        self.send_header("Content-Type", "text/html" if self.path == "/" else "text/javascript")
        self.end_headers()
        self.wfile.write(PAGE if self.path == "/" else b"")

    def log_message(self, *_):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
threading.Thread(target=server.serve_forever, daemon=True).start()
folder = Path(tempfile.mkdtemp())
app = App(folder / "data", folder / "cache", f"http://127.0.0.1:{server.server_port}/")
result = {}


def look():
    def done(web, answer):
        result.update(json.loads(web.evaluate_javascript_finish(answer).to_string()))
        if len(sys.argv) > 1:
            subprocess.run(["import", "-window", "root", sys.argv[1]], check=False)
        app.quit()
    app.window.web.evaluate_javascript(CHECK, -1, None, None, None, done)


GLib.timeout_add_seconds(8, look)
GLib.timeout_add_seconds(60, app.quit)
app.run(["forgetube"])

print(result, asked)
assert result == {"title": True, "ad": False, "late": False, "skipped": True}
assert "/normal.js" in asked, "the page did not load its own script"
assert "/pagead/ad.js" not in asked, "a request to an ad address was not blocked"
print("ok    ads are hidden, skipped and not requested")
