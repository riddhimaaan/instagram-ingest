#!/usr/bin/env python3
"""Aggregate gallery-dl per-file metadata into a single ordered meta.json."""
import sys, os, json, glob, datetime

dest, url, shortcode = sys.argv[1], sys.argv[2], sys.argv[3]
EXTS = ('.jpg', '.jpeg', '.png', '.webp', '.mp4')

media = sorted(f for f in os.listdir(dest) if f.lower().endswith(EXTS))

# gallery-dl --write-metadata drops a <file>.json next to each media file
post = {}
raw_jsons = sorted(glob.glob(os.path.join(dest, '*.json')))
for mf in raw_jsons:
    if os.path.basename(mf) == 'meta.json':
        continue
    try:
        with open(mf, encoding='utf-8') as fh:
            d = json.load(fh)
    except Exception:
        continue
    if not post:
        post = d  # first item carries post-level fields

def g(d, *keys, default=None):
    for k in keys:
        v = d.get(k)
        if v not in (None, ""):
            return v
    return default

if sum(1 for f in media if f.lower().endswith('.mp4')) and len(media) == 1:
    ptype = 'reel'
elif len(media) > 1:
    ptype = 'carousel'
else:
    ptype = 'post'

pages = [{'index': i, 'file': f,
          'kind': 'video' if f.lower().endswith('.mp4') else 'image'}
         for i, f in enumerate(media, 1)]

meta = {
    'shortcode': shortcode,
    'url': url,
    'type': ptype,
    'author': g(post, 'username', 'owner_username', 'fullname', default=''),
    'caption': g(post, 'description', 'caption', 'title', default=''),
    'posted_at': str(g(post, 'date', 'post_date', default='')),
    'likes': g(post, 'likes', 'like_count', default=None),
    'pages': pages,
    'page_count': len(pages),
    'has_video': any(p['kind'] == 'video' for p in pages),
    'ingested_at': datetime.datetime.now().astimezone().isoformat(),
}

with open(os.path.join(dest, 'meta.json'), 'w', encoding='utf-8') as fh:
    json.dump(meta, fh, indent=2, ensure_ascii=False)

# tidy: drop the per-file gallery-dl json, keep meta.json
for mf in raw_jsons:
    if os.path.basename(mf) != 'meta.json':
        try:
            os.remove(mf)
        except OSError:
            pass

print(json.dumps(meta, ensure_ascii=False))
