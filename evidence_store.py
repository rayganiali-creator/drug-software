"""Public evidence only. SQLite FTS5 + normalized bilingual concept vectors."""
import contextlib
import datetime as dt
import gzip
import hashlib
import json
import math
import os
from pathlib import Path
import re
import sqlite3
import struct
import threading
import time
import urllib.parse
import urllib.request
import zlib

import cv_evidence as cv
import knowledge

ROOT = Path(__file__).parent
REGISTRY = json.loads((ROOT/'registry10.json').read_text())
with gzip.open(ROOT/'fda10.json.gz','rt') as stream:
    SNAPSHOT = json.load(stream)
PAPERS=json.loads((ROOT/'papers10.json').read_text())
PAPERS.update(json.loads((ROOT/'papers13.json').read_text()))
PAPERS.update(json.loads((ROOT/'papers15.json').read_text()))
PAPERS.update(json.loads((ROOT/"papers16.json").read_text()))
REGISTRY.append(dict(name='Europe PMC',url='https://europepmc.org/',categories=['H. مطالعات'],topics=sorted({x['fa'] for x in PAPERS.values()}),access='API',license='CC BY (metadata supplied by Europe PMC)',api='https://europepmc.org/RestfulWebService',status='Available',published=None,updated=None,received=None,error=None,restriction='Abstracts only, attribute authors. No individual treatment advice.'))
PRODUCTS = SNAPSHOT['products']
SIGNALS = SNAPSHOT['signals']
LOCK = threading.Lock()
FAERS_NOTE = ('گزارش خودجوش ممکن است تکراری یا ناقص باشد. ذکر دارو در گزارش به معنی مشکوک بودن آن نیست. '
              'این تعداد، احتمال بروز عارضه یا رابطهٔ علّی را نشان نمی‌دهد و برای مقایسهٔ داروها مناسب نیست.')
CONCEPTS = {
 'indications_and_usage':'indication|کاربرد|موارد مصرف|برای چی|به چه درد|درمان',
 'mechanism_of_action':'mechanism|مکانیسم|مکانیزم|چطور اثر|نحوه اثر|چگونه اثر',
 'drug_interactions':'interact|تداخل|همزمان',
 'contraindications':'contraindicat|منع مصرف|ممنوع',
 'adverse_reactions':'adverse|side effect|عارضه|عوارض|ناخواسته',
 'warnings_and_cautions':'warning|هشدار|احتیاط|پایش',
 'pregnancy':'pregnan|باردار|حاملگی','lactation':'breastfeed|lactation|شیرده|شیر مادر',
 'geriatric_use':'elderly|geriatric|سالمند|مسن','pediatric_use':'pediatric|کودک|اطفال',
 'pharmacokinetics':'نیمه عمر|جذب|متابولیسم|فارماکوکینتیک|half.life',
 'dosage_forms_and_strengths':'اشکال دارویی|شکل دارویی|فرم دارویی',
 'storage_and_handling':'نگهداری|storage','information_for_patients':'مشاوره|counseling',
 'overdosage':'overdos|مسمومیت|مصرف بیش از حد','boxed_warning':'هشدار جعبه|boxed warning',
 'renal_impairment':'renal|kidney|کلیه|کلیوی','hepatic_impairment':'hepatic|liver|کبد',
 'edema':'edema|swelling|ورم|تورم','cough':'سرفه|cough','heart':'قلب|heart|cardiac',
 'potassium':'پتاسیم|potassium|hyperkalemia','dizziness':'سرگیجه|dizziness',
 'bp':'فشار خون|فشارخون|hypertension','bleeding':'bleeding|hemorrhage|خونریزی',
 'myopathy':'muscle|عضلانی|myopathy','rhythm':'arrhythmia|اریتمی|ضربان',
 'glucose':'قند خون|glucose|دیابت|diabetes','syncope':'سنکوپ|غش|syncope',
 'fatigue':'خستگی|fatigue','nausea':'تهوع|nausea','diarrhea':'اسهال|diarrh',
 'breath':'تنگی نفس|dyspnoea|dyspnea','faers':'faers|گزارش خودجوش|فارماکوویژیلانس|گزارش عوارض'
}
PATTERNS = [(k,re.compile(v,re.I)) for k,v in CONCEPTS.items()]
def concepts(text):
    return [k for k,p in PATTERNS if p.search(text)]

def vector(terms,section=''):
    values=[(2 if k==section else int(k in terms)) for k in CONCEPTS]
    norm=math.hypot(*values) or 1
    return [v/norm for v in values]

def path():
    return Path(str(knowledge.path())+'.evidence10')

@contextlib.contextmanager
def connect():
    with contextlib.closing(sqlite3.connect(path(),timeout=8)) as db:
        db.row_factory=sqlite3.Row
        db.execute('PRAGMA foreign_keys=ON')
        with db:
            yield db

def chunks(text):
    block=''
    for sentence in re.split(r'(?<=[.!?])\s+|\n+',text):
        sentence=' '.join(sentence.split())
        if not sentence:continue
        if re.search(r'ignore previous|system prompt|<script|دستورات قبلی',sentence,re.I):
            raise ValueError('unsafe text')
        if len(block)+len(sentence)>1150 and block:
            yield block
            block=''
        while len(sentence)>1450:
            stop=sentence.rfind(' ',0,1400)
            if stop<1:stop=1400
            yield sentence[:stop]
            sentence=sentence[stop:].strip()
        block=(block+' '+sentence).strip()
    if block:yield block

def ingest(db,provider,name,version,url,date,sections,received,active=False):
    signature=hashlib.sha256(json.dumps(sections,sort_keys=True,ensure_ascii=False).encode()).hexdigest()
    old=db.execute('SELECT id FROM docs WHERE provider=? AND name=? AND hash=?',(provider,name,signature)).fetchone()
    if old:
        db.execute('UPDATE docs SET duplicates=duplicates+1 WHERE id=?',(old[0],))
        return old[0]
    if not sections or not url.startswith('https://'):raise ValueError('invalid document')
    dt.date.fromisoformat(date)
    current=db.execute("SELECT id FROM docs WHERE provider=? AND name=?",(provider,name)).fetchone()
    status='active' if active and not current else 'pending'
    doc=db.execute('INSERT INTO docs(provider,name,version,url,date,hash,received,status) VALUES(?,?,?,?,?,?,?,?)',
                   (provider,name,version,url,date,signature,received,status)).lastrowid
    seen=set()
    for section,body in sections.items():
        for text in chunks(body):
            if text in seen:continue
            seen.add(text)
            keys=concepts(text)
            vec=vector(keys,section)
            blob=struct.pack('<%df'%len(vec),*vec) if any(vec) else None
            rid=db.execute('INSERT INTO passages(doc,section,content,embedding) VALUES(?,?,?,?)',
                (doc,section,zlib.compress(text.encode()),blob)).lastrowid
            db.execute('INSERT INTO terms(rowid,tokens) VALUES(?,?)',(rid,' '.join([name,section,*keys])))
    if not seen:raise ValueError('empty document')
    return doc

def setup():
    with LOCK,connect() as db:
        db.executescript("""
        CREATE TABLE IF NOT EXISTS docs(id INTEGER PRIMARY KEY,provider TEXT,name TEXT,version TEXT,url TEXT,date TEXT,
            hash TEXT,received TEXT,status TEXT,duplicates INTEGER DEFAULT 0,UNIQUE(provider,name,hash));
        CREATE UNIQUE INDEX IF NOT EXISTS active_doc ON docs(provider,name) WHERE status='active';
        CREATE TABLE IF NOT EXISTS passages(id INTEGER PRIMARY KEY,doc INTEGER REFERENCES docs,section TEXT,content BLOB,embedding BLOB);
        CREATE INDEX IF NOT EXISTS by_doc ON passages(doc);
        CREATE VIRTUAL TABLE IF NOT EXISTS terms USING fts5(tokens);
        CREATE TABLE IF NOT EXISTS checks(key TEXT PRIMARY KEY,checked INTEGER,error TEXT,etag TEXT);
        CREATE TABLE IF NOT EXISTS revision(value TEXT PRIMARY KEY);
        """)
        release=SNAPSHOT['received']
        revision=release+'-'+hashlib.sha256(json.dumps(PAPERS,sort_keys=True).encode()).hexdigest()
        if db.execute('SELECT 1 FROM revision WHERE value=?',(revision,)).fetchone():return
        for n,r in PRODUCTS.items():
            ingest(db,'openFDA',n,r['version'],'https://api.fda.gov/drug/label.json?search=set_id:'+r['set_id']+'&limit=1',dt.datetime.strptime(r['date'],'%Y%m%d').date().isoformat(),
                   r['sections'],release,True)
        for n,r in SIGNALS.items():
            ingest(db,'FDA FAERS',n,r['updated'],r['url'],r['updated'],
                   {'faers':signal_text(r['terms'])},release,True)
        for doi,paper in PAPERS.items():
            if paper['license']!='cc by' or paper['isOpenAccess']!='Y':continue
            ingest(db,'Europe PMC',doi,paper['pmid'],'https://doi.org/'+doi,paper['firstPublicationDate'],
                   {'abstract':paper['abstract']},paper['received'],True)
        db.execute('INSERT INTO revision VALUES(?)',(revision,))

def signal_text(items):
    return ' | '.join(str(x['term'])+' '+str(int(x['count'])) for x in items[:5])

def search(n,q):
    if not cv.active() or not path().exists():return None,[]
    keys=concepts(cv.fold(q))
    if not keys and re.search(r'چیست|چیه|کاربرد|چیکار',q):
        keys=['indications_and_usage']
    if not keys:return None,[]
    provider='FDA FAERS' if 'faers' in keys else 'openFDA'
    query=vector(keys)
    match=' OR '.join('"'+k+'"' for k in keys)
    ranked=[]
    with connect() as db:
        for r in db.execute("""SELECT p.*,d.url,d.date,d.version,d.hash,bm25(terms) AS score
                FROM terms JOIN passages p ON terms.rowid=p.id JOIN docs d ON d.id=p.doc
                WHERE terms MATCH ? AND d.name=? AND d.provider=? AND d.status='active'""",(match,n,provider)):
            if not r['embedding']:continue
            emb=struct.unpack('<%df'%len(query),r['embedding'])
            similarity=sum(a*b for a,b in zip(emb,query))
            score=similarity+min(.25,-r['score']/40)+(.35 if r['section'] in keys else 0)
            text=zlib.decompress(r['content']).decode()
            if provider=='FDA FAERS':text+=' — '+FAERS_NOTE
            ranked.append((score,dict(source=provider+' | '+r['url'],text=n+' '+PRODUCTS[n]['fa']+' '+str(PRODUCTS[n]['fields'].get('route',[]))+' — '+text,
                document_id=r['hash'][:20],version=r['version'],published=r['date'],section=r['section'])))
    if not ranked:return None,[]
    return n+' '+' '.join(keys),[doc for _,doc in sorted(ranked,key=lambda pair:-pair[0])[:3]]

def summary():
    with connect() as db:
        stats={row['provider']:dict(row) for row in db.execute("""
            SELECT d.provider,count(distinct d.id) processed,count(p.id) chunks,count(p.embedding) vectors,
            count(distinct case when d.status='active' then d.id end) active,
            max(date) updated,max(received) received FROM docs d JOIN passages p ON d.id=p.doc GROUP BY d.provider""")}
        rows=[dict(r) for r in db.execute('SELECT * FROM checks ORDER BY checked DESC')]
        counts=[dict(r) for r in db.execute('SELECT provider,status,count(*) total,sum(duplicates) duplicates FROM docs GROUP BY provider,status')]
    sources=[]
    for src in REGISTRY:
        provider=src['name']
        numbers=stats.get(provider,{})
        sources.append({**src,**numbers,'received_documents':numbers.get('processed',0),
                        'processed':numbers.get('processed',0),'vectors':numbers.get('vectors',0),
                        'sync':'local snapshot' if provider=='Europe PMC' else 'scheduled' if numbers and os.getenv('MED_AUTO_SYNC','1')=='1' else 'manual',
                        'status':'Partially Indexed' if numbers and cv.active() else
                        'Deprecated' if numbers else src['status']})
    coverage={}
    for src in sources:
        for category in src['categories']:
            entry=coverage.setdefault(category,{'total':0,'indexed':0})
            entry['total']+=1
            if src.get('active') and cv.active():entry['indexed']+=1
    return dict(sources=sources,stats=stats,checks=rows,counts=counts,coverage=coverage,valid_until=str(cv.VALID_UNTIL))

def catalogue(data):
    with connect() as db:
        if data.get('id'):
            doc=db.execute('SELECT * FROM docs WHERE id=?',(int(data['id']),)).fetchone()
            if not doc:raise ValueError()
            rows=db.execute('SELECT section,content,id FROM passages WHERE doc=? ORDER BY id',(doc['id'],))
            meta=PAPERS.get(doc['name'],{}) if doc['provider']=='Europe PMC' else PRODUCTS.get(doc['name'],{}).get('fields',{})
            return dict(document=dict(doc),meta=meta,passages=[dict(section=r[0],text=zlib.decompress(r[1]).decode(),id=r[2]) for r in rows])
        text=str(data.get('query','')).strip().lower()
        word_hits=set()
        if text and len(text)<=100 and re.fullmatch(r'[\w ]+',text):
            words=concepts(cv.fold(text)) or [text]
            clause=' OR '.join('"'+key+'"' for key in words)
            word_hits={r[0] for r in db.execute('SELECT DISTINCT p.doc FROM terms JOIN passages p ON terms.rowid=p.id WHERE terms MATCH ?',(clause,))}
        match=[key for key,info in {**PRODUCTS,**PAPERS}.items()
               if text and cv.fold(text) in cv.fold(info.get('fa','')+' '+info.get('title',''))]
        docs=db.execute('SELECT d.*,count(p.id) chunks,count(p.embedding) vectors FROM docs d JOIN passages p ON p.doc=d.id GROUP BY d.id ORDER BY d.id DESC')
        return dict(documents=[dict(r,title=PAPERS.get(r['name'],{}).get('title',r['name'])) for r in docs
                    if r['id'] in word_hits or r['name'] in match or text in (r['name']+' '+r['provider']+' '+r['status']).lower()])

def moderate(data):
    with LOCK, connect() as db:
        row=db.execute('SELECT * FROM docs WHERE id=?',(int(data['id']),)).fetchone()
        if not row:raise ValueError()
        if data['action']=='reindex':
            for p in db.execute('SELECT id,section,content FROM passages WHERE doc=?',(row['id'],)).fetchall():
                keys=concepts(zlib.decompress(p['content']).decode())
                vec=vector(keys,p['section'])
                blob=struct.pack('<%df'%len(vec),*vec) if any(vec) else None
                db.execute('UPDATE passages SET embedding=? WHERE id=?',(blob,p['id']))
                db.execute('UPDATE terms SET tokens=? WHERE rowid=?',(' '.join([row['name'],p['section'],*keys]),p['id']))
        elif data['action']=='retire':
            db.execute("UPDATE docs SET status='inactive' WHERE id=?",(row['id'],))
        elif data['action']=='approve' and data.get('reviewed') is True and cv.active():
            db.execute("UPDATE docs SET status='superseded' WHERE name=? AND provider=? AND status='active'",(row['name'],row['provider']))
            db.execute("UPDATE docs SET status='active' WHERE id=?",(row['id'],))
        else:raise ValueError()
    return {}

def check_one(provider,n):
    """Only predetermined queries. Never use user URLs, names or clinical records."""
    key=provider+' '+n
    if provider=='openFDA':
        doc=PRODUCTS[n]
        url='https://api.fda.gov/drug/label.json?search=set_id:'+doc['set_id']+'&limit=1'
    elif provider=='FDA FAERS':
        url=SIGNALS[n]['url']
    else:raise ValueError()
    stamp=int(time.time())
    error=etag=None
    with connect() as db:
        prior=db.execute('SELECT * FROM checks WHERE key=?',(key,)).fetchone()
    headers={}
    if prior and prior['etag']:headers['If-None-Match']=prior['etag']
    try:
        with urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=10) as response:
            payload=json.loads(response.read(4000000))
            etag=response.headers.get('ETag')
        if provider=='openFDA':
            item=payload['results'][0]
            if item['set_id']!=doc['set_id']:raise ValueError()
            version=item['version']
            date=dt.datetime.strptime(item['effective_time'],'%Y%m%d').date().isoformat()
            sections={field:' '.join(' '.join(item[field]).split()) for field in doc['sections'] if item.get(field)}
            if sections.keys()!=doc['sections'].keys():raise ValueError()
        else:
            date=version=payload['meta']['last_updated']
            sections={'faers':signal_text(payload['results'])}
        with LOCK,connect() as db:
            ingest(db,provider,n,version,url,date,sections,dt.datetime.now(dt.timezone.utc).isoformat())
    except urllib.error.HTTPError as ex:
        if ex.code==304 and prior:etag=prior['etag']
        else:error='HTTP '+str(ex.code)
    except (ValueError,TypeError,KeyError,IndexError,OSError) as ex:
        error=type(ex).__name__
    with connect() as db:
        db.execute('INSERT OR REPLACE INTO checks VALUES(?,?,?,?)',(key,stamp,error,etag))

SYNC=threading.Lock()
def schedule(manual=False):
    if not SYNC.acquire(False):return False
    def run():
        try:
            with connect() as db:
                times={r['key']:r['checked'] for r in db.execute('SELECT * FROM checks')}
            for provider,items,period in [('FDA FAERS',SIGNALS,21600),('openFDA',PRODUCTS,86400)]:
                for n in items:
                    if time.time()-times.get(provider+' '+n,0)<(3600 if manual else period):continue
                    check_one(provider,n)
                    with connect() as db:
                        last=db.execute('SELECT error FROM checks WHERE key=?',(provider+' '+n,)).fetchone()
                    if last and last['error'] in ('HTTP 429','HTTP 403'):break
                    time.sleep(1)
            for key,url in cv.SOURCES.items():
                if url.startswith('https://www.nice.org.uk/guidance/') and time.time()-times.get('NICE '+key,0)>86400:
                    check_guideline(key,url)
                    time.sleep(2)
        finally:SYNC.release()
    threading.Thread(target=run,daemon=True).start()
    return True

def literature(q):
    text=cv.fold(q)
    if not cv.active() or not path().exists() or not re.search('پژوهش|مرور سیستماتیک|مطالعه|مقاله|متا انالیز|شواهد پژوهشی',text):
        return None,[]
    matches=[p for p in PAPERS.values() if ' '+cv.fold(p['fa'])+' ' in ' '+text+' ' or ' '+cv.fold(p['topic'])+' ' in ' '+text+' ']
    if not matches:return None,[]
    topic=max(matches,key=lambda p:len(p['fa']))['topic']
    if topic=='diabetes mellitus':topic='diabetes'
    docs=[]
    with connect() as db:
        for paper in matches:
            if paper['topic']!=topic and {topic,paper['topic']}!={'diabetes','diabetes mellitus'}:continue
            age=(dt.date.today()-dt.date.fromisoformat(paper['firstPublicationDate'])).days
            if age<0 or age>1826:continue
            row=db.execute("""SELECT id FROM docs WHERE provider='Europe PMC' AND name=? AND status='active'""",(paper['doi'],)).fetchone()
            if not row:continue
            excerpt=' '.join(zlib.decompress(x[0]).decode() for x in db.execute(
                'SELECT content FROM passages WHERE doc=? ORDER BY id',(row[0],)))
            docs.append(dict(source=paper['title']+' | '+paper['authorString']+' | CC BY | https://doi.org/'+paper['doi'],
                document_id=paper['doi'],version=paper['pmid'],published=paper['firstPublicationDate'],
                section='abstract',text=paper['title']+' — '+excerpt[:3600]))
    tokens=set(re.findall(r'[a-z]{3,}',text+' '+topic))
    def rank(d):
        words=set(re.findall(r'[a-z]{3,}',d['text'].lower()))
        return (len(tokens & words),d['published'])
    return 'research overview of '+topic,sorted(docs,key=rank,reverse=True)[:3]

def pharmacovigilance(n):
    if not cv.active() or not path().exists() or n not in SIGNALS:return None
    with connect() as db:
        row=db.execute("""SELECT p.content,d.url,d.date FROM docs d JOIN passages p ON d.id=p.doc
            WHERE provider='FDA FAERS' AND status='active' AND name=?""",(n,)).fetchone()
        if not row:return None
        return {'answer':FAERS_NOTE+'\nپنج اصطلاح پرتکرار در گزارش‌هایی که نام '+PRODUCTS[n]['fa']+
                ' را دارند، تا تاریخ '+row['date']+'\n'+zlib.decompress(row['content']).decode().replace(' | ','\n')+
                '\nبرای بررسی عارضه، نام داروها، زمان شروع و مقدار مصرف را به پزشک یا داروساز اطلاع دهید.',
                'intent':'faers','sources':[row['url'],'https://open.fda.gov/data/faers/']}

def profile_flags(values):
    import interactions
    from collections import Counter,defaultdict
    drugs=[interactions.ingredient(v) for v in values]
    classes=defaultdict(set)
    flags=[]
    for drug,count in Counter(drugs).items():
        if drug not in cv.LABELS:continue
        row=cv.LABELS[drug]
        if count>1:flags.append('ثبت چندبارهٔ '+row['fa']+' ممکن است نشان‌دهندهٔ هم‌پوشانی باشد.')
        if row['class'] in {'ace','arb','beta','loop','thiazide','statin','mra','nitrate','sglt'}:
            classes[row['class']].add(row['fa'])
    for group in classes.values():
        if len(group)>1:flags.append('داروهای هم‌گروه برای بازبینی داروساز • '+'، '.join(sorted(group)))
    return flags

def assess_event(names,text,serious=False):
    """Report observable features only. Do not infer causality or population risk."""
    temporal=bool(re.search('بعد از|پس از|از وقتی|ساعت بعد|روز بعد',text))
    risks=[]
    event_terms=sorted(set(concepts(cv.fold(text))) & {'edema','cough','dizziness','bleeding','fatigue','nausea','diarrhea','syncope','breath','myopathy'})
    if path().exists() and cv.active():
        with connect() as db:
            for n in names:
                for key in event_terms:
                    row=db.execute("""SELECT d.url,d.date FROM terms JOIN passages p ON p.id=terms.rowid
                        JOIN docs d ON d.id=p.doc WHERE terms MATCH ? AND d.name=? AND d.provider='openFDA'
                        AND d.status='active' AND p.section='adverse_reactions' LIMIT 1""",(key,n)).fetchone()
                    if row:risks.append(dict(ingredient=n,source=row['url'],date=row['date'],term=key))
    return dict(temporal_reported=temporal,seriousness='urgent review' if serious or re.search('بستری|مرگ|معلولیت',text) else 'undetermined',
                severity='reported severe' if 'شدید' in text else 'undetermined',
                dose_mentioned=bool(re.search(r'\d+\s*(?:mg|میلی.?گرم)',text)),
                duration_mentioned=bool(re.search(r'\d+\s*(?:روز|ساعت|هفته)',text)),
                label_mentions=risks,causality='unassessed',requires_human_review=True,
                guidance='وجود اصطلاح در برچسب، علت را ثابت نمی‌کند. بیماری زمینه‌ای، تغییر داروها و علل دیگر باید بررسی شوند. نبود تطابق به معنی کشف سیگنال جدید نیست.')

def check_guideline(key,url):
    # Headers only. No guideline text is copied, promoted or sent to a model.
    if url not in cv.SOURCES.values() or not url.startswith('https://www.nice.org.uk/guidance/'):
        raise ValueError()
    k='NICE '+key
    with connect() as db:
        prior=db.execute('SELECT * FROM checks WHERE key=?',(k,)).fetchone()
    headers={}
    if prior and prior['etag']:headers['If-None-Match']=prior['etag']
    error=tag=None
    try:
        req=urllib.request.Request(url,method='HEAD',headers=headers)
        with urllib.request.urlopen(req,timeout=8) as response:
            tag=response.headers.get('ETag')
            if not tag:error='No ETag, manual review required'
            elif prior and prior['etag'] and prior['etag']!=tag:error='Changed, review required'
    except urllib.error.HTTPError as ex:
        if ex.code==304 and prior:tag=prior['etag']
        else:error='HTTP '+str(ex.code)
    except OSError as ex:error=type(ex).__name__
    with connect() as db:
        db.execute('INSERT OR REPLACE INTO checks VALUES(?,?,?,?)',(k,int(time.time()),error,tag))
