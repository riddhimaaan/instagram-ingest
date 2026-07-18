---
name: ig-ingest
description: Download an Instagram reel, post, or carousel, analyze its full content, and store the extracted content in the user's Notion "Social Media Posts Link" database via Composio. Use whenever the user runs /ingest or pastes an instagram.com URL asking to save/ingest/analyze it.
---

# Instagram → Notion ingest

Given one Instagram URL, download the media locally, analyze it, and write a single formatted row to Notion. **Media is never uploaded to Notion** — only the post link + extracted content.

Plugin scripts live in `${CLAUDE_PLUGIN_ROOT}/scripts/`. Run them with Bash.

## Step 1 — Get the URL
From the `/ingest` argument or the instagram.com URL in the user's message. If none, ask for one. Accept `/reel/`, `/reels/`, `/p/`, `/tv/` links.

## Step 2 — Download
```
bash "${CLAUDE_PLUGIN_ROOT}/scripts/download.sh" "<URL>"
```
- The script downloads into `~/ig_ingest/<shortcode>/` (media named `01`, `02`, … in carousel order) and writes `meta.json`.
- Its **last stdout line is the destination folder path**; read `<dest>/meta.json` for `type`, `author`, `caption`, `pages`, `has_video`, `page_count`.
- **On exit code 2** (no media): tell the user the download failed. If the message mentions expired/blocked cookies, tell them to re-export `~/.config/ig-ingest/cookies.txt` (Cookie-Editor → Netscape). Stop.

## Step 3 — Transcribe (only if `has_video` is true)
```
bash "${CLAUDE_PLUGIN_ROOT}/scripts/transcribe.sh" "<dest>"   # writes <dest>/transcript.txt
```
First `transcribe` run downloads the Whisper model (one-time, ~1 min). Whisper almost always produces a usable transcript, so this is the normal path for reels.

**Frames are a fallback, not a default.** Only if `transcript.txt` is missing or empty (no spoken audio / silent reel) run:
```
bash "${CLAUDE_PLUGIN_ROOT}/scripts/frames.sh" "<dest>"       # writes <dest>/frames/*.jpg
```
When a transcript exists, **skip frames entirely** — do not extract them and do not read them.

## Step 4 — Analyze (your own vision)
- **Carousel/post:** `Read` each media image (`01.jpg`, `02.jpg`, …) in order.
- **Reel:** Read `transcript.txt` — that's the content. Only if there is no usable transcript (the fallback case above), `Read` the extracted `frames/*.jpg` in order to recover text off the video.
**Goal: extract the VERBATIM text, not descriptions of the imagery.** Do NOT describe what a slide *looks like* (no "a person on a couch", no "a16z mockup"). Only capture the actual words that appear.

Produce:
- `page_text` — **carousels/posts only.** For each page in order, the **main textual content** of that slide — the headline/hook, the body copy, and any substantive lines, examples, or code that carry the message. Use the slide's own words (don't paraphrase into a description), but keep only what matters.
  **Omit accessory / chrome text**, e.g.:
  - copyright & watermark lines like `© 2026 · BRODY AUTOMATES · INTRO`
  - the repeated author handle / brand name / logo text that appears on every slide
  - section/label tags (`INTRO`, `THE TOOL`), page numbers, swipe hints, UI furniture
  Do **not** add your own annotations or brackets (never write things like `[on-screen in mockup]`). If a slide has no meaningful content, write `(no text)`. Label page 1 as the cover.
- `transcript` — **reels only.** The verbatim spoken words (from `transcript.txt`). `transcript.txt` comes back as one run-on block — **break it into readable paragraphs** grouped by natural pauses / topic shifts (a few sentences each), the way the speaker would if writing it out. Keep the words verbatim (don't paraphrase or trim); only add the paragraph breaks. Never store it as a single wall of text.
- `onscreen_text` — **reels only, and only in the frames-fallback case.** When you read frames because no transcript was available, capture the verbatim text overlaid on them. When a transcript exists you skip frames, so there is no `onscreen_text` — omit it.
- `topics` — 3–6 short tags for the Topics property (e.g. "design", "AI tools", "claude"). This is the only interpretive field.

Do not produce a visual summary or scene description — those are intentionally dropped.

## Step 5 — Write to Notion (single Composio call)
First read the user's Notion target from `${CLAUDE_PLUGIN_ROOT}/config/notion.json` (a JSON file with `account` and `database_id`). Use those two values for the call below.
- If `config/notion.json` does not exist, tell the user to run `/ig-setup` (or copy `config/notion.example.json` → `config/notion.json` and fill it in per `docs/NOTION.md`), then stop — do not guess a database.

Use `COMPOSIO_MULTI_EXECUTE_TOOL` → tool_slug `NOTION_INSERT_ROW_DATABASE` with:
- `account`: the `account` value from `config/notion.json` (your Composio Notion connection alias)
- `database_id`: the `database_id` value from `config/notion.json`

### properties (array of {name, type, value} — names/types are exact & case-sensitive)
| name | type | value |
|---|---|---|
| `Name` | `title` | concise title: `@<author> — <topic>` |
| `Post Link` | `url` | the original URL |
| `Type` | `select` | `reel`, `post`, or `carousel` (from meta) |
| `Author` | `rich_text` | `@<author>` |
| `Topics` | `multi_select` | comma-separated tags, no commas inside a tag |
| `Ingested At` | `date` | current time, ISO 8601 |

### child_blocks (the formatted body — array of {block_property, content})
Build in this order, omitting any section with no data. Each `content` ≤ 2000 chars — **split longer text across multiple `paragraph` blocks**. Keep it faithful to the source text; no image descriptions or summaries.

**For a carousel / post:**
1. `heading_2` "Caption" → `paragraph` with the original caption (verbatim)
2. `heading_2` "Content by Page" → for each page in order:
   - `heading_3` `Page N — Cover` (page 1) or `Page N` (rest)
   - `paragraph`(s) with that slide's **verbatim** text (split if >2000 chars)

**For a reel:**
1. `heading_2` "Caption" → `paragraph` (verbatim)
2. `heading_2` "Transcript" → **multiple** `paragraph` blocks — one per paragraph you grouped above, so the transcript reads cleanly. Do not dump the whole transcript into a single `paragraph`.
3. `heading_2` "On-screen Text" → `paragraph`(s) (verbatim overlays) — **only in the frames-fallback case**; omit this section entirely when a transcript was used.

`child_blocks` items use the simplified shape, e.g.:
`{"block_property": "heading_2", "content": "Transcript"}`,
`{"block_property": "paragraph", "content": "..."}`,
`{"block_property": "bulleted_list_item", "content": "..."}`.
(>100 blocks is fine — the tool appends the overflow automatically.)

## Step 6 — Report
Tell the user: the created **Notion page URL** (from the tool response), the post `type`, page count, and the local folder `~/ig_ingest/<shortcode>/`. Keep it to a few lines.

## Notes
- Never upload media to Notion. Never store the local path in Notion.
- If the Composio call errors on a property, re-check name/type against the table above (do not invent properties). `Type` is a `select`, not a `status`.
- Topics/Type options auto-create in Notion on first use.
