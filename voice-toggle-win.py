"""Windows version of voice-toggle: listener, recorder and transcriber in one process.

Right Ctrl starts recording, Right Ctrl again stops. The text lands in the clipboard.
Sounds: high beep = listening, low beep = stopped, two beeps = text is in the
clipboard, long low tone = nothing recognized or an error (see voice.log).

voice.log holds status lines only, never the spoken text.
Test a WAV without the microphone: voice-toggle-win.py --file some.wav
"""
import ctypes
import logging
import queue
import sys
import threading
import time
import winsound
from pathlib import Path

HERE = Path(__file__).resolve().parent
MODEL_SIZE = "base.en"
LANGUAGE = "en"
SAMPLE_RATE = 16000
MAX_SECONDS = 300  # stops by itself if the second press is forgotten

logging.basicConfig(filename=HERE / "voice.log", level=logging.INFO,
                    format="%(asctime)s %(message)s", encoding="utf-8")
log = logging.getLogger("voice-toggle")
log.setLevel(logging.INFO)
logging.getLogger("faster_whisper").setLevel(logging.WARNING)
logging.getLogger("httpx").setLevel(logging.WARNING)


def load_model():
    from faster_whisper import WhisperModel
    args = dict(device="cpu", compute_type="int8", download_root=str(HERE / "models"))
    try:
        return WhisperModel(MODEL_SIZE, local_files_only=True, **args)
    except Exception:  # not downloaded yet
        return WhisperModel(MODEL_SIZE, **args)


def transcribe(model, audio):
    segments, _ = model.transcribe(audio, vad_filter=True, language=LANGUAGE)
    return " ".join(s.text.strip() for s in segments).strip()


def beep(*tones):
    for freq, ms in tones:
        winsound.Beep(freq, ms)


class Recorder:
    def __init__(self):
        self.stream = None
        self.chunks = []

    def start(self):
        import sounddevice as sd
        self.chunks = []
        stream = sd.InputStream(samplerate=SAMPLE_RATE, channels=1, dtype="float32",
                                callback=lambda data, *_: self.chunks.append(data.copy()))
        try:
            stream.start()
        except Exception:
            stream.close()
            raise
        self.stream = stream

    def stop(self):
        import numpy as np
        stream, self.stream = self.stream, None
        stream.stop()
        stream.close()
        if not self.chunks:
            return np.zeros(0, dtype="float32")
        return np.concatenate(self.chunks)[:, 0]


def worker(events, model):
    import pyperclip
    rec = Recorder()
    deadline = None
    while True:
        try:
            timeout = max(0, deadline - time.monotonic()) if deadline else None
            try:
                events.get(timeout=timeout)
            except queue.Empty:
                log.info("Stopped after %d s", MAX_SECONDS)
            if rec.stream is None:
                rec.start()
                deadline = time.monotonic() + MAX_SECONDS
                log.info("Listening")
                beep((880, 120))
                continue
            deadline = None
            audio = rec.stop()
            beep((440, 120))
            log.info("Transcribing %.1f s", len(audio) / SAMPLE_RATE)
            text = transcribe(model, audio) if len(audio) else ""
            if text:
                pyperclip.copy(text)
                log.info("Copied %d characters", len(text))
                beep((880, 80), (1175, 80))
            else:
                log.info("Nothing recognized")
                beep((220, 350))
        except Exception:
            deadline = None
            log.exception("Failed")
            beep((220, 350))


def main():
    if sys.argv[1:2] == ["--file"] and len(sys.argv) == 3:
        print(transcribe(load_model(), sys.argv[2]))
        return
    kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
    kernel32.CreateMutexW(None, False, "voice-toggle-listener")
    if ctypes.get_last_error() == 183:  # ERROR_ALREADY_EXISTS
        return
    from pynput.keyboard import Key, Listener
    model = load_model()
    events = queue.Queue()
    threading.Thread(target=worker, args=(events, model), daemon=True).start()
    held = False

    def on_press(key):
        nonlocal held
        if key == Key.ctrl_r and not held:  # ignore auto-repeat while held
            held = True
            events.put(1)

    def on_release(key):
        nonlocal held
        if key == Key.ctrl_r:
            held = False

    log.info("Ready")
    with Listener(on_press=on_press, on_release=on_release) as listener:
        listener.join()


if __name__ == "__main__":
    try:
        main()
    except Exception:
        log.exception("Stopped")
        raise
