#!/usr/bin/env bash
# Download an Instagram reel/post/carousel into ~/ig_ingest/<shortcode>/ as 01/02/03...
# Prints the destination path on the last line; prints the meta JSON just before it.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/_env.sh
. "$HERE/_env.sh"

URL="${1:?usage: download.sh <instagram-url>}"
CONF="$HERE/../config/gallery-dl.conf"
COOKIES="$HOME/.config/ig-ingest/cookies.txt"
BASE="$HOME/ig_ingest"

# --- extract shortcode from the URL (/reel/…, /reels/…, /p/…, /tv/…) ---
SHORTCODE="$(printf '%s' "$URL" | grep -oE '/(reel|reels|p|tv)/[A-Za-z0-9_-]+' | head -1 | grep -oE '[A-Za-z0-9_-]+$' || true)"
[ -z "$SHORTCODE" ] && SHORTCODE="ig_$(date +%s)"
DEST="$BASE/$SHORTCODE"
mkdir -p "$DEST"

# --- primary: gallery-dl (handles reels, posts, carousels; preserves order via {num}) ---
set +e
gallery-dl --config "$CONF" -D "$DEST" -f "{num:>02}.{extension}" --write-metadata "$URL" >"$DEST/.gdl.log" 2>&1
set -e

shopt -s nullglob
MEDIA=("$DEST"/*.jpg "$DEST"/*.jpeg "$DEST"/*.png "$DEST"/*.webp "$DEST"/*.mp4)

# --- fallback: yt-dlp (reels/video) ---
if [ "${#MEDIA[@]}" -eq 0 ]; then
  yt-dlp --cookies "$COOKIES" -o "$DEST/01.%(ext)s" "$URL" >>"$DEST/.gdl.log" 2>&1 || true
  MEDIA=("$DEST"/*.mp4 "$DEST"/*.jpg)
fi

if [ "${#MEDIA[@]}" -eq 0 ]; then
  echo "ERROR: no media downloaded. See $DEST/.gdl.log" >&2
  if grep -qiE "login required|challenge|checkpoint|rate.?limit|429|401|403|not logged in" "$DEST/.gdl.log"; then
    echo "HINT: Instagram cookies look expired/blocked — re-export ~/.config/ig-ingest/cookies.txt (Cookie-Editor -> Netscape)." >&2
  fi
  exit 2
fi

# --- build meta.json and echo it ---
"$IG_PY" "$HERE/build_meta.py" "$DEST" "$URL" "$SHORTCODE"
echo "$DEST"
