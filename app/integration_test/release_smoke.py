"""Uses the release APK on a running emulator the way a person would.

usage: python3 release_smoke.py <apk> <folder for screenshots>

It covers what the other test cannot: the shrunken release build, the dialogs
of the system, the home screen widget and a reminder that really appears.
"""

import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

apk, shots = sys.argv[1], Path(sys.argv[2])
shots.mkdir(parents=True, exist_ok=True)
APP = "io.github.justadev20.questgrove"


def adb(*args, check=True):
    run = subprocess.run(["adb", *args], capture_output=True, text=True)
    if check and run.returncode:
        raise RuntimeError(f"adb {' '.join(args)}: {run.stdout}{run.stderr}")
    return run.stdout


def shot(name):
    time.sleep(1)
    picture = subprocess.run(["adb", "exec-out", "screencap", "-p"], check=True, capture_output=True)
    (shots / f"android-release-{name}.png").write_bytes(picture.stdout)


def screen():
    """Everything visible as (label, class, checked, middle)."""
    adb("shell", "rm", "-f", "/sdcard/ui.xml")
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml", check=False)
    try:
        root = ET.fromstring(adb("shell", "cat", "/sdcard/ui.xml"))
    except (RuntimeError, ET.ParseError):
        return []
    found = []
    for node in root.iter("node"):
        label = " ".join(filter(None, (node.get("text"), node.get("content-desc"), node.get("hint"))))
        a, b, c, d = map(int, re.findall(r"-?\d+", node.get("bounds")))
        found.append((label, node.get("class"), node.get("checked") == "true", ((a + c) // 2, (b + d) // 2)))
    return found


def find(pattern, seconds=40, kind=None):
    end = time.time() + seconds
    while time.time() < end:
        seen = screen()
        for node in seen:
            if re.search(pattern, node[0]) and (kind is None or kind in node[1]):
                return node
        time.sleep(1)
    shot("failed")
    raise AssertionError(f"{pattern!r} is not on the screen: {[n[0] for n in seen if n[0]]}")


def tap(pattern, **options):
    x, y = find(pattern, **options)[3]
    adb("shell", "input", "tap", str(x), str(y))
    time.sleep(1.5)


def start():
    adb("shell", "am", "start", "-W", "-n", f"{APP}/.MainActivity")


adb("uninstall", APP, check=False)
adb("root")
adb("wait-for-device")
for scale in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
    adb("shell", "settings", "put", "global", scale, "0")
# "System UI isn't responding" is common on a busy computer and covers the app.
adb("shell", "settings", "put", "global", "hide_error_dialogs", "1")
adb("logcat", "-b", "all", "-c")
adb("install", apk)

# The first day.
start()
tap("^Plant your grove")
tap("", kind="EditText")
adb("shell", "input", "text", "Robin")
tap("^Continue")
for area in ("^Running", "^Daily Walks", "^Yoga"):
    tap(area)
tap("^Continue")
tap("^Daily reminder")
tap("^OK$")
tap("^Allow$")
find("^Reminder at")
shot("1-reminder")
tap("^Show today's quests")
find("Today's quests")
shot("2-today")
tap("", kind="CheckBox")
while re.search("^Continue", find("^Continue|1 day streak")[0]):
    tap("^Continue")

# The widget, added with the button in the settings and the dialog of the launcher.
tap("^Settings")
tap("home screen")
tap("(?i)^add (automatically|to home screen)")
adb("shell", "input", "keyevent", "KEYCODE_HOME")
find("1/3")
shot("3-widget")

# A restart keeps everything.
adb("shell", "am", "force-stop", APP)
start()
find("1 day streak")

# Tomorrow evening: the reminder appears and the widget asks for a visit.
adb("shell", "input", "keyevent", "KEYCODE_HOME")
adb("shell", "settings", "put", "global", "auto_time", "0")
now = int(adb("shell", "date", "+%s"))
hour, minute = map(int, adb("shell", "date", "+%H:%M").split(":"))
evening = now + 86400 + ((23 - hour) * 60 + 30 - minute) * 60
adb("shell", "date", f"@{evening}")
end = time.time() + 180
while f"pkg={APP}" not in adb("shell", "dumpsys", "notification", "--noredact"):
    assert time.time() < end, "The reminder did not appear.\n" + adb("shell", "dumpsys", "alarm")[:20000]
    time.sleep(3)
adb("shell", "cmd", "statusbar", "expand-notifications")
find("Your grove is waiting")
shot("4-notification")
adb("shell", "cmd", "statusbar", "collapse")
# Android asks the widget for an update every 30 minutes. Nobody wants to wait that long.
widgets = adb("shell", "dumpsys", "appwidget").split("\nWidgets:")[1]
number = re.search(r"id=(\d+)(?:(?!\bid=).)*?GroveWidgetProvider", widgets, re.S)[1]
update = ["-a", "android.appwidget.action.APPWIDGET_UPDATE", "--eia", "appWidgetIds", number]
adb("shell", "am", "broadcast", "-n", f"{APP}/.GroveWidgetProvider", *update)
find("New quests are ready", seconds=20)
shot("5-widget-next-day")

log = adb("logcat", "-d", "-b", "crash,events").splitlines()
problems = [line for line in log if APP in line and re.search("am_anr|am_crash|Process:", line)]
assert not problems, problems
print("The release build works.")
