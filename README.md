# voice-toggle

Press a key, speak, press again. Transcribed text lands in your clipboard.

Local-only voice-to-text using [faster-whisper](https://github.com/SYSTRAN/faster-whisper) (CTranslate2). No cloud, no GUI, no bloat.

## How it works

1. **Right Ctrl** starts recording via PulseAudio/PipeWire
2. **Right Ctrl** again stops recording
3. faster-whisper transcribes the audio (~1-2s on CPU)
4. Result is copied to clipboard via xclip
5. Desktop notification shows the transcription

## Requirements

- Linux with X11 (Wayland support is possible but untested)
- PulseAudio or PipeWire (with pulse compatibility)
- Python 3.10+
- ffmpeg, xclip, libnotify (notify-send)

```bash
# Debian/Ubuntu
sudo apt install ffmpeg xclip libnotify-bin
```

## Install

```bash
git clone https://github.com/lardahle/voice-toggle.git
cd voice-toggle
bash install.sh
```

The installer creates a venv, downloads the Whisper model (~150MB on first run), and sets up a systemd user service.

## Windows

Needs Python 3.10+ from python.org. No ffmpeg.

```powershell
git clone https://github.com/lardahle/voice-toggle.git
cd voice-toggle
powershell -ExecutionPolicy Bypass -File install.ps1
```

This runs `voice-toggle-win.py` in the background and at every sign-in. Beeps replace the notifications: high = listening, low = stopped, two = text copied, long low = nothing recognized. Recording stops by itself after 5 minutes. Remove it with `install.ps1 -Uninstall`. Key and model are set in `voice-toggle-win.py`.

## Configuration

- **Trigger key**: Edit `voice-listener.py` to change from `Key.ctrl_r` to any key pynput supports
- **Model**: Edit `transcribe.py` to change `MODEL_SIZE` (options: `tiny.en`, `base.en`, `small.en`, `medium.en`, `large-v3`)
- **Language**: Edit `transcribe.py` to change `language="en"` or remove it for auto-detect

## Transcription TODOs

- [ ] Add a local command to transcribe saved recordings without using the hotkey.
- [ ] Export timestamped speaker turns with anonymous labels such as Speaker 1 and Speaker 2.
- [ ] Support optional per-recording speaker names after review, and keep uncertain labels visible.

## Uninstall

```bash
systemctl --user disable --now voice-toggle.service
rm ~/.config/systemd/user/voice-toggle.service
systemctl --user daemon-reload
```

## License

MIT
