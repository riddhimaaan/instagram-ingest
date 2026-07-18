#!/usr/bin/env bash
# Transcribe video(s) in a post dir. Writes <dir>/transcript.txt, prints JSON.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/_env.sh
. "$HERE/_env.sh"
DEST="${1:?usage: transcribe.sh <post-dir>}"
"$IG_PY" "$HERE/transcribe.py" "$DEST"
