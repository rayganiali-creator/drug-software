"""Capture the installable build with isolated test data on an emulator."""
import itertools
import json
import re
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
    if expected in ("Morning", "صبح"):
        for node in ET.fromstring(view).iter("node"):
            if expected in (node.get("text", ""), node.get("content-desc", "")):
                left, top, right, bottom = map(int, re.findall(r"\d+", node.attrib["bounds"]))
                adb("shell", "input", "tap", str((left + right) // 2), str((top + bottom) // 2))
                time.sleep(0.3)
                break
    (directory / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p"))


def set_preferences(palette, english, dark, scale, medications):
    data = ET.Element("map")
    ET.SubElement(data, "string", {"name": "flutter.local.profile"}).text = json.dumps(
        {"name": "Sara" if english else "سارا", "role": "patient"},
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
        labels = ["Morning", "Evening"] if english else ["صبح", "عصر"]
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
    screenshot(output, "fresh-start-fa-light", "ساخت پروفایل روی گوشی")
    set_preferences("blue", False, False, 1.0, False)
    start()
    screenshot(output, "empty-home-fa-light", "دارویی ثبت نشده است")
    for palette, english, dark, scale in itertools.chain(
        itertools.product(("teal", "blue", "sage", "plum"), (False, True), (False, True), (1.0,)),
        itertools.product(("blue",), (False, True), (False, True), (1.3,)),
    ):
        set_preferences(palette, english, dark, scale, True)
        start()
        language = "en" if english else "fa"
        mode = "dark" if dark else "light"
        screenshot(output, f"fixture-{palette}-{language}-{mode}-{scale}", "Next unrecorded dose" if english else "نوبت ثبت‌نشدهٔ بعدی")


if __name__ == "__main__":
    main()
