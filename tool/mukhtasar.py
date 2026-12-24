"""Bundle the unedited QuranEnc Arabic Al-Mukhtasar 1.0.0 export."""
import gzip
import json
import sqlite3
from pathlib import Path

source = sqlite3.connect("file:.runtime/arabic_mokhtasar.sqlite?mode=ro", uri=True)
base = sqlite3.connect(":memory:")
base.deserialize(gzip.decompress(Path("assets/study.gz").read_bytes()))
rows = source.execute("select sura,aya,translation,footnotes from translations order by sura,aya").fetchall()
assert len(rows) == 6236
assert [(s,a) for s,a,_,_ in rows] == base.execute("select s,a from docs where s>0 order by id").fetchall()
assert all(text and not notes for _,_,text,notes in rows)
data = json.dumps([text for _,_,text,_ in rows], ensure_ascii=False).encode()
Path("assets/mukhtasar.gz").write_bytes(gzip.compress(data,mtime=0))
