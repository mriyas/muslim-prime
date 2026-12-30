"""Generate a compact per-surah index for the native launcher player."""
import gzip
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
raw = root / 'android/app/src/main/res/raw'
chapters = json.loads((raw / 'widget_surahs.json').read_text())
times = {}
for voice in ('alafasy', 'husary'):
    with gzip.open(root / f'assets/{voice}_clips.gz') as stream:
        clips = json.load(stream)
    assert sum(s['count'] for s in chapters) == len(clips)
    # Fill sparse alignment gaps using average time per word for this voice.
    per_word = sum(row[-1][1] for row in clips if row[-1]) / sum(
        len(row) for row in clips if row[-1])
    durations = []
    for row in clips:
        end = max((i + 1 for i, word in enumerate(row) if word), default=0)
        aligned = row[end - 1][1] if end else 0
        durations.append(round(aligned + (len(row) - end) * per_word))
    assert min(durations) > 0
    times[voice] = []
    start = 0
    for chapter in chapters:
        stop = start + chapter['count']
        times[voice].append(durations[start:stop])
        start = stop
(raw / 'widget_times.json').write_text(json.dumps(times, separators=(',', ':')))
