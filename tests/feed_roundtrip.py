"""Drive the signed release through the game against a loopback-only test host."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import threading
import zipfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT/"build"
with zipfile.ZipFile(BUILD/"dhaka-release.apk") as z:
    config = json.loads(z.read("assets/update-build.json"))


class ReleaseHandler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        return

    def do_GET(self):
        prefix = f"/{config['repo'] or 'sample/coach'}/releases/"
        if self.path == prefix+"latest/download/coach-update.json":
            return self.redirect("/signed.json")
        if self.path == prefix+"download/v"+config["version"]+"/dhaka-release.apk":
            return self.redirect("/download.apk?test=1")
        paths = {"/signed.json":"coach-update.json","/download.apk?test=1":"dhaka-release.apk"}
        if self.path not in paths:
            return self.send_error(404)
        p = BUILD/paths[self.path]
        self.send_response(200)
        self.send_header("Content-Type","application/octet-stream")
        self.send_header("Content-Length",str(p.stat().st_size))
        self.end_headers()
        with p.open('rb') as src:
            shutil.copyfileobj(src,self.wfile)

    def redirect(self, destination):
        self.send_response(302)
        self.send_header("Location", f"http://127.0.0.1:{self.server.server_port}"+destination)
        self.end_headers()


with ThreadingHTTPServer(("127.0.0.1",0), ReleaseHandler) as server, tempfile.TemporaryDirectory() as home:
    threading.Thread(target=server.serve_forever,daemon=True).start()
    try:
        env = dict(os.environ, XDG_DATA_HOME=home)
        cfg = Path(home)/"client.json"
        cfg.write_text(json.dumps(config))
        proc = subprocess.run(["timeout","75","godot","--headless","--script","../tests/feed_roundtrip.gd",
                               "--",str(cfg),str(server.server_port)],cwd=ROOT/"game",
                              env=env,timeout=90,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
        print(proc.stdout,end="")
        if proc.returncode or "ERROR:" in proc.stdout or "UPDATE ROUNDTRIP PASSED" not in proc.stdout:
            raise SystemExit(1)
    finally:
        server.shutdown()
