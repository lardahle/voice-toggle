#!/usr/bin/env python3
"""Listen for Right Ctrl and toggle voice recording."""
import os, subprocess, time

# Detect live X display if the env var is wrong
if not os.environ.get("DISPLAY") or os.environ["DISPLAY"] == ":0":
    try:
        out = subprocess.check_output(
            ["pgrep", "-a", "Xorg"], text=True, stderr=subprocess.DEVNULL
        )
        for tok in out.split():
            if tok.startswith(":"):
                os.environ["DISPLAY"] = tok
                break
    except Exception:
        pass

from pynput.keyboard import Key, Listener

TOGGLE = "/mnt/secondary/whisper/voice-toggle.sh"
last_press = 0

def on_press(key):
    global last_press
    if key != Key.ctrl_r:
        return
    now = time.monotonic()
    if now - last_press < 1.5:
        return
    last_press = now
    subprocess.Popen([TOGGLE])

with Listener(on_press=on_press) as listener:
    listener.join()
