#!/usr/bin/env bash
# Configura o Qwen3.6 (MLX) no Ollama e libera mais memória para a GPU no macOS.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST="com.andrematias.iogpu-wired-limit.plist"

ollama pull qwen3.6:35b-a3b-coding-nvfp4
ollama create qwen3.6-coder -f "$DIR/qwen3.6-coder.Modelfile"

sudo cp "$DIR/$PLIST" "/Library/LaunchDaemons/$PLIST"
sudo chown root:wheel "/Library/LaunchDaemons/$PLIST"
sudo chmod 644 "/Library/LaunchDaemons/$PLIST"
sudo launchctl bootout system "/Library/LaunchDaemons/$PLIST" 2>/dev/null || true
sudo launchctl bootstrap system "/Library/LaunchDaemons/$PLIST"

sysctl iogpu.wired_limit_mb
