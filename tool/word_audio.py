"""Convert cpfair/quran-align release-2016-11-24 (CC BY 4.0) single word spans."""
import gzip, json, sys, zipfile
from pathlib import Path
recording = sys.argv[2] if len(sys.argv)>2 else 'Alafasy_128kbps'
output = {'Alafasy_128kbps':'alafasy_clips','Husary_64kbps':'husary_clips'}[recording]
with zipfile.ZipFile(sys.argv[1]) as archive:
    rows=json.loads(archive.read(recording+'.json'))
targets=json.load(gzip.open('assets/hafs_flow.gz'))
assert len(rows)==len(targets)==6236
clips=[]
for row,target in zip(sorted(rows,key=lambda r:(r['surah'],r['ayah'])),targets):
    n=len(target[1])
    intro=4 if row['ayah']==1 and row['surah'] not in [1,9] else 0
    parts=row['segments']
    words=[None]*n
    if parts and max(p[1] for p in parts)==n-intro:
        for first,end,a,b in parts:
            if end==first+1 and 0<=first<n-intro and 120<=b-a<=12000 and a>=0:
                words[first+intro]=[a,b]
    clips.append(words)
print(sum(bool(w) for line in clips for w in line),'verified single-word positions')
Path(f'assets/{output}.gz').write_bytes(gzip.compress(json.dumps(clips,separators=(',',':')).encode(),mtime=0))
