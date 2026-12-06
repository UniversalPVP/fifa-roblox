"""Loopback-only durable store for the disposable Studio profile playtest."""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import threading
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen


HOST = "127.0.0.1"
PORT = 34879
KEY = re.compile(r"/qa/profile/(-?[0-9]{1,20})\Z")
HEADER = {"X-Plein-Axe-QA": "profile-store", "Content-Type": "application/json"}
MAX_BODY = 128 * 1024
EMPTY = {"version": 0}


class ProfileFile:
    def __init__(self, path):
        self.path = path
        self.lock = threading.Lock()
        path.parent.mkdir(parents=True, exist_ok=True)

    def _read(self):
        try:
            with self.path.open(encoding="utf-8") as source:
                return json.load(source)
        except FileNotFoundError:
            return {}

    def get(self, key):
        with self.lock:
            return self._read().get(key, EMPTY)

    def update(self, key, version, value):
        with self.lock:
            players = self._read()
            prior = players.get(key, EMPTY)
            if prior["version"] != version:
                return False, prior

            players[key] = {"version": version + 1, "value": value}
            name = None
            try:
                with tempfile.NamedTemporaryFile(
                    mode="w", encoding="utf-8", dir=self.path.parent, delete=False
                ) as target:
                    name = target.name
                    json.dump(players, target, indent=2, sort_keys=True, allow_nan=False)
                    target.flush()
                    os.fsync(target.fileno())
                os.replace(name, self.path)
            finally:
                if name is not None:
                    Path(name).unlink(missing_ok=True)
            return True, players[key]


class ProfileServer(ThreadingHTTPServer):
    def __init__(self, port, path):
        self.profiles = ProfileFile(path)
        super().__init__((HOST, port), ProfileHandler)


class ProfileHandler(BaseHTTPRequestHandler):
    def log_message(self, _format, *args):
        return

    def reply(self, status, value):
        data = json.dumps(value, allow_nan=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def key(self):
        if self.headers.get("X-Plein-Axe-QA") != HEADER["X-Plein-Axe-QA"]:
            self.reply(403, {"error": "test adapter header required"})
            return None
        match = KEY.fullmatch(self.path)
        if not match:
            self.reply(404, {"error": "unknown route"})
            return None
        return match[1]

    def do_GET(self):
        if self.path == "/qa/health":
            self.reply(200, {"store": "PleinAxeStudioProfile"})
            return
        key = self.key()
        if key is not None:
            self.reply(200, self.server.profiles.get(key))

    def do_PUT(self):
        key = self.key()
        if key is None:
            return
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= MAX_BODY:
                raise ValueError("bad size")
            payload = json.loads(self.rfile.read(size))
            version, value = payload["version"], payload["value"]
            if type(version) is not int or version < 0 or not isinstance(value, dict):
                raise ValueError("bad profile")
        except (ValueError, KeyError, TypeError):
            self.reply(400, {"error": "invalid profile update"})
            return
        try:
            ok, current = self.server.profiles.update(key, version, value)
        except (OSError, ValueError):
            self.reply(500, {"error": "could not write profile file"})
            return
        self.reply(200 if ok else 409, current)


def request(base, player, update=None, authorized=True):
    path = f"{base}/qa/profile/{player}"
    data = json.dumps(update).encode() if update is not None else None
    call = Request(path, data, HEADER if authorized else {}, method="PUT" if data else "GET")
    try:
        with urlopen(call, timeout=5) as response:
            return response.status, json.load(response)
    except HTTPError as response:
        with response:
            return response.code, json.load(response)


@contextmanager
def child_server(path):
    command = [sys.executable, __file__, "--port", "0", "--file", str(path)]
    child = subprocess.Popen(command, stdout=subprocess.PIPE, text=True)
    try:
        endpoint = json.loads(child.stdout.readline())["url"]
        yield endpoint
    finally:
        child.terminate()
        child.wait(timeout=5)
        child.stdout.close()


def self_test():
    example = {
        "drills": {"movement": {"medal": "gold", "time": 5.4}},
        "settings": {"view": 2, "audio": 0.4, "bindings": {"keyboard": {"shoot": "G"}}},
        "team": {"formation": "4-4-2", "lineup": list(range(1, 12))},
    }
    with tempfile.TemporaryDirectory() as temp:
        file = Path(temp, "profile.json")
        with child_server(file) as server:
            assert request(server, "-1", authorized=False)[0] == 403
            assert request(server, "-1") == (200, {"version": 0})
            assert request(server, "-1", {"version": 0, "value": example}) == (
                200, {"version": 1, "value": example}
            )
            assert request(server, "-1", {"version": 0, "value": {}})[0] == 409
            assert request(server, "-2") == (200, {"version": 0})
        updated = {**example, "team": {"formation": "3-5-2"}}
        with child_server(file) as server:
            assert request(server, "-1") == (200, {"version": 1, "value": example})
            assert request(server, "-1", {"version": 1, "value": updated}) == (
                200, {"version": 2, "value": updated}
            )
        assert json.loads(file.read_text(encoding="utf-8"))["-1"]["value"] == updated
    print("Loopback profile store passed access, version, isolation and process-restart checks.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=PORT)
    parser.add_argument("--file", type=Path, default=Path("build/studio-profile-qa.json"))
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return
    with ProfileServer(args.port, args.file.resolve()) as server:
        print(json.dumps({"url": f"http://{HOST}:{server.server_port}", "file": str(server.profiles.path)}), flush=True)
        server.serve_forever()


if __name__ == "__main__":
    main()
