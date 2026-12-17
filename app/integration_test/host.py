"""Helper for app_test.dart. It runs on the computer next to the emulator or simulator.

usage: python3 host.py android|ios <folder for screenshots>

GET  /shot/<name>  saves a picture of the whole screen
GET  /allow        allows notifications (Android)
POST /chat         stands in for OpenRouter, so that no key is needed
"""

import json
import re
import subprocess
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

platform, folder = sys.argv[1], Path(sys.argv[2])
folder.mkdir(parents=True, exist_ok=True)
APP = "io.github.justadev20.questgrove"


class Host(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/allow":
            if platform == "android":
                permission = "android.permission.POST_NOTIFICATIONS"
                # Fails before Android 13, which does not have this permission.
                subprocess.run(["adb", "shell", "pm", "grant", APP, permission])
            return self.answer({})
        name = re.fullmatch(r"/shot/([\w-]+)", self.path)
        if not name:
            return self.send_error(404)
        target = folder / f"{platform}-{name[1]}.png"
        if platform == "android":
            picture = subprocess.run(["adb", "exec-out", "screencap", "-p"], check=True, capture_output=True)
            target.write_bytes(picture.stdout)
        else:
            subprocess.run(["xcrun", "simctl", "io", "booted", "screenshot", str(target)], check=True)
        self.answer({})

    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["content-length"])))
        if "response_format" in body:
            practice = [
                {"text": text, "effort": effort}
                for text, effort in [
                    ("Fly for ten minutes", "easy"),
                    ("Check the battery and props", "easy"),
                    ("Practise a slow orbit", "medium"),
                    ("Film one smooth pan", "medium"),
                    ("Edit and share a short clip", "hard"),
                ]
            ]
            own = {
                "catalogId": "",
                "name": "Drone flying",
                "icon": "camera",
                "sensitive": False,
                "practices": practice,
                "milestones": ["First clean landing", "First edited clip", "First sunrise flight"],
            }
            text = json.dumps({"areas": [{**own, "catalogId": "photography", "name": ""}, own]})
        else:
            text = "Start with the smallest quest. Two minutes count, and your streak is safe."
        self.answer({"choices": [{"message": {"content": text}}]})

    def answer(self, body):
        data = json.dumps(body).encode()
        self.send_response(200)
        self.send_header("content-type", "application/json")
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


ThreadingHTTPServer(("0.0.0.0", 9000), Host).serve_forever()
