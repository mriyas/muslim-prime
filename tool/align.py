"""Learn proper-name aliases by verse alignment. Ship original annotations intact."""
import gzip, sqlite3, collections, re, json, unicodedata
from pathlib import Path
root=Path(__file__).resolve().parents[1]
raw=(root/'.runtime/morphology.txt').read_bytes()
(root/'assets/morphology.gz').write_bytes(gzip.compress(raw,mtime=0))
(root/'assets/morphology-license.txt').write_bytes(raw.split(b'LOCATION')[0])
db=sqlite3.connect(root/'.runtime/study.db')
def index():return collections.defaultdict(set)
lemmas=index()
for line in raw.decode().splitlines():
    if '\tPN\t' not in line or 'LEM:' not in line:continue
    s,a,*_=line[1:].split(')')[0].split(':')
    lemmas[line.split('LEM:')[1].split('|')[0]].add((int(s),int(a)))
aliases={}
for col in ['en','ml','ar']:
    words=index()
    for s,a,text in db.execute(f'select s,a,{col} from docs where s>0'):
        text=text.split('\n')[0].replace('‌','').replace('‍','')
        if col=='en':
            text=''.join(c for c in unicodedata.normalize('NFD',text) if not unicodedata.combining(c))
            candidates=[x.lower() for x in re.findall(r'\b[A-Z][a-zA-Z]+',text)]
        elif col=='ml':
            candidates=[w[:i] for w in re.findall('[ഀ-ൿ]+',text) for i in range(3,len(w)+1)]
        else:
            text=re.sub('[ـً-ٰٟۖ-ۭ]','',text).translate(str.maketrans('آأإٱى','ااااي')).replace('ءا','ا')
            candidates=re.findall('[ء-ي]+',text)
            candidates+= [x[1:] for x in candidates if len(x)>3 and x[0] in 'وفلب']
        for w in candidates:words[w].add((s,a))
    for lemma,refs in lemmas.items():
        if len(refs)<3:continue
        ranked=sorted([(2*len(refs&ids)/(len(refs)+len(ids)),len(w),w) for w,ids in words.items() if len(ids)>=2 and .5*len(refs)<=len(ids)<=2*len(refs)],reverse=True)
        if not ranked or ranked[0][0]<.77:continue
        for score,_,word in ranked:
            if score<ranked[0][0]-.025: break
            if col=='ml' and len(word)<len(ranked[0][2]):continue
            # Reject fragments and ambiguous words found during review.
            if word in {'children','eternity','shu','ad','lot','job','ഇബ്','മദ്യ','സാബ','സബൂ','ഫിര്ഔ','സഖ്ഖൂ','قرون','همن','وهمن'}: continue
            aliases[word]=lemma
print(aliases)
(root/'assets/aliases.json').write_text(json.dumps(aliases,ensure_ascii=False))
