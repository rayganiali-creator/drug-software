"""Capture the installable build with isolated test data on an emulator."""
import itertools
import json
from pathlib import Path
import subprocess
import sys
import time
from xml.etree import ElementTree as ET

PACKAGE = "health.medsmarter.medsmarter_mobile"
ACTIVITY = f"{PACKAGE}/.MainActivity"


def adb(*args, **kwargs):
    return subprocess.run(["adb", *args], check=True, capture_output=True, **kwargs).stdout


def start():
    result = adb("shell", "am", "start", "-W", "-n", ACTIVITY).decode()
    if "Status: ok" not in result:
        raise RuntimeError(result)


def screenshot(directory, name, expected=None):
    for _ in range(20):
        try:
            adb("shell", "uiautomator", "dump", "/sdcard/phase21-window.xml")
            view = adb("shell", "cat", "/sdcard/phase21-window.xml")
        except subprocess.CalledProcessError:
            time.sleep(1)
            continue
        if PACKAGE.encode() in view and (expected is None or expected.encode() in view):
            break
        time.sleep(1)
    else:
        raise RuntimeError(f"The app interface did not appear for {name}")
    (directory / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))


def set_preferences(palette, english, dark, scale, medications, role="patient"):
    data = ET.Element("map")
    ET.SubElement(data, "string", {"name": "flutter.local.profile"}).text = json.dumps(
        {"name": "Sara" if english else "سارا", "role": role},
        ensure_ascii=False,
    )
    ET.SubElement(data, "string", {"name": "flutter.local.palette"}).text = palette
    for key, value in (("english", english), ("dark", dark)):
        ET.SubElement(data, "boolean", {"name": f"flutter.local.{key}", "value": str(value).lower()})
    # Legacy Flutter SharedPreferences stores doubles as prefixed strings.
    ET.SubElement(data, "string", {"name": "flutter.local.scale"}).text = (
        "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu" + str(scale)
    )
    if medications:
        labels = ["Sample medication"] if english else ["داروی نمونه"]
        ET.SubElement(data, "string", {"name": f"flutter.local.reminder.{labels[0]}"}).text = (
            "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!" + json.dumps(["480", "840", "1200"])
        )
        ET.SubElement(data, "string", {"name": "flutter.local.medications"}).text = (
            "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!" + json.dumps(labels, ensure_ascii=False)
        )
    adb("shell", "am", "force-stop", PACKAGE)
    adb("shell", "run-as", PACKAGE, "mkdir", "-p", "shared_prefs")
    adb(
        "shell", f"run-as {PACKAGE} sh -c 'cat > shared_prefs/FlutterSharedPreferences.xml'",
        input=ET.tostring(data, encoding="utf-8", xml_declaration=True),
    )


def main():
    apk, output = Path(sys.argv[1]), Path(sys.argv[2])
    output.mkdir(parents=True, exist_ok=True)
    adb("install", str(apk))
    adb("shell", "wm", "size", "1080x2280")
    adb("shell", "wm", "density", "480")
    start()
    screenshot(output, "fresh-start-fa-light", "نقش خود را انتخاب کنید")
    set_preferences("blue", False, False, 1.0, False)
    start()
    screenshot(output, "empty-home-fa-light", "برنامه مصرف امروز")
    for palette, english, dark, scale in itertools.chain(
        itertools.product(("teal", "blue", "sage", "plum"), (False, True), (False, True), (1.0,)),
        itertools.product(("blue",), (False, True), (False, True), (1.3,)),
    ):
        set_preferences(palette, english, dark, scale, True)
        start()
        language = "en" if english else "fa"
        mode = "dark" if dark else "light"
        screenshot(output, f"fixture-{palette}-{language}-{mode}-{scale}", "Next unrecorded dose" if english else "نوبت بعدی دارو")

    for role in ("physician", "pharmacist"):
        set_preferences("teal", False, False, 1.0, False, role=role)
        start()
        screenshot(output, f"{role}-home-fa", "پایش بیماران تنها پس از تأیید هویت حرفه‌ای و اجازه بیمار فعال می‌شود.")



if __name__ == "__main__":
    main()
