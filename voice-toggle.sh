#!/usr/bin/env bash
# Toggle voice recording. First press: start. Second press: stop, transcribe, clipboard.
# Hotkey: Right Ctrl (via pynput listener)

set -uo pipefail

WHISPER_DIR="/mnt/secondary/whisper"
VENV="$WHISPER_DIR/venv/bin/python3"
TRANSCRIBE="$WHISPER_DIR/transcribe.py"
REC_FILE="$WHISPER_DIR/recording.wav"
PID_FILE="${XDG_RUNTIME_DIR:-/tmp}/voice-toggle.pid"

LOG="$WHISPER_DIR/voice.log"
DISPLAY="${DISPLAY:-$(w -hs "$USER" 2>/dev/null | awk '{print $3}' | grep : | head -1)}"
DISPLAY="${DISPLAY:-:0}"
export DISPLAY

note() {
    echo "$(date '+%H:%M:%S') $1" >> "$LOG"
    notify-send -t 3000 "Voice" "$1" 2>/dev/null || true
}


if [[ -f "$PID_FILE" ]]; then
    PID=$(cat "$PID_FILE")
    rm -f "$PID_FILE"

    if kill -0 "$PID" 2>/dev/null; then
        kill -INT "$PID" 2>/dev/null
        # Wait for ffmpeg to flush the WAV (it writes on exit)
        for _ in $(seq 1 50); do
            kill -0 "$PID" 2>/dev/null || break
            sleep 0.1
        done
        kill -9 "$PID" 2>/dev/null || true
        sleep 0.3
    fi

    FSIZE=$(stat -c%s "$REC_FILE" 2>/dev/null || echo 0)
    if [[ ! -f "$REC_FILE" ]] || [[ "$FSIZE" -lt 1000 ]]; then
        note "No audio (${FSIZE}B)"
        rm -f "$REC_FILE"
        exit 1
    fi

    note "Transcribing..."
    TEXT=$(HF_HOME="$WHISPER_DIR/models" "$VENV" -I "$TRANSCRIBE" "$REC_FILE" 2>/dev/null)

    if [[ -z "$TEXT" ]]; then
        note "Nothing recognized"
        rm -f "$REC_FILE"
        exit 1
    fi

    printf '%s' "$TEXT" | xclip -selection clipboard
    note "$TEXT"
    rm -f "$REC_FILE"
else
    rm -f "$REC_FILE"

    nohup ffmpeg -y -f pulse -i default -ac 1 -ar 16000 "$REC_FILE" </dev/null >/dev/null 2>&1 &
    echo $! > "$PID_FILE"
    disown

    note "Listening..."
fi
