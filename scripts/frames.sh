#!/usr/bin/env bash
# Extract ~12 evenly-spread frames from each video into <dir>/frames/ so Claude can "see" the reel.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/_env.sh
. "$HERE/_env.sh"
DEST="${1:?usage: frames.sh <post-dir>}"
FDIR="$DEST/frames"
mkdir -p "$FDIR"

shopt -s nullglob
N=12
for v in "$DEST"/*.mp4; do
  base="$(basename "${v%.*}")"
  dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$v" 2>/dev/null | cut -d. -f1 || true)"
  [ -z "$dur" ] || [ "$dur" -lt 1 ] 2>/dev/null && dur=15
  rate="$N/$dur"   # frames-per-second that yields ~N frames across the whole clip
  ffmpeg -y -i "$v" -vf "fps=${rate},scale=480:-1" "$FDIR/${base}_%03d.jpg" >/dev/null 2>&1 || true
done

ls "$FDIR"/*.jpg 2>/dev/null || true
