#!/usr/bin/env bash
# =============================================================================
# instagram-ingest — one-shot dependency installer.
#
# Installs everything the plugin needs:
#   - ffmpeg (system package)      : frame extraction / audio decode
#   - a private Python virtualenv  : gallery-dl, yt-dlp, faster-whisper
#   - working directories          : ~/.config/ig-ingest , ~/ig_ingest
#
# Safe to run repeatedly (idempotent). Works on macOS (Homebrew) and Linux
# (apt / dnf / pacman / zypper). On Windows, run inside WSL.
#
# Optional environment variables (used for a fully non-interactive install):
#   IG_NOTION_ACCOUNT      -> writes config/notion.json "account"
#   IG_NOTION_DATABASE_ID  -> writes config/notion.json "database_id"
#   IG_WHISPER_MODEL       -> whisper model to prefetch (default: base)
# =============================================================================
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
IG_VENV="${IG_VENV:-$HOME/.local/share/ig-ingest/venv}"
CONFIG_DIR="$HOME/.config/ig-ingest"
DATA_DIR="$HOME/ig_ingest"
WHISPER_MODEL="${IG_WHISPER_MODEL:-base}"

say()  { printf '\033[1;36m›\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m✗ %s\033[0m\n' "$*" >&2; exit 1; }

SUDO=""
if [ "$(id -u)" -ne 0 ]; then SUDO="sudo"; fi

# ---------------------------------------------------------------------------
# 1. ffmpeg (system package)
# ---------------------------------------------------------------------------
install_ffmpeg() {
  if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then
    ok "ffmpeg already installed"
    return
  fi
  say "Installing ffmpeg…"
  if   command -v brew    >/dev/null 2>&1; then brew install ffmpeg
  elif command -v apt-get >/dev/null 2>&1; then $SUDO apt-get update -y && $SUDO apt-get install -y ffmpeg
  elif command -v dnf     >/dev/null 2>&1; then $SUDO dnf install -y ffmpeg || $SUDO dnf install -y ffmpeg-free
  elif command -v pacman  >/dev/null 2>&1; then $SUDO pacman -Sy --noconfirm ffmpeg
  elif command -v zypper  >/dev/null 2>&1; then $SUDO zypper install -y ffmpeg
  else
    die "Could not find a supported package manager (brew/apt/dnf/pacman/zypper). Please install ffmpeg manually, then re-run."
  fi
  command -v ffmpeg >/dev/null 2>&1 || die "ffmpeg still not on PATH after install."
  ok "ffmpeg installed"
}

# ---------------------------------------------------------------------------
# 2. Python virtualenv + tools (gallery-dl, yt-dlp, faster-whisper)
# ---------------------------------------------------------------------------
find_python() {
  for c in python3.12 python3.11 python3.10 python3 python; do
    if command -v "$c" >/dev/null 2>&1; then echo "$c"; return; fi
  done
  return 1
}

install_python_tools() {
  local PY; PY="$(find_python)" || die "python3 not found. Install Python 3.9+ and re-run."
  say "Using base Python: $PY ($("$PY" --version 2>&1))"

  if [ ! -x "$IG_VENV/bin/python" ]; then
    say "Creating virtualenv at $IG_VENV …"
    "$PY" -m venv "$IG_VENV" 2>/dev/null || {
      warn "python venv module missing — trying to install it (Debian/Ubuntu need python3-venv)."
      if command -v apt-get >/dev/null 2>&1; then $SUDO apt-get install -y python3-venv python3-pip; fi
      "$PY" -m venv "$IG_VENV"
    }
  fi
  ok "virtualenv ready"

  say "Installing Python tools (gallery-dl, yt-dlp, faster-whisper)…"
  "$IG_VENV/bin/python" -m pip install --quiet --upgrade pip
  "$IG_VENV/bin/python" -m pip install --quiet --upgrade -r "$ROOT/requirements.txt"
  ok "Python tools installed"
}

# ---------------------------------------------------------------------------
# 3. Directories + config
# ---------------------------------------------------------------------------
setup_dirs() {
  mkdir -p "$CONFIG_DIR" "$DATA_DIR"
  ok "created $CONFIG_DIR and $DATA_DIR"

  # notion.json — from env vars if provided, else leave a template to fill in
  local NJSON="$ROOT/config/notion.json"
  if [ -n "${IG_NOTION_ACCOUNT:-}" ] && [ -n "${IG_NOTION_DATABASE_ID:-}" ]; then
    printf '{\n  "account": "%s",\n  "database_id": "%s"\n}\n' \
      "$IG_NOTION_ACCOUNT" "$IG_NOTION_DATABASE_ID" > "$NJSON"
    ok "wrote config/notion.json from environment variables"
  elif [ ! -f "$NJSON" ]; then
    warn "config/notion.json not set yet — you'll add your Notion account + database_id (see docs/NOTION.md)."
  else
    ok "config/notion.json already present"
  fi
}

# ---------------------------------------------------------------------------
# 4. Prefetch the Whisper model (optional, speeds up first reel)
# ---------------------------------------------------------------------------
prefetch_whisper() {
  say "Prefetching Whisper model '$WHISPER_MODEL' (one-time download)…"
  "$IG_VENV/bin/python" - "$WHISPER_MODEL" <<'PY' || warn "Whisper prefetch skipped (it will download on first reel)."
import sys
from faster_whisper import WhisperModel
WhisperModel(sys.argv[1], device="cpu", compute_type="int8")
print("ok")
PY
  ok "Whisper model ready"
}

# ---------------------------------------------------------------------------
main() {
  say "Setting up instagram-ingest…"
  install_ffmpeg
  install_python_tools
  setup_dirs
  prefetch_whisper
  echo
  ok "Dependencies installed."
  echo
  say "Two things you still need to do (see README):"
  echo "   1. Instagram cookies  -> $CONFIG_DIR/cookies.txt   (docs/COOKIES.md)"
  echo "   2. Notion + Composio  -> config/notion.json         (docs/NOTION.md)"
  echo
  say "Then verify everything with:"
  echo "   bash \"$HERE/doctor.sh\""
}
main "$@"
