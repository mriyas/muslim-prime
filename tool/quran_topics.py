"""Build the offline topic references and QuranEnc editions from cached exports.

See README.md for the expected .runtime files. No verse text is scraped into
the index. All references and highlights use the IDs and words in study.gz.
"""
import gzip
import html
import json
from pathlib import Path
import re
import sqlite3
import zipfile


CACHE = Path('.runtime')
OUT = Path('assets/topics')
EDITIONS = {
    'ur': 'urdu_junagarhi',
    'hi': 'hindi_omari',
    'id': 'indonesian_affairs',
    'ta': 'tamil_omar',
    'te': 'telugu_muhammad',
}


def encode(value):
    return json.dumps(value, ensure_ascii=False, separators=(',', ':'))


def editions(verses):
    data = json.loads((CACHE / 'topics-editions.json').read_text('utf8'))
    for code, key in EDITIONS.items():
        info = next(t for t in data['translations'] if t['key'] == key)
        assert info['language_iso_code'] == code
        db = sqlite3.connect(':memory:')
        with zipfile.ZipFile(CACHE / f'{key}.zip') as archive:
            db.deserialize(archive.read(f'{key}.sqlite'))
        rows = []
        for i, s, a, text, note in db.execute('SELECT id, sura, aya, translation, '
                                             'footnotes FROM translations ORDER BY id'):
            assert i == len(rows) + 1 == verses[s, a][0] and text.strip()
            rows.append([text, note])
        db.close()
        assert len(rows) == 6236
        content = encode(dict(key=key, version=info['version'], rows=rows))
        (OUT / f'{code}.gz').write_bytes(gzip.compress(content.encode(), mtime=0))


def letters(word):
    return re.sub('[^ء-يٱ]', '', word).translate(str.maketrans('ٱىأإ', 'اياا'))


def references(page, verses):
    for section in page.split('<article class="rc-v" id="v')[1:]:
        ref = tuple(map(int, section.split('"')[0].split('-')))
        i, words = verses[ref]
        raw = section.split('class="rc-v-ar"', 1)[1].split('>', 1)[1].split('&nbsp;')[0]
        marks = []
        if '<mark>' in raw:
            # Match from the end because study.gz includes opening basmalahs.
            # Keep original positions even when a pause symbol is a separate word.
            source = [(letters(w), '<mark>' in w) for w in html.unescape(raw).split()
                      if letters(w)]
            target = [(letters(w), pos) for pos, w in enumerate(words) if letters(w)]
            aligned = target[-len(source):]
            assert len(aligned) == len(source)
            for (word, marked), (local, pos) in zip(source, aligned):
                assert word == local, (ref, word, local)
                if marked:
                    marks.append(pos)
            assert len(marks) == raw.count('<mark>')
        yield [i, *marks]


def occasion(page, verses):
    for item in page.split('<li class="rc-oc">')[1:]:
        if '<article class="rc-v"' in item:
            yield from references(item, verses)
        else:
            # Longer recitations link to whole chapters instead of listing ayahs.
            heading = item.split('rc-oc-titre">')[1].split('</h2>')[0]
            chapters = re.findall(r'\((\d+)\)</a>', heading)
            assert chapters
            for chapter in chapters:
                for (s, _), (i, _) in verses.items():
                    if s == int(chapter):
                        yield [i]


def topics(verses):
    index = (CACHE / 'topics.html').read_text('utf8')
    rows = re.findall(r'href="/quran/topics/([a-z0-9-]+)"><b>.*?</b>.*?'
                      r'<small>(\d+) (verse|recitation)', index)
    result = {}
    for slug, count, kind in rows:
        folder = CACHE / 'topic-pages'
        page = (folder / f'{slug}.html').read_text('utf8')
        if kind == 'recitation':
            assert page.count('<li class="rc-oc">') == int(count)
            items = list(occasion(page, verses))
        else:
            items = list(references(page, verses))
            for n in range(2, (int(count) + 49) // 50 + 1):
                page = (folder / f'{slug}-{n}.html').read_text('utf8')
                items.extend(references(page, verses))
            assert len(items) == int(count) and items == sorted(items), slug
        assert items and len({item[0] for item in items}) == len(items), slug
        result[slug] = items
    assert len(result) == 238
    # Only search keys are normalized. Include both common spellings of the
    # superscript alif, so الصَّٰبِرِينَ can be found with الصابرين as well.
    words = {i: text for i, text in verses.values()}
    lines = []
    for slug, links in result.items():
        forms = set()
        for i, *positions in links:
            for pos in positions:
                word = words[i][pos]
                forms.add(letters(word))
                forms.add(letters(word.replace('ٰ', 'ا')))
        row = dict(forms=' '.join(sorted(forms)), links=links)
        lines.append(f'  "{slug}": {encode(row)}')
    (OUT / 'verses.json').write_text('{\n' + ',\n'.join(lines) + '\n}\n', 'utf8')
    print(len(result), 'topics,', sum(map(len, result.values())), 'links')


if __name__ == '__main__':
    study = sqlite3.connect(':memory:')
    study.deserialize(gzip.decompress(Path('assets/study.gz').read_bytes()))
    verses = {(s, a): (i, ar.split()) for i, s, a, ar in study.execute(
        'SELECT id, s, a, ar FROM docs WHERE s>0 ORDER BY id')}
    study.close()
    OUT.mkdir(exist_ok=True)
    topics(verses)
    editions(verses)
