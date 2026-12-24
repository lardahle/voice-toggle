#!/usr/bin/env python3
"""Transcribe a WAV file with faster-whisper (CPU, int8)."""
import sys
import os

MODEL_SIZE = "base.en"
MODEL_DIR = "/mnt/secondary/whisper/models"

def transcribe(path):
    os.environ["HF_HOME"] = MODEL_DIR
    from faster_whisper import WhisperModel
    model = WhisperModel(MODEL_SIZE, device="cpu", compute_type="int8",
                         download_root=MODEL_DIR)
    segments, _ = model.transcribe(path, vad_filter=True, language="en")
    text = " ".join(seg.text.strip() for seg in segments).strip()
    return text

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: transcribe.py <wav_file>", file=sys.stderr)
        sys.exit(1)
    text = transcribe(sys.argv[1])
    print(text)
