"""Private handbook index and a corpus-fitted TF-IDF tie breaker, never a clinical authority."""
import collections
import hashlib
import json
import math
from pathlib import Path
import re
from functools import lru_cache

VERSION = '3ef4e3f3971426f6c4e9c8da2021292ce0919211c579c515ee133f96c736d19d'
MODEL = Path(__file__).with_name('guide17.json')


def terms(text):
    text = text.lower().replace('ي','ی').replace('ك','ک').replace('\u200c',' ')
    return set(re.findall('[آ-غف-يپچژکگی]{3,}|[a-z]{3,}', text)) - set('این برای شده شود است های باید بیمار مصرف درمان دارد شود میباشد چیست'.split())


def chunks(text):
    if not isinstance(text,str) or hashlib.sha256(text.encode()).hexdigest()!=VERSION:
        raise ValueError('wrong edition')
    blocks = re.split(r'(?=بخش (?:اول|دوم|سوم|چهارم|پنجم|ششم|هفتم|هشتم):)',text)
    if len(blocks)!=9:
        raise ValueError('invalid structure')
    for section, block in enumerate(blocks):
        start=0
        while start<len(block):
            end=min(start+850,len(block))
            if end<len(block):
                cut=max(block.rfind(mark,start+550,end) for mark in ('.','؛'))
                end=(cut if cut>=0 else block.rfind(' ',start,end))+1
                if end<=start+100:
                    end=start+850
            yield section,start,block[start:end]
            if end==len(block):
                break
            start=end-100


def feature(t):
    return hashlib.sha256(t.encode()).hexdigest()[:16]


def fit(text):
    docs=[terms(body) for section,_,body in chunks(text) if section]
    freq=collections.Counter(w for d in docs for w in d)
    # Only recurring features, no strings, sequences, or dosage values.
    return {feature(w):[round(math.log((len(docs)+1)/(n+1)),3),
                        hex(sum(1<<i for i,d in enumerate(docs) if w in d))]
            for w,n in freq.items() if 2<=n<=len(docs)*0.85}


@lru_cache(maxsize=1)
def model():
    return json.loads(MODEL.read_text()) if MODEL.exists() else {}


def rerank(question,docs):
    if len(docs)<2:
        return docs
    features=model()
    keys=[features[feature(w)] for w in sorted(terms(question)) if feature(w) in features]
    weights={w:features[feature(w)][0] for w in terms(question) if feature(w) in features}
    shared=0
    if len(keys)>=2:
        shared=int(keys[0][1],16)
        for _,mask in keys[1:]:
            shared &= int(mask,16)
    total=sum(weights.values())
    if not total:
        return docs
    def score(pair):
        pos,doc=pair
        words=terms(doc['text'])
        overlap=sum(weights[w] for w in words & weights.keys())
        if shared and overlap:
            related=sum(bool(shared & int(features[k][1],16)) for k in map(feature,words) if k in features)
            overlap+=total*min(related,5)*0.03
        return pos-1.6*overlap/total
    return [d for _,d in sorted(enumerate(docs),key=score)]


def manage(db,data):
    if data.get('action')=='import':
        rows=list(chunks(data.get('text')))
        db.execute('CREATE VIRTUAL TABLE IF NOT EXISTS handbook17 USING fts5(section UNINDEXED,offset_chars UNINDEXED,body,keywords)')
        db.execute('DELETE FROM handbook17')
        db.executemany('INSERT INTO handbook17 VALUES(?,?,?,?)',
                       [(s,i,b,' '.join(sorted(terms(b)))) for s,i,b in rows])
    if not db.execute("SELECT 1 FROM sqlite_master WHERE name='handbook17'").fetchone():
        return dict(count=0,hits=[])
    query=data.get('query','')
    if not isinstance(query,str) or len(query)>250:
        raise ValueError()
    words=sorted(terms(query))[:12]
    hits=[]
    if words:
        sql='SELECT section,offset_chars,body FROM handbook17 WHERE handbook17 MATCH ? AND section>0 ORDER BY (offset_chars=0) DESC,rank LIMIT 6'
        hits=[dict(section=s,offset=i,text=b) for s,i,b in db.execute(sql,('keywords : ('+' AND '.join(words)+')',))]
    return dict(count=db.execute('SELECT count(*) FROM handbook17').fetchone()[0],hits=hits,version=VERSION)


if __name__=='__main__':
    import sys
    MODEL.write_text(json.dumps(fit(Path(sys.argv[1]).read_text()),sort_keys=True)+'\n')


def import_cardiovascular(db, text):
    """Preserve the supplied edition verbatim and index whole lines, including table rows."""
    if not text.strip():
        raise ValueError("Empty cardiovascular handbook")
    version = hashlib.sha256(text.encode("utf-8")).hexdigest()
    lines = text.splitlines(keepends=True)
    records = []
    offset = 0
    chapter = ""
    for line in lines:
        if re.search(r"فصل\s*[۰-۹0-9]+", line) and line.lstrip().startswith("#"):
            chapter = line.strip()
        if line.strip():
            records.append((offset, chapter, line, " ".join(sorted(terms(line + " " + chapter)))))
        offset += len(line)
    db.execute("CREATE TABLE IF NOT EXISTS cardiac_handbook_source (id INTEGER PRIMARY KEY, version TEXT, body TEXT)")
    db.execute("CREATE VIRTUAL TABLE IF NOT EXISTS cardiac_handbook_fts USING fts5(offset UNINDEXED, chapter UNINDEXED, body, keywords)")
    db.execute("INSERT OR REPLACE INTO cardiac_handbook_source VALUES (1, ?, ?)", (version, text))
    db.execute("DELETE FROM cardiac_handbook_fts")
    db.executemany("INSERT INTO cardiac_handbook_fts VALUES (?, ?, ?, ?)", records)
    return len(records)


def cardiovascular_passages(db, question, *, limit=4):
    if not db.execute("SELECT 1 FROM sqlite_master WHERE name='cardiac_handbook_fts'").fetchone():
        return []
    words = sorted(terms(question))[:16]
    if not words:
        return []
    match = "keywords : (" + " OR ".join(words) + ")"
    version = db.execute("SELECT version FROM cardiac_handbook_source WHERE id=1").fetchone()[0]
    rows = db.execute(
        "SELECT offset, chapter, body FROM cardiac_handbook_fts "
        "WHERE cardiac_handbook_fts MATCH ? AND substr(ltrim(body), 1, 1) != '#' ORDER BY rank LIMIT ?", (match, limit)
    )
    return [
        {"source": "مرجع جامع بیماری‌ها و فارماکوتراپی قلب و عروق (گزیدهٔ آموزشی)"
                   + (f" • {chapter}" if chapter else "") + f" • نویسهٔ {offset}",
         "text": body, "version": version}
        for offset, chapter, body in rows
    ]
