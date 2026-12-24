"""Verify Quran Fonts glyph selections against the original HarfBuzz ligatures."""
from pathlib import Path
from subprocess import check_output
import re

def shape(font, samples):
    result = check_output(['hb-shape', str(font), '\n'.join(samples)], text=True)
    rows = result.splitlines()
    assert len(rows)==len(samples)
    return [[int(g) for g,w in re.findall(r'gid(\d+)=\d+\+(\d+)', row) if int(w)] for row in rows]

for family in ['SurahNameV1','SurahNameV2','SurahNameV4','JuzName']:
    font = Path('assets') / (family+'.ttf')
    juz = family=='JuzName'
    count=30 if juz else 114
    ids=range(1,count+1)
    labels=[('juz' if juz else 'surah')+f'{n:03}' for n in ids]
    glyphs=shape(font, labels)
    assert all(len(g)==1 and g[0] for g in glyphs),family
    assert len(set(g[0] for g in glyphs))==count
    direct=[chr(0xe102 if family=='SurahNameV2' and n==102 else 0xe000+n) for n in ids]
    assert glyphs==shape(font,direct),family
    print(f'{family}: {count} labels verified')
