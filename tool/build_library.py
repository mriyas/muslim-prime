"""Build the offline pack from unmodified publisher SQLite exports."""
from pathlib import Path
import sqlite3, re, gzip, json, shutil, os
from collections import defaultdict
import numpy as np
import onnxruntime as ort
from functools import lru_cache

root=Path(__file__).resolve().parents[1]
os.chdir(root/'.runtime')
def source(name):
    db=sqlite3.connect(f'file:{name}.sqlite?mode=ro',uri=True)
    db.row_factory=sqlite3.Row
    return db
def verses(name):
    return {(r['sura'],r['aya']):r for r in source(name).execute('select * from translations')}
arabic=Path('tanzil.txt').read_text()
q={(int(s),int(a)):v for s,a,v in re.findall(r'^(\d+)\|(\d+)\|(.+)$',arabic,re.M)}
assert len(q)==6236 and len(set(i[0] for i in q))==114
editions=[verses(n) for n in ['english_rwwad','malayalam_kunhi','arabic_moyassar','malayalam_mokhtasar','english_hilali_khan']]
for ed in editions:
    assert ed.keys()==q.keys() and all(r['translation'].strip() for r in ed.values())
def body(row):
    return row['translation']+ ('\n\n'+row['footnotes'] if row['footnotes'] else '')
records=[]
for (s,a),v in q.items():
    e,m,t,mt,h=[ed[s,a] for ed in editions]
    records.append((len(records)+1,s,a,v,body(e),body(m),body(t),body(h),body(mt),'','',''))
def hadiths(name):
    return {r['id']:r for r in source(name).execute('select * from hadeeths')}
en,ml=hadiths('en'),hadiths('ml')
for k,r in sorted(hadiths('ar').items()):
    if r['grade']!='صحيح' or not r['current']: continue
    b,c=en.get(k),ml.get(k)
    records.append((len(records)+1,0,k,r['hadeeth'],b['hadeeth'] if b else '',c['hadeeth'] if c else '',r['explanation'],b['explanation'] if b else '',c['explanation'] if c else '',r['attribution'],b['attribution'] if b else '',c['attribution'] if c else ''))
assert len(records)==9449
db=sqlite3.connect('study.db')
db.executescript('''
drop table if exists docs;drop table if exists terms; drop table if exists notices;
create table docs(id integer primary key,s int,a int,ar text,en text,ml text,tar text,ten text,tml text,srcar text,srcen text,srcml text,unique(s,a));
create table terms(word text primary key,ids blob) without rowid;
create table notices(text text);
''')
db.executemany('insert into docs values(?,?,?,?,?,?,?,?,?,?,?,?)',records)
db.execute('insert into notices values(?)',(arabic[arabic.index('# PLEASE'):],))
index=defaultdict(list)
def words(txt):
    txt=re.sub('[\u064b-\u065f\u0670\u06d6-\u06edـ]','',txt.lower()).translate(str.maketrans('آأإٱى','ااااي'))
    return re.findall('[a-z]+|[ء-ي]+|[\u0d00-\u0d7f]+',txt)
for row in records:
    for w in set(words(' '.join(x or '' for x in row[3:9]))):
        if len(w)>1:index[w].append(row[0])
db.executemany('insert into terms values(?,?)',((w,np.asarray(ids,dtype='<u2').tobytes()) for w,ids in index.items()))
db.commit()
db.close()
with open('study.db','rb') as src,gzip.open(root/'assets/study.gz','wb',compresslevel=6) as out:shutil.copyfileobj(src,out)
print('Complete',len(records),len(index),flush=True)
vocab={t:i for i,t in enumerate(Path('mini/vocab.txt').read_text().splitlines())}
@lru_cache(None)
def pieces(word):
    tokens=[]
    while word:
        for end in range(len(word),0,-1):
            piece=('##' if tokens else '')+word[:end]
            if piece in vocab:
                tokens.append(vocab[piece])
                word=word[end:]
                break
        else:return [100]
    return tokens
def encode(sentence):
    return [101]+[i for w in re.findall('[a-z0-9]+',sentence.lower()) for i in pieces(w)][:94]+[102]
opts=ort.SessionOptions()
opts.intra_op_num_threads=4
session=ort.InferenceSession('mini/model.onnx',opts,providers=['CPUExecutionProvider'])
vectors=np.zeros((len(records),384),dtype='int8')
texts=[(i,r[4].split('\n')[0]) for i,r in enumerate(records) if r[4]]
texts.sort(key=lambda x:len(x[1]))
for pos in range(0,len(texts),32):
    chunk=texts[pos:pos+32]
    ids,strings=zip(*chunk)
    batch=[encode(s) for s in strings]
    x=np.zeros((len(batch),max(map(len,batch))),dtype=np.int64)
    for j,b in enumerate(batch):x[j,:len(b)]=b
    mask=(x!=0).astype(np.int64)
    hidden=session.run(None,dict(input_ids=x,attention_mask=mask,token_type_ids=np.zeros_like(x)))[0]
    v=(hidden*mask[:,:,None]).sum(axis=1)
    v/=np.linalg.norm(v,axis=1)[:,None]
    vectors[list(ids)]=np.clip(np.rint(v*320),-127,127).astype('int8')
    if pos%1024==0:print(pos,flush=True)
vectors.tofile(root/'assets/vectors.bin')
