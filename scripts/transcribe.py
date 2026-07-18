#!/usr/bin/env python3
"""Transcribe any video(s) in a post dir with faster-whisper -> transcript.txt (+ JSON to stdout)."""
import sys, os, glob, json

dest = sys.argv[1]
model_name = os.environ.get('IG_WHISPER_MODEL', 'base')

videos = sorted(glob.glob(os.path.join(dest, '*.mp4')))
if not videos:
    print('[]')
    sys.exit(0)

from faster_whisper import WhisperModel
model = WhisperModel(model_name, device='cpu', compute_type='int8')

out = []
for v in videos:
    segments, info = model.transcribe(v, vad_filter=True)
    text = ' '.join(s.text.strip() for s in segments).strip()
    out.append({'file': os.path.basename(v),
                'language': info.language,
                'transcript': text})

with open(os.path.join(dest, 'transcript.txt'), 'w', encoding='utf-8') as fh:
    fh.write('\n\n'.join(f"[{o['file']}]\n{o['transcript']}" for o in out))

print(json.dumps(out, ensure_ascii=False))
