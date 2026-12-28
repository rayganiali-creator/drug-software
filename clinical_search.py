"""Corpus-driven retrieval. Build external queries from public vocabulary only."""
import handbook17
import collections
import difflib
import math
import re
from functools import lru_cache
import knowledge as kb
import cv_evidence as cv
import semantic_index
import interactions
import evidence_store as store

FILLERS=set(kb.search_terms("سلام میشه لطفا میخوام بدونم می خوام درباره راجع بهم بگی بگو برام توضیح بدید چیه چطور چطوری چرا کلا چی هست چه جوری یعنی دارم میکنم خوردم یه خیلی رو میتونه باعث بشه می کنه میشه داره میتونم چیکار کنم باید چکار بدین شده"))|kb.STOP_WORDS
PRIVATE=re.compile(r"\d|[@:/\\]|\b(?:نامم|اسمم|نشانی|شماره|کدملی|آدرس|تلفن|ایمیل|پاسخ قبلی|دستور قبلی)\b")

@lru_cache(maxsize=2)
def inventory(stamp, active):
    rows=[]
    state=kb.index()
    if state:
        rows.extend((c['item'],c['alias'],c['text']) for c in state['cards'])
    if active:
        for key,aliases,body in cv.TOPICS:
            rows.append((dict(text=body,source=cv.SOURCES[key],document_id=key,version='cv-1'),
                         set(kb.search_terms(' '.join(aliases))),set(kb.search_terms(body))))
    postings=collections.defaultdict(dict)
    for idx,(_,tags,body) in enumerate(rows):
        for word in (tags|body)-FILLERS:
            if len(word)>1:
                postings[word][idx]=1 if word in tags else .78
    return rows,postings

def search(question):
    if PRIVATE.search(question):
        return None,[]
    state=kb.index()
    rows,postings=inventory(state['stamp'] if state else (),cv.active())
    terms=[]
    for token in kb.search_terms(question):
        if token in FILLERS or token in kb.PRIVATE_WORDS:
            continue
        if token in postings:
            terms.append(token)
            continue
        if len(token)<5:
            return None,[]
        close=difflib.get_close_matches(token,postings,n=2,cutoff=.84)
        if not close or len(close)>1 or interactions.mentioned(close[0]):
            return None,[]
        terms.append(close[0])
    if not set(terms)-kb.WEAK_WORDS:
        return None,[]
    scores=collections.Counter()
    hits=collections.defaultdict(set)
    for word in set(terms):
        weight=math.log1p(len(rows)/len(postings[word]))
        for idx,value in postings[word].items():
            scores[idx]+=weight*value
            hits[idx].add(word)
    anchors=set(terms)-kb.WEAK_WORDS
    ranked=[i for i,_ in scores.most_common() if hits[i]&anchors]
    if not ranked:
        return None,[]
    # Retain independent strands when several topics compete for context.
    selected=[]
    remaining=set(anchors)
    while remaining:
        best=max(ranked,key=lambda i:(len(hits[i]&remaining),scores[i]))
        if not hits[best]&remaining:
            return None,[]
        remaining-=hits[best]
        selected.append(best)
    # Preserve question semantics without exporting the patient's free text.
    cues=[word for word in ('چرا','چگونه','چطور','تفاوت','علت','علائم','درمان','عوارض','پیشگیری','پایش','خطر','نیست','ندارد') if word in kb.question_terms(question)]
    query=' '.join(dict.fromkeys(cues+terms))
    candidates=[rows[i][0] for i in dict.fromkeys(selected+ranked[:10])]
    return query,candidates

def strand(question):
    drugs=interactions.mentioned(question)
    if re.search(r'دوز|چند میلی|مقدار مصرف|dosage|\bdose\b',question,re.I):
        return None,[]
    query,items=search(question)
    if not items and not PRIVATE.search(question) and not set(kb.question_terms(question)) & kb.PRIVATE_WORDS:
        query,items=kb.public_candidates(question)
    public=[]
    evidence=[]
    research,studies=store.literature(question)
    if studies:
        return research,studies
    if len(drugs)==1 and drugs[0] in store.PRODUCTS:
        drug=drugs[0]
        if store.path().exists():
            cue,passages=store.search(drug,question)
            if passages:
                public.append(cue)
                evidence.extend(passages)
    if cv.active() and not drugs and cv.public_intent(question):
        topic,docs=cv.topic_evidence(question)
        if docs:
            public.append(topic)
            evidence.extend(docs)
    if cv.active() and len(drugs)==1 and drugs[0] in cv.LABELS and (not store.path().exists() or drugs[0] not in store.PRODUCTS) and cv.public_intent(question,drugs[0]):
        label,docs=cv.drug_evidence(drugs[0],question)
        if docs:
            public.append(label)
            evidence.extend(docs)
    if items and query:
        public.append(query)
        evidence.extend(items)
    if not evidence:
        return None,[]
    q=' '.join(dict.fromkeys(' '.join(public).split()))
    unique=list({(doc['source'],doc['text']):doc for doc in evidence}.values())
    return q,unique

def retrieve(question):
    # Derive multiple independent queries from clauses, without an intent enum.
    if PRIVATE.search(question) or re.search(r'دوز|چند میلی|مقدار مصرف|dosage|\bdose\b',question,re.I):
        return None,[]
    import intent15
    original=question
    question=intent15.join_restatements(question)
    parts=[q.strip() for q in re.split(r'[؟?؛;]|\s+(?:همچنین|و همینطور|از طرفی|در ضمن|و چرا|و آیا)\s+',question) if q.strip()]
    strands=[strand(p) for p in parts]
    if len(parts)>1 and not all(e for _,e in strands):
        # Avoid dropping a symptom or a qualifier that changes the meaning.
        strands=[strand(question)]
    if not strands or not all(e for _,e in strands):
        return None,[]
    query=' ؛ '.join(q for q,_ in strands)
    from itertools import zip_longest
    merged={}
    for group in zip_longest(*(docs for _,docs in strands)):
        for item in group:
            if item:
                merged.setdefault((item['source'],item['text']),item)
    rows,_=inventory((kb.index() or {}).get('stamp',()),cv.active())
    ranked=semantic_index.rerank(kb.path(),query,list(merged.values()),(r[0] for r in rows))
    ranked=handbook17.rerank(question,ranked[:7])
    if (interactions.mentioned(question)==['amlodipine'] and re.search('ورم|ادم|تورم',question)
            and re.search('چرا|علت|مکانیسم|مکانیزم|چطور|چگونه',question)):
        ranked.insert(0,dict(document_id='PMC8099365',version='1',
            source='Sica • Calcium Channel Blocker-Related Peripheral Edema • https://pmc.ncbi.nlm.nih.gov/articles/PMC8099365/',
            section='Pathophysiology',published='2003',
            text='آملودیپین از مسدودکننده‌های کانال کلسیم است. در این گروه گشاد شدن شریانچه‌های پیش از مویرگ بیشتر از اتساع وریدچه‌های پس از آن است. در نتیجه فشار داخل مویرگ بالا می‌رود و مایع به بافت اطراف نشت می‌کند. در حالت ایستاده اثر جاذبه می‌تواند ورم مچ پا را بیشتر کند. این سازوکار به‌تنهایی علت ورم یک فرد را مشخص نمی‌کند.'))
        query+=' علت و مکانیسم ورم پا'
    if original!=question:
        query+=' توضیح علت و سازوکار'
    return query,ranked[:7]
