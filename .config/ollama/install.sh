#!/usr/bin/env bash
# macOS: Qwen3.6 (MLX) no Ollama e mais memória para a GPU. Linux (GTX 1660 Ti, 6 GB): Qwen3.5 4B.
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"

if [ "$(uname)" = Linux ]; then
  ollama pull qwen3.5:4b-q4_K_M
  ollama create qwen3.5-coder -f "$DIR/qwen3.5-coder.Modelfile"
  exit
fi

PLIST="com.andrematias.iogpu-wired-limit.plist"

ollama pull qwen3.6:35b-a3b-coding-nvfp4
ollama create qwen3.6-coder -f "$DIR/qwen3.6-coder.Modelfile"

sudo cp "$DIR/$PLIST" "/Library/LaunchDaemons/$PLIST"
sudo chown root:wheel "/Library/LaunchDaemons/$PLIST"
sudo chmod 644 "/Library/LaunchDaemons/$PLIST"
sudo launchctl bootout system "/Library/LaunchDaemons/$PLIST" 2>/dev/null || true
sudo launchctl bootstrap system "/Library/LaunchDaemons/$PLIST"

sysctl iogpu.wired_limit_mb
