"""Build the topic browser from HadeethEnc SQLite exports, independently of study.gz.

Inputs in .runtime/hadith: topics.html (www.assabile.com/hadith/topics) and
{language}.zip from https://hadeethenc.com/en/browse/download/{language}/sqlite.
The Assabile index supplies search aliases and popular topic order. Review changes to publisher
snapshots and translations before updating these checksums.
"""
import datetime
import gzip
import hashlib
import html
import json
import re
import sqlite3
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / '.runtime/hadith'
OUT = ROOT / 'assets/hadith'
HASHES = {
    'ar': 'd0a6710c40518ecb33318217683c381e752e6a99fcfcdd9f0528a8fe49c624f8',
    'en': '20e794ba8a0549dee3e08f3ab96dcd80b467e681ab165839faee3b30dfd9cabb',
    'hi': '3b74b6c4da6dc8838741fae5d7f2281cdb3ae896f9614c987e78baf8cccfd45d',
    'id': '6f616e20663aefefdd2bc1a0ab3ad1c23547e2d802fdf107d79abce2546fe8aa',
    'ml': '95b30210b9c30d52e25ab14d6897fcd3e6bc2c6050d4d1b363ce4f4dc8246574',
    'ta': 'b064d9b373331aa4bc3493fc22db8ea59689b5ccc74c93c04cf57da9d071321e',
    'te': 'a721516a7f0c24b0b3f23c70b87e939232f67cccc2a2c436878cbe63062cbf2b',
    'ur': 'c579031e467f499a23cda3b337ca4950235b625132efe55348dbe333c23969d3',
}


def encode(data):
    return json.dumps(data, ensure_ascii=False, separators=(',', ':')).encode()


def read_source(code):
    with zipfile.ZipFile(SOURCE / f'{code}.zip') as archive:
        info = archive.getinfo(f'{code}.sqlite')
        version = datetime.date(*info.date_time[:3]).isoformat()
        data = archive.read(info)
    assert hashlib.sha256(data).hexdigest() == HASHES[code], code
    db = sqlite3.connect(':memory:')
    db.deserialize(data)
    db.row_factory = sqlite3.Row
    return db, version


def add_labels(topics):
    for line in (ROOT / 'tool/hadith_labels.txt').read_text('utf8').splitlines():
        if not line or line.startswith('#'):
            continue
        if line.startswith('['):
            codes = line.strip('[]').split()
            continue
        topic, *names = line.split('|')
        titles = topics[int(topic)]['titles']
        for code, title in zip(codes, names, strict=True):
            assert code not in titles and title
            titles[code] = title
    assert all(t['titles'].keys() == HASHES.keys() for t in topics.values())


def add_search_aliases(topics):
    page = (SOURCE / 'topics.html').read_text('utf8')
    names = {t['titles']['en']: i for i, t in topics.items()}
    names['Belief in the Companions'] = 102
    # These popular topics are nested deeper than the index tree.
    links = {'voluntary-prayer': 473, 'method-of-prayer': 464, 'moral-attributes': 646}
    for slug, label in re.findall(r'href="/hadith/topics/([\w-]+)">([^<]+)</a>', page):
        links[slug] = names[html.unescape(label).removeprefix('All hadith: ')]
    slugs = re.findall(r'href="/hadith/topics/([\w-]+)"', page)
    assert set(slugs) == links.keys() and len(set(links.values())) == len(links) == 280
    for slug, i in links.items():
        topics[i]['slug'] = slug
    return [links[slug] for slug in slugs[:16]]


def make_edition(code, db, date, topics, originals):
    for row in db.execute('SELECT * FROM categories ORDER BY id'):
        parent = row['parent_id']
        topic = topics.setdefault(row['id'], dict(parent=parent, titles={}, ids=set()))
        assert topic['parent'] == parent
        topic['titles'][code] = row['title']
    reports = {}
    for row in db.execute('SELECT * FROM hadeeths ORDER BY id'):
        i = row['id']
        report = {k: row[k] for k in ('title', 'hadeeth', 'explanation', 'grade', 'attribution')}
        assert all(report[k] for k in ('title', 'hadeeth', 'grade', 'attribution'))
        if row['hints']:
            report['hints'] = json.loads(row['hints'])
        if code == 'ar':
            assert row['current'] and report['explanation'] and i not in originals
            originals[i] = report
            report.update(version=row['version'], reference=row['reference'])
            if row['words_meanings']:
                report['words'] = json.loads(row['words_meanings'])
        else:
            report['version'] = row['ar_version']
            # Some translations were made against an earlier Arabic revision.
            if row['hadeeth_ar'] != originals[i]['hadeeth']:
                report['arabic'] = row['hadeeth_ar']
        reports[i] = report
    raw = encode(dict(date=date, reports=reports))
    (OUT / f'{code}.gz').write_bytes(gzip.compress(raw, compresslevel=9, mtime=0))
    print(code, date, len(reports), 'reports')


def main():
    OUT.mkdir(exist_ok=True)
    topics, originals = {}, {}
    for code in HASHES:
        db, version = read_source(code)
        make_edition(code, db, version, topics, originals)
        if code == 'ar':
            # Count a report only once per ancestor, even across multiple branches.
            for topic, report in db.execute('SELECT category_id, hadeeth_id FROM category_hadeeth'):
                assert report in originals
                while topic:
                    topics[topic]['ids'].add(report)
                    topic = topics[topic]['parent']
        db.close()
    add_labels(topics)
    popular = add_search_aliases(topics)
    for topic in topics.values():
        assert topic['ids']
        topic['ids'] = sorted(topic['ids'])
    assert len(topics) == 493 and len(originals) == 3582
    (OUT / 'catalog.json').write_bytes(encode(dict(popular=popular, topics=topics)))


if __name__ == '__main__':
    main()
