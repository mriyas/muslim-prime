"""Check shipped files against the original downloads without network access."""
import gzip
import hashlib
import pathlib
import sqlite3

root = pathlib.Path(__file__).resolve().parents[1]
sources = root / '.runtime'
for item in (root/'tool/sources.sha256').read_text().splitlines():
    digest, name = item.split()
    assert hashlib.sha256((sources / name).read_bytes()).hexdigest() == digest, name
with gzip.open(root/'assets/study.gz') as pack:
    contents = pack.read()
db = sqlite3.connect(':memory:')
db.deserialize(contents)
assert db.execute('pragma integrity_check').fetchone() == ('ok',)
assert db.execute('select count(*) from docs').fetchone() == (9449,)
verses = {(s, a): text for s, a, text in db.execute('select s,a,ar from docs where s>0')}
original = (sources/'tanzil.txt').read_text()
assert db.execute('select text from notices').fetchone()[0] in original
for line in original.splitlines():
    if not line or not line[0].isdigit():
        continue
    s, a, text = line.split('|', 2)
    assert verses.pop((int(s),int(a))) == text
assert not verses
for edition, key in [('english_rwwad','en'),('malayalam_kunhi','ml'),('arabic_moyassar','tar'),
                     ('malayalam_mokhtasar','tml'),('english_hilali_khan','ten')]:
    with sqlite3.connect(sources/(edition+'.sqlite')) as source:
        lookup = {(s,a): v+ ('\n\n'+n if n else '') for s,a,v,n in source.execute('select sura,aya,translation,footnotes from translations')}
    assert len(lookup)==6236
    for s,a,text in db.execute(f'select s,a,{key} from docs where s>0'):
        assert lookup.pop((s,a))==text
    assert not lookup
for lang,count in [('ar',3213),('en',2098),('ml',840)]:
    with sqlite3.connect(sources/(lang+'.sqlite')) as source:
        grade=" where grade='صحيح' and current=1" if lang=='ar' else ''
        reports={i:(text,note,ref) for i,text,note,ref in source.execute('select id,hadeeth,explanation,attribution from hadeeths'+grade)}
    matched=0
    for i,text,note,ref in db.execute(f'select a,{lang},t{lang},src{lang} from docs where s=0'):
        if i in reports:
            assert (text,note,ref)==reports[i]
            matched+=1
        else:
            assert not any((text,note,ref))
    assert matched==count
vectors=(root/'assets/vectors.bin').read_bytes()
assert len(vectors)==9449*384
assert sum(any(vectors[i:i+384]) for i in range(0,len(vectors),384)) == 6236+2098
print('All source comparisons, database integrity and vector coverage passed.')
