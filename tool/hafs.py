"""Build practice targets with quran-transcript 0.11.0 for Hafs murattal."""
import gzip,json,re,sqlite3
from pathlib import Path
from functools import lru_cache
from collections import Counter
from rapidfuzz.distance import Levenshtein
import quran_transcript as qt

db=sqlite3.connect(':memory:')
db.deserialize(gzip.decompress(Path('assets/study.gz').read_bytes()))
aya=qt.Aya()
vocab=json.loads(Path('.runtime/mua/vocab.json').read_text())['phonemes']
stats=Counter()
@lru_cache(None)
def isolated(word):
    try:
        return qt.quran_phonetizer(word,qt.default_moshaf,True).phonemes
    except Exception:
        return ''

def section(words,sura):
    text=' '.join(words)
    out=qt.quran_phonetizer(text,qt.default_moshaf,sura_idx=sura)
    ph=out.phonemes
    phones=ph.replace(' ','')
    assert all(p in vocab for p in phones),set(phones)-vocab.keys()
    # Connected words can lose their space. Split at the rule pivot that
    # connects them, using isolated phones to resolve ambiguous joins.
    bounds={len(ph[:m.start()].replace(' ','')) for m in re.finditer(' ',ph)}
    bounds.discard(0); bounds.discard(len(phones))
    rules=[]
    for group in out.mappings.ph_to_taj_rule_metas:
        for x in group:
            tag=x.rule_type.name
            a,b=x.pivot
            if a>=b:continue
            start=len(ph[:a].replace(' ',''))
            end=len(ph[:b].replace(' ',''))
            if start<end:rules.append([start,end,tag])
    if len(bounds)!=len(words)-1:
        states={0:(0,[])}
        pivots={z for a,b,k in rules for z in (a,b)}
        for i,w in enumerate(words):
            target=isolated(w)
            nxt={}
            for a,(cost,path) in states.items():
                limit=len(phones) if len(bounds)>len(words)-1 else min([e for e in bounds if e>a]+[len(phones)])
                for b in range(a+1,min(limit,len(phones)-len(words)+i+1)+1):
                    if i==len(words)-1 and b!=len(phones):continue
                    loss=cost+Levenshtein.distance(target,phones[a:b])+(0 if b in bounds else 2 if b in pivots else 3)
                    if b not in nxt or loss<nxt[b][0]:nxt[b]=(loss,path+[b])
            states=nxt
        bounds=states[len(phones)][1][:-1]
    ends=sorted(bounds)+[len(phones)]
    assert len(ends)==len(words)
    stats.update(r[2] for r in rules)
    return [phones,ends,rules]

# An isolated word can have different opening and stopping sounds.
# Keep standalone targets separate from connected recitation targets.
singles={}
word_ids=[]
result=[]
connected=[]
for idx,s,j,ar in db.execute('select id,s,a,ar from docs where s>0 order by id'):
    aya.set(s,j)
    words=aya.get().uthmani.split()
    if j==1 and s not in [1,9]:
        words=qt.Aya(1,1).get().uthmani.split()+words
    assert len(words)==len([x for x in ar.split() if re.search('[ء-يٱ]',x)])
    ids=[]
    for w in words:
        if w not in singles:
            singles[w]=len(singles)
        ids.append(singles[w])
    word_ids.append(ids)
    parts=[]
    for off in range(0,len(words),8):
        try:parts.append(section(words[off:off+8],s))
        except Exception as e:
            print(idx,s,j,off,repr(e))
            parts.append(None)
    result.append(parts)
    # Project word ends onto the uninterrupted ayah. At artificial breaks
    # the final vowel and the next hamzat al-wasl can change.
    ref=''.join(part[0] for part in parts)
    full=qt.quran_phonetizer(' '.join(words),qt.default_moshaf,sura_idx=s).phonemes.replace(' ','')
    ends=[]
    base=0
    for part in parts:
        ends.extend(base+i for i in part[1])
        base+=len(part[0])
    edits=Levenshtein.editops(ref,full)
    joined=[]
    for i,end in enumerate(ends):
        shift=sum((op.tag=='insert')-(op.tag=='delete') for op in edits if op.src_pos<end)
        joined.append(min(len(full)-len(ends)+i+1,max((joined[-1] if joined else 0)+1,end+shift)))
    joined[-1]=len(full)
    assert len(full)>=len(words) and all(c in vocab for c in full)
    connected.append([full,joined])
assert len(result)==6236
print(stats)
Path('assets/hafs_flow.gz').write_bytes(gzip.compress(json.dumps(connected,ensure_ascii=False,separators=(',',':')).encode(),mtime=0))
data=[['']+sorted((c for c in vocab if vocab[c]),key=vocab.get),result]
Path('assets/hafs.gz').write_bytes(gzip.compress(json.dumps(data,ensure_ascii=False,separators=(',',':')).encode(),mtime=0))

solo=[section([w],0) for w in singles]
assert all(t[0] and len(t[1])==1 for t in solo)
Path('assets/hafs_words.gz').write_bytes(gzip.compress(json.dumps([word_ids,solo],ensure_ascii=False,separators=(',',':')).encode(),mtime=0))
