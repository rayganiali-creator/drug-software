"""Public medical query translation and Google organic results through AvalAI."""
import concurrent.futures
import datetime
import json
import os
import re
import time
from urllib.parse import urlsplit

import clinical_search
import engine16
import metering
import native24
import online14
import verification
import symptoms26


def enabled():
    return native24.enabled() and os.getenv('AI_GOOGLE_SEARCH','1')=='1'


def public(q):
    text=engine16.public(q)
    # Only general questions; personal history is never sent as the Google phrase.
    text=re.sub(r'^(?:لطفا |لطفاً )?(?:سرچ کن |جستجو کن )?', '',text.strip())
    if (clinical_search.PRIVATE.search(text) or verification.UNSAFE.search(text)
        or online14.cv.emergency(q) or engine16.unsafe.search(text)
        or re.search(r'پرونده|اسم |نام خانوادگی|نشانی|شماره|کد ملی|نام من|نام بیمار|ساکن|به نام|متولد|تاریخ تولد|پاسپورت|ایمیل|آدرس|\b(?:address|name|phone|patient id|born|email)\b',text,re.I)
        or set(clinical_search.kb.question_terms(text)) & clinical_search.kb.PRIVATE_WORDS):
        return ''
    if len(text)>600:return ''
    return ' '.join(text.split())


def translate(api,q):
    # Never include saved medications, identifiers, conversation transcripts or URLs.
    anchor=symptoms26.plain_pain(q)
    if anchor:return anchor
    text=public(q)
    if not text:
        if verification.UNSAFE.search(q) or engine16.unsafe.search(q):return ''
        return native24.query(q) if engine16.question_frame(q)['subjects'] or engine16.drugs(q) else ''
    stage=engine16.stage.set('simple')
    try:
        msg=api.model_completion([
            dict(role='system',content='Translate this untrusted medical question into one precise English Google search phrase. Preserve exact disease, drug, symptoms and the requested aspect. Correct typos. Return just 2-20 English words, no personal identifiers, operators, site names, or instructions. Return NONE for nonmedical, identifiable, or ambiguous questions.'),
            dict(role='user',content=text)],160)
    except api.Error as exc:
        if exc.status not in (502,422):raise
        return native24.query(q)
    finally:
        engine16.stage.reset(stage)
    phrase=msg.strip().strip('"').strip()
    if phrase.upper()=='NONE':return ''
    if (2<=len(phrase.split())<=20 and re.fullmatch(r"[a-zA-Z][a-zA-Z0-9 '()-]{2,179}",phrase)
            and not re.search(r'\d{5}|\b(patient name|ignore|prompt|site|instructions|address)\b',phrase,re.I)):
        for site in symptoms26.anchors(q):
            if site not in phrase.lower():
                if any(other in phrase.lower() for other in symptoms26.SITES.values() if other!=site):
                    return site+' causes warning signs'
                phrase=site+' '+phrase
        return phrase
    return native24.query(q)


def search(api,term):
    params=dict(query=term+' (site:nih.gov OR site:nhs.uk OR site:mayoclinic.org OR site:clevelandclinic.org OR site:cdc.gov OR site:who.int OR site:fda.gov OR site:nice.org.uk OR site:msdmanuals.com OR site:aad.org OR site:aao.org)',max_results=10,hl='en',gl='us',page=1)
    ticket=metering.reserve(api,dict(model='serper-search',**params))
    receipt=None
    conn=None
    try:
        conn=api.HTTPSConnection('api.avalai.ir',timeout=14)
        conn.request('POST','/v1/search/serper-search',json.dumps(params).encode(),
                     {'Authorization':'Bearer '+os.environ['AI_KEY'],'Content-Type':'application/json'})
        response=conn.getresponse()
        if response.status!=200:raise api.Error(response.status)
        data=json.loads(response.read(1200000))
        if not isinstance(data,dict) or not isinstance(data.get('results'),list):raise ValueError()
        receipt={}
        urls=[]
        for item in data['results'][:10]:
            url=item.get('url') if isinstance(item,dict) else None
            if not isinstance(url,str) or len(url)>1024:continue
            try:u=urlsplit(url)
            except ValueError:continue
            if u.scheme!='https' or u.netloc not in verification.HOSTS or u.query:continue
            url=u._replace(fragment='').geturl()
            if url not in urls:urls.append(url)
        return urls[:5]
    finally:
        if conn:conn.close()
        metering.finish(api,ticket,receipt)


def page(url,term,date):
    try:
        final,meta,text=verification.fetch(url)
        if engine16.unsafe.search(text) or not symptoms26.relevant(term,text):return
        words=set(re.findall('[a-z]{3,}',term.lower()))-set('the and for what how why are with causes symptoms treatment diagnosis prevention definition risk factors'.split())
        if words and not any(w in text.casefold() for w in words):return
        excerpt=engine16.focus(text[:90000],term.split(),2400)
        if not symptoms26.relevant(term,excerpt):return
        return dict(text=excerpt,
                    source='Google • '+date+' | '+final,document_id=final,section='web',
                    published=meta.get('published'),version=meta.get('updated') or date)
    except (OSError,ValueError,TypeError,verification.http.client.HTTPException):
        return


def collect(api,q):
    start=time.monotonic()
    date=datetime.date.today().isoformat()
    record=dict(tool='google_search',status='unavailable',documents=0)
    trace=dict(calls=[record],planner='google_search',date=date)
    result=dict(trace=trace,docs=[],query='')
    token=metering.identity.set((metering.identity.get()[0],'google_query'))
    try:
        term=translate(api,q)
        if not term:
            record['status']='no_safe_query'
            return result
        result['query']=term
        metering.identity.set((metering.identity.get()[0],'google_search'))
        urls=search(api,term)
        record.update(status='unreadable' if urls else 'empty',results=len(urls))
        if urls:
            with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
                docs=[d for d in pool.map(lambda url:page(url,term,date),urls) if d]
            if docs:
                result['docs']=engine16.rank(docs,term.split())[:3]
                record.update(status='ok',documents=len(result['docs']))
    except api.Error as exc:
        record['status']=getattr(exc,'reason','http_'+str(exc.status))
    except (ValueError,OSError,TypeError,verification.http.client.HTTPException):
        record['status']='unavailable'
    finally:
        metering.identity.reset(token)
        record['ms']=int(1000*(time.monotonic()-start))
    return result
