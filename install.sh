#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="${1:-$(cd "$(dirname "$0")" && pwd)}"

echo "Installing voice-toggle to $INSTALL_DIR"

# Create venv and install deps
if [[ ! -d "$INSTALL_DIR/venv" ]]; then
    python3 -m venv "$INSTALL_DIR/venv"
fi
"$INSTALL_DIR/venv/bin/pip" install -q -r "$INSTALL_DIR/requirements.txt"

# Download model on first run
MODEL_DIR="$INSTALL_DIR/models"
mkdir -p "$MODEL_DIR"

# Patch paths in scripts
sed -i "s|WHISPER_DIR=.*|WHISPER_DIR=\"$INSTALL_DIR\"|" "$INSTALL_DIR/voice-toggle.sh"
sed -i "s|TOGGLE = .*|TOGGLE = \"$INSTALL_DIR/voice-toggle.sh\"|" "$INSTALL_DIR/voice-listener.py"

chmod +x "$INSTALL_DIR/voice-toggle.sh"

# Detect display
DISPLAY_NUM=$(w -hs "$USER" 2>/dev/null | awk '{print $3}' | grep : | head -1)
DISPLAY_NUM="${DISPLAY_NUM:-:1}"

# Install systemd service
SERVICE_DIR="$HOME/.config/systemd/user"
mkdir -p "$SERVICE_DIR"
sed "s|INSTALL_DIR|$INSTALL_DIR|g" "$INSTALL_DIR/voice-toggle.service" \
    | sed "s|DISPLAY=:1|DISPLAY=$DISPLAY_NUM|" \
    > "$SERVICE_DIR/voice-toggle.service"

systemctl --user daemon-reload
systemctl --user enable --now voice-toggle.service

echo "Done. Press Right Ctrl to toggle voice recording."
echo "Transcribed text goes to clipboard."
