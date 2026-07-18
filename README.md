# 📥 instagram-ingest

A **Claude Code plugin** that turns any Instagram **reel, post, or carousel** into a clean,
formatted row in your **Notion** database.

Give it a URL → it downloads the media locally, extracts the **actual text** (verbatim
carousel slide copy, or a Whisper transcript for reels), and saves the post link + extracted
content to Notion via [Composio](https://composio.dev). **Your media never leaves your
machine** — only the link and the text go to Notion.

```
/ingest https://www.instagram.com/reel/XXXXXXXXX/
```

---

## ✨ What it captures

- **Carousels / posts** → the verbatim text of every slide, in order, with the marketing
  chrome (watermarks, page numbers, handles) stripped out.
- **Reels** → a clean, paragraph-formatted transcript (local Whisper). Falls back to reading
  video frames only when a reel has no usable audio.
- **Every row** → title, post link, type, author, auto-tagged topics, and timestamp.

---

## 🚀 Install

You need [Claude Code](https://claude.com/claude-code) with the **Composio MCP server**
enabled (that's how it writes to Notion).

### Option A — Do it yourself (5 minutes)

**1. Add the plugin** (in Claude Code):
```
/plugin marketplace add riddhimanbania/instagram-ingest
/plugin install instagram-ingest@instagram-ingest
```

**2. Install dependencies** — in Claude Code just run:
```
/ig-setup
```
…or from a terminal:
```bash
bash ~/.claude/plugins/*/instagram-ingest/scripts/setup.sh
```
This installs `ffmpeg` and a private Python environment with `gallery-dl`, `yt-dlp`, and
`faster-whisper`. Nothing pollutes your system Python.

**3. Add your Instagram cookies** → [`docs/COOKIES.md`](docs/COOKIES.md)
(export from a burner account, save to `~/.config/ig-ingest/cookies.txt`).

**4. Point it at your Notion** → [`docs/NOTION.md`](docs/NOTION.md)
(create the database, connect Notion in Composio, fill `config/notion.json`).

**5. Check everything:**
```bash
bash ~/.claude/plugins/*/instagram-ingest/scripts/doctor.sh
```
All green? Run `/ingest <url>`. 🎉

### Option B — Let your AI install it for you

Don't want to read docs? Paste this to your AI assistant (Claude Code, Cursor, Codex, …):

> Install the Claude Code plugin at **https://github.com/riddhimanbania/instagram-ingest**
> for me. Follow its `docs/AI-INSTALL.md` runbook step by step.

The [`docs/AI-INSTALL.md`](docs/AI-INSTALL.md) runbook is written for an AI agent to execute:
it installs dependencies, verifies them, and walks you through the two things only you can do
(cookies + Notion auth).

---

## 🧩 How it works

| Step | Script | What happens |
|---|---|---|
| Download | `scripts/download.sh` | gallery-dl (yt-dlp fallback) → `~/ig_ingest/<shortcode>/` with pages `01`, `02`, … in order + `meta.json` |
| Transcribe | `scripts/transcribe.sh` | faster-whisper → `transcript.txt` (reels only) |
| Frames *(fallback)* | `scripts/frames.sh` | ffmpeg → sample frames, only when a reel has no transcript |
| Extract | *(the `ig-ingest` skill)* | Claude reads the media/transcript and pulls the verbatim text |
| Save | Composio `NOTION_INSERT_ROW_DATABASE` | one formatted row: link in properties, content in the page body |

## ⚙️ Configuration

- `config/gallery-dl.conf` — cookie path, output dir, ordering, request throttling.
- `config/notion.json` — **your** Composio `account` + Notion `database_id` (you create this;
  it's git-ignored). Template: `config/notion.example.json`.
- `IG_WHISPER_MODEL` env var — Whisper model (default `base`; try `small` for accuracy).

## ✅ Requirements

- Claude Code + Composio MCP (with Notion connected)
- macOS or Linux (Windows via **WSL**)
- Installed automatically by `scripts/setup.sh`: `ffmpeg`, `gallery-dl`, `yt-dlp`,
  `faster-whisper` (in an isolated venv)
- Instagram cookies (`~/.config/ig-ingest/cookies.txt`)

## 🔐 Privacy

Media is downloaded and stays **local** (`~/ig_ingest/`). Only the post link + extracted text
are written to Notion. Cookies and `config/notion.json` are git-ignored and never leave your
machine.

## 📝 License

MIT — see [`LICENSE`](LICENSE).
