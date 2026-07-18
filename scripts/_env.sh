#!/usr/bin/env bash
# Shared environment resolver for instagram-ingest scripts.
# Exposes:
#   $IG_PY   — the python interpreter that has faster-whisper installed
#   PATH     — with the plugin's tool bin dirs prepended (gallery-dl / yt-dlp)
#
# Priority for the interpreter/tools:
#   1. A dedicated venv at $IG_VENV (created by scripts/setup.sh)   <- normal path
#   2. pipx / pip --user installs on ~/.local/bin  + system python3 <- fallback
IG_VENV="${IG_VENV:-$HOME/.local/share/ig-ingest/venv}"

if [ -x "$IG_VENV/bin/python" ]; then
  export PATH="$IG_VENV/bin:$PATH"
  IG_PY="$IG_VENV/bin/python"
else
  export PATH="$HOME/.local/bin:$PATH"
  IG_PY="$(command -v python3 || command -v python || echo python3)"
fi
export IG_PY
