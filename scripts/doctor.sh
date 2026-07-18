#!/usr/bin/env bash
# =============================================================================
# instagram-ingest — health check. Prints a pass/fail line per dependency.
# Exit code 0 = ready to ingest; non-zero = something required is missing.
# =============================================================================
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
# shellcheck source=scripts/_env.sh
. "$HERE/_env.sh"

COOKIES="$HOME/.config/ig-ingest/cookies.txt"
NJSON="$ROOT/config/notion.json"
fail=0

pass() { printf '\033[1;32m✓\033[0m %s\n' "$*"; }
miss() { printf '\033[1;31m✗\033[0m %s\n' "$*"; fail=1; }
note() { printf '\033[1;33m!\033[0m %s\n' "$*"; }

echo "instagram-ingest doctor"
echo "-----------------------"

# --- required system + python tools ---
command -v ffmpeg  >/dev/null 2>&1 && pass "ffmpeg    $(ffmpeg -version 2>/dev/null | head -1 | awk '{print $3}')" || miss "ffmpeg not found        -> run scripts/setup.sh"
command -v ffprobe >/dev/null 2>&1 && pass "ffprobe   present" || miss "ffprobe not found       -> run scripts/setup.sh"
command -v gallery-dl >/dev/null 2>&1 && pass "gallery-dl $(gallery-dl --version 2>/dev/null)" || miss "gallery-dl not found    -> run scripts/setup.sh"
command -v yt-dlp     >/dev/null 2>&1 && pass "yt-dlp    $(yt-dlp --version 2>/dev/null)" || miss "yt-dlp not found        -> run scripts/setup.sh"

if "$IG_PY" -c "import faster_whisper" >/dev/null 2>&1; then
  pass "faster-whisper importable ($IG_PY)"
else
  miss "faster-whisper not importable -> run scripts/setup.sh"
fi

# --- credentials / config (required to actually write to Notion) ---
if [ -s "$COOKIES" ]; then pass "Instagram cookies present ($COOKIES)"; else miss "cookies missing         -> see docs/COOKIES.md"; fi

if [ -f "$NJSON" ]; then
  if grep -q "REPLACE_WITH" "$NJSON" 2>/dev/null; then
    miss "config/notion.json still has placeholder values -> see docs/NOTION.md"
  else
    pass "config/notion.json present"
  fi
else
  miss "config/notion.json missing -> copy config/notion.example.json and fill it (docs/NOTION.md)"
fi

# --- Composio MCP note (can't be auto-checked from a shell) ---
note "Composio MCP + Notion connection is checked at run time by Claude, not here."

echo "-----------------------"
if [ "$fail" -eq 0 ]; then
  pass "All required dependencies look good. Try:  /ingest <instagram-url>"
else
  echo -e "\033[1;31mSome required items are missing (see ✗ above).\033[0m"
fi
exit "$fail"
