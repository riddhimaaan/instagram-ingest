---
description: Install/verify instagram-ingest dependencies (ffmpeg, gallery-dl, yt-dlp, faster-whisper) and check cookies + Notion config.
---

Set up the `instagram-ingest` plugin for this user. Do it in order and report results plainly:

1. Run the installer:
   ```
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/setup.sh"
   ```
   This installs ffmpeg and a private Python venv with gallery-dl, yt-dlp, and faster-whisper. It may ask for a sudo password to install ffmpeg — if it can't use sudo, tell the user which single system package to install.

2. Run the health check and show the user the table:
   ```
   bash "${CLAUDE_PLUGIN_ROOT}/scripts/doctor.sh"
   ```

3. For anything the doctor reports as missing, guide the user:
   - **cookies missing** → walk them through `docs/COOKIES.md` (export Instagram cookies as Netscape `cookies.txt` to `~/.config/ig-ingest/cookies.txt`).
   - **config/notion.json missing/placeholder** → walk them through `docs/NOTION.md` (create the Notion database, connect Notion in Composio, then fill `${CLAUDE_PLUGIN_ROOT}/config/notion.json` with their `account` and `database_id`). If you already know their Composio Notion account alias and a target database_id, offer to write the file for them.
   - **Composio** → confirm the Composio MCP server is connected in Claude and that Notion is authorized.

When the doctor passes, tell the user they can run `/ingest <instagram-url>`.
