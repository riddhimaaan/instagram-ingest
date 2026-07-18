# Install runbook (for an AI coding agent)

> **You are an AI agent (Claude Code, Cursor, Codex, etc.) installing the `instagram-ingest`
> Claude Code plugin for a user on their machine. Follow these steps in order. Run one
> command at a time, show output, and stop to ask the user only where marked 🧑.**

This plugin turns an Instagram URL into a clean, formatted row in the user's Notion database.
It needs: `ffmpeg`, a Python venv with `gallery-dl` + `yt-dlp` + `faster-whisper`, Instagram
cookies, and a Composio→Notion connection.

---

## Step 0 — Environment check
- Confirm the OS. Supported: macOS, Linux. On **Windows, use WSL** (a real Linux shell); do
  not try to run the bash scripts in PowerShell.
- Confirm the user has Claude Code with the **Composio MCP server** available (needed at run
  time to write to Notion). If not, tell them to enable it — the download/transcribe steps
  still work without it, but the final Notion write will not.

## Step 1 — Install the plugin into Claude Code
Tell the user to run these in Claude Code (these are Claude Code slash commands — the user
runs them, you cannot):
```
/plugin marketplace add riddhimanbania/instagram-ingest
/plugin install instagram-ingest@instagram-ingest
```
The plugin files land under the user's Claude plugins directory. Find that directory — it is
the value of `${CLAUDE_PLUGIN_ROOT}` when the plugin runs, typically
`~/.claude/plugins/marketplaces/instagram-ingest` or similar. Call it `$PLUGIN` below.

> If the user would rather clone the repo directly, `git clone
> https://github.com/riddhimanbania/instagram-ingest` and use the clone as `$PLUGIN`.

## Step 2 — Install system + Python dependencies
Run the installer (idempotent, safe to re-run). It installs ffmpeg via the system package
manager and creates a private venv with the Python tools:
```bash
bash "$PLUGIN/scripts/setup.sh"
```
- It may need `sudo` for ffmpeg. If sudo is unavailable, install ffmpeg yourself with the
  right package manager (`brew|apt-get|dnf|pacman|zypper install ffmpeg`) and re-run.
- 🧑 If you already know the user's Composio Notion account alias and target database_id, you
  can make setup write the config non-interactively:
  ```bash
  IG_NOTION_ACCOUNT="notion_xxx" IG_NOTION_DATABASE_ID="xxxxxxxx" bash "$PLUGIN/scripts/setup.sh"
  ```

## Step 3 — Instagram cookies 🧑
The downloader needs a logged-in session. Follow `docs/COOKIES.md`:
- Ask the user to export cookies from a **burner** Instagram account with the Cookie-Editor
  browser extension, **Export as Netscape**, and save to `~/.config/ig-ingest/cookies.txt`.
- You cannot do this for them (it requires their browser session). Wait for them to confirm
  the file exists, then continue.

## Step 4 — Notion database + Composio 🧑
Follow `docs/NOTION.md`:
1. Ensure a Notion database exists with these exact properties: `Name` (Title), `Post Link`
   (URL), `Type` (Select), `Author` (Text), `Topics` (Multi-select), `Ingested At` (Date).
2. Ensure Notion is connected in Composio and the database is shared with that connection.
3. Write `$PLUGIN/config/notion.json`:
   ```json
   { "account": "<composio-notion-account-alias>", "database_id": "<notion-database-id>" }
   ```
   You can discover the account alias by asking the Composio MCP to list Notion connections,
   and the database_id from the Notion database URL (32-hex chars).

## Step 5 — Verify
```bash
bash "$PLUGIN/scripts/doctor.sh"
```
Every required line should be green (`✓`). Fix anything red before continuing. The Composio
connection itself is verified at run time, not by the doctor.

## Step 6 — First run
Tell the user to run, in Claude Code:
```
/ingest https://www.instagram.com/reel/XXXXXXXXX/
```
Expected result: media downloads to `~/ig_ingest/<shortcode>/`, and one formatted row appears
in their Notion database. Report the Notion page URL back to the user.

---

### Troubleshooting quick table
| Symptom | Fix |
|---|---|
| `no media downloaded` + login/checkpoint hint | Cookies expired → re-export `~/.config/ig-ingest/cookies.txt` (`docs/COOKIES.md`). |
| `faster-whisper not importable` | Re-run `scripts/setup.sh`; ensure the venv at `~/.local/share/ig-ingest/venv` built. |
| `ffmpeg not found` | Install ffmpeg via the system package manager, re-run doctor. |
| Notion write errors on a property | Property names/types must match the table in `docs/NOTION.md` exactly. `Type` is a Select. |
| `config/notion.json missing` | Copy `config/notion.example.json` → `config/notion.json` and fill it in. |
