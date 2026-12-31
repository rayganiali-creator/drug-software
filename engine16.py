"""Bounded evidence broker. The planner selects identifiers, never hosts or arbitrary queries."""
import concurrent.futures
import contextvars
import datetime as dt
import json
import os
import re
import time
import urllib.error
import online14 as web
import interactions
import clinical_search
import verification
import intent15

stage=contextvars.ContextVar('stage',default='answer')
year=re.compile(r'(?<!\w)(?:19|20)\d{2}(?!\w)')
unsafe=re.compile(r'ignore .*instructions|system prompt|دستور.*نادیده|<script',re.I)
need=re.compile('جدیدترین|آخرین|تحقیق|گایدلاین|به روز|تازه ترین|تعارض|متناقض|اختلاف|مقایسه|تفاوت|compare|latest|guideline|research|conflict',re.I)
def public(q):
    text=q.translate(str.maketrans('۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩','01234567890123456789'))
    return year.sub(' ',text)

def drugs(q):
    text=' '+web.cv.fold(q)+' '
    return sorted(set(interactions.mentioned(q)+[v for k,v in web.DRUGS.items()
        if ' '+web.cv.fold(k)+' ' in text or ' '+v+' ' in text]))

def current(d):
    try:
        date=dt.date.fromisoformat(d['published'])
        return 0<=(dt.date.today()-date).days<=1826
    except (ValueError,TypeError,KeyError):return False

def rank(items,terms, *, limit=5):
    ranked=[]
    seen=set()
    for pos,d in enumerate(items):
        body=d.get('text','')
        if not body or unsafe.search(body) or d.get('status','active')!='active':continue
        if d.get('expires') and str(d['expires'])<dt.date.today().isoformat():continue
        key=(d.get('document_id') or d.get('source'),d.get('version'),d.get('section'),body[:140])
        if key in seen:continue
        seen.add(key)
        hits=sum(t.lower() in body.lower() for t in terms if len(t)>2)
        ranked.append((hits,int(current(d)), -pos,d))
    return [d for *_,d in sorted(ranked,reverse=True)[:limit]]

def options(q):
    clean=public(q)
    if clinical_search.PRIVATE.search(clean) or web.BLOCK.search(clean) or web.cv.emergency(q) or unsafe.search(q):return []
    names=drugs(clean)
    key=web.concepts(clean)
    if web.GUIDE.search(clean):
        return [('guideline',*key[1:])] if key and key[0]=='research' else []
    if len(names)>2:return []
    sections=[s for pat,s in web.SECTIONS if re.search(pat,clean,re.I)]
    choices=[('label',n,s) for s in (sections or ['indications_and_usage']) for n in names]
    if not names:choices.extend(focused_keys(clean,key))
    if key and key not in choices:choices.append(key)
    if names and not sections and len(names)==1:choices.append(('label',names[0],'adverse_reactions'))
    if len(names)==1 and not sections:
        choices.extend([('label',names[0],s) for s in ('warnings','mechanism_of_action')])
    if os.getenv('BRAVE_SEARCH_KEY') and os.getenv('AI_LICENSED_HOSTS') and key and key[0]=='research':
        choices.insert(1,('official',*key[1:]))
    return list(dict.fromkeys(choices))[:5]

def requires(q,docs):
    if web.requested(q) or need.search(q) or year.search(q.translate(str.maketrans('۰۱۲۳۴۵۶۷۸۹','0123456789'))):return True
    if not docs:return True
    for facet in question_frame(q)['aspects']:
        if facet in ('latest','comparison'):return True
    if all(d.get('published') and not current(d) and not d.get('expires') for d in docs):return True
    text=' '.join(d.get('text','').lower() for d in docs)
    return any(n.lower() not in text for n in drugs(q)) or any(d.get('conflict') for d in docs)

def plan(api,q,keys,local):
    # No free text, session data or secret is exposed to the planning model.
    baseline=list(range(min(3,len(keys))))
    if len(keys)<2 or all(k[0]=='research' for k in keys) or not os.getenv('AI_KEY') or not os.getenv('AI_MODEL'):
        return baseline,'policy'
    token=stage.set('planner')
    try:
        prompt=[dict(role='system',content='Select up to three distinct tool indices for this public medical intent. Prefer official labels for drug facts, systematic reviews for research. Return JSON {"intent":"compare|research|explain","calls":[0,1]} only.'),
                dict(role='user',content=json.dumps(dict(intent=intent15.classify(q),request=question_frame(q),tools=keys,local_sections=[d.get('section') for d in local[:3]])))]
        obj=json.loads(api.model_completion(prompt,1024))
        calls=obj['calls']
        if obj['intent'] not in ('compare','research','explain') or not isinstance(calls,list) or not 1<=len(calls)<=3 or not all(type(i)==int and 0<=i<len(keys) for i in calls):raise ValueError()
        mandatory=baseline[:len(drugs(q))] if len(drugs(q))>1 else [0]
        if web.requested(q) and 'research' in [k[0] for k in keys]:
            mandatory.append(next(i for i,k in enumerate(keys) if k[0]=='research'))
        return list(dict.fromkeys(mandatory+calls))[:3],obj['intent']
    except (api.Error,TypeError,ValueError,KeyError,OSError):
        return baseline,'invalid_or_unavailable'
    finally:stage.reset(token)

def execute(key):
    start=time.monotonic()
    docs=[]
    try:
        if key[0]=='official':
            docs=web.official(key)
        elif key[0]=='guideline' and len(key)==2 and key[1] in web.NICE:
            code=web.NICE[key[1]]
            url,meta,_=verification.fetch('https://www.nice.org.uk/guidance/'+code)
            if '/'+code not in url.lower() or re.search('withdrawn|replaced|not found',meta.get('title',''),re.I):raise ValueError()
            docs=[dict(document_id=code,source=meta.get('title','NICE')+' | '+url,section='directory',text='',
                       published=meta.get('published'),version=meta.get('updated'))]
        else:
            with web.lock:expires,docs=web.cache.get(key,(0,[]))
            if expires<time.monotonic():
                docs=web.search(key)
                if docs:
                    with web.lock:
                        if len(web.cache)>=256:web.cache.pop(next(iter(web.cache)))
                        web.cache[key]=(time.monotonic()+21600,docs)
        state='ok' if docs else 'empty'
    except urllib.error.HTTPError as e:state='empty' if key[0]=='label' and e.code==404 else 'http_'+str(e.code)
    except TimeoutError:state='timeout'
    except (OSError,ValueError,TypeError,KeyError,AttributeError,verification.http.client.HTTPException):state='unavailable'
    if state!='ok':docs=[]
    return dict(tool=key[0],args=list(key[1:]),status=state,ms=int((time.monotonic()-start)*1000),documents=len(docs)),docs

def collect(api,q,local):
    if api.cardiac27.enabled():
        return dict(trace=dict(calls=[],reason="disabled"),docs=[],query="")
    import google25
    if not google25.enabled():
        return scientific(api,q,local)
    result=google25.collect(api,q)
    status=result['trace']['calls'][0]['status']
    if result['docs'] or status in ('account','global','pending','repeat','provider','no_safe_query'):
        return result
    # Keep the clinical fallback independent of the model's ability to supply URL annotations.
    if options(q):
        alternate=scientific(api,q,local,skip_native=True)
        if alternate['docs']:
            alternate['trace']['calls'][:0]=result['trace']['calls']
            return alternate
        result['trace']['calls'].extend(alternate['trace']['calls'])
    return result


def scientific(api,q,local,skip_native=False):
    import native24
    native=native24.collect(api,q) if not skip_native and native24.enabled() else None
    if native and (native['docs'] or native['trace']['calls'][0]['status'] in ('global','account','provider','pending','repeat')):
        return native
    keys=options(q)
    trace=dict(calls=[],planner='policy',date=dt.date.today().isoformat())
    if native:trace['calls'].extend(native['trace']['calls'])
    if not keys or os.getenv('AI_WEB_SEARCH','1')!='1':
        trace['reason']='disabled' if os.getenv('AI_WEB_SEARCH','1')!='1' else 'no_safe_query'
        return dict(trace=trace,docs=[],query='')
    calls,trace['planner']=(list(range(min(3,len(keys)))),'fallback') if native or skip_native else plan(api,q,keys,local)
    docs=[]
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        for record,rows in pool.map(execute,[keys[i] for i in calls]):
            trace['calls'].append(record)
            for d in rows:
                docs.append(dict(d,source=d['source']+' | بررسی آنلاین '+trace['date']))
    query=' ; '.join(' '.join(keys[i]) for i in calls)
    return dict(trace=trace,query=query,docs=docs)

def limitation(result):
    trace=result['trace']
    if trace.get('planner')=='google_search':
        if result['docs']:return 'در صفحه‌های بررسی‌شده پاسخ کافی به این پرسش پیدا نشد.'
        return {'empty':'گوگل نتیجهٔ پزشکی قابل استفاده‌ای برنگرداند.',
                'no_safe_query':'موضوع پزشکی را کوتاه و بدون اطلاعات شناسایی بنویسید.',
                'unreadable':'نتایج گوگل پیدا شدند، ولی متن مرتبط قابل خواندن نبود.',
                'global':'سهمیهٔ ماهانهٔ سامانه تمام شده است.','account':'سهمیهٔ حساب تمام شده است.',
                'provider':'اول‌ای‌آی درخواست را محدود کرده است.',
                'http_429':'سرویس جست‌وجو درخواست را محدود کرده است.',
                'http_403':'دسترسی جست‌وجوی گوگل در سرویس اول‌ای‌آی رد شد.',
                'repeat':'این درخواست به تازگی انجام شده است.'}.get(trace['calls'][0]['status'],'اتصال به سرویس جست‌وجو موفق نبود.')
    if trace.get('calls') and trace['calls'][0]['tool']=='deepseek_web_search':
        status=trace['calls'][0]['status']
        if result['docs']:return 'منابع بازیابی‌شده پاسخ کافی به این پرسش ندادند.'
        return {'global':'سهمیهٔ ماهانهٔ سامانه تمام شده است.','account':'سهمیهٔ حساب تمام شده است.',
                'provider':'اول‌ای‌آی درخواست را محدود کرده است.','repeat':'این جست‌وجو به‌تازگی انجام شده است.',
                'pending':'درخواست قبلی هنوز در حال پردازش است.'}.get(status,'از جست‌وجوی دیپ‌سیک منبع قابل بررسی دریافت نشد.')
    if trace.get('reason')=='disabled' :return 'جست‌وجوی آنلاین در تنظیمات سرور غیرفعال است.'
    if trace.get('reason'):return 'عبارت عمومی مطمئنی برای جست‌وجو پیدا نکردم. نام دقیق دارو یا بیماری را بدون اطلاعات شخصی می‌نویسید؟'
    if any(c['status'] not in ('ok','empty') for c in trace['calls']):return 'دسترسی به یک یا چند منبع آنلاین ناموفق بود. بررسی کامل نشد.'
    return 'در منابع بررسی‌شده شواهد کافی پیدا نشد.'

def selection(api,q,local,result):
    trace=result['trace']
    docs=result['docs']
    if not docs:return dict(answer=limitation(result),limited=True,research_trace=trace)
    d=docs[0]
    if trace.get('planner') in ('deepseek_web','google_search'):return result['query'],docs
    if d.get('section')=='directory':
        dates=('تاریخ انتشار '+d['published']+' ' if d.get('published') else '')+('و تاریخ بازبینی درج‌شده '+d['version'] if d.get('version') else '')
        return dict(answer='راهنمای '+d['document_id'].upper()+' در سایت NICE پیدا شد. '+dates+
                    '\nبرای توصیه‌های درمانی، متن رسمی را ببینید. مقایسهٔ متن نسخه‌های مختلف انجام نشده است.',
                    sources=[api.reference_label(d)],limited=True,research_trace=trace)
    remote_ids={d.get('document_id') for d in docs if d.get('document_id')}
    local=[d for d in local if current(d) and not any(doc_id in d['source'] for doc_id in remote_ids)]
    merged=rank(docs+local,result['query'].split())
    if not merged:return dict(answer=limitation(result),limited=True,research_trace=trace)
    return result['query'],merged[:4]

def focus(body,terms,limit=3600):
    """Select intact relevant sentences, retaining conclusions when available."""
    if len(body)<=limit:return body
    sentences=re.split(r'(?<=[.!?])\s+|\n+',body)
    scores=[]
    for i,line in enumerate(sentences):
        if not line.strip():continue
        score=sum(2 for term in terms if len(term)>2 and term.lower() in line.lower())
        if re.search(r'conclusion|limitations?|uncertain|insufficient',line,re.I):score+=2
        scores.append((score,-i))
    chosen={}
    for _,neg in sorted(scores,reverse=True):
        sentence=sentences[-neg]
        if len(sentence)<=limit:
            chosen[-neg]=sentence
            limit-=len(sentence)+3
    return ' … '.join(chosen[i] for i in sorted(chosen)) or body[:1100]

def simple_model():
    from urllib.parse import urlsplit
    base=os.getenv("AI_MODEL","")
    configured=os.getenv("AI_SIMPLE_MODEL")
    if configured:
        return configured
    if base=="deepseek-flash" and urlsplit(os.getenv("AI_URL","")).hostname=="api.avalai.ir":
        return "gpt-4.1-nano"
    return base


def display_config():
    base=os.getenv('AI_MODEL')
    return dict(model=base,planner=os.getenv('AI_PLANNER_MODEL') or base,
                research=os.getenv('AI_RESEARCH_MODEL') or base,
                simple=simple_model(),
                document=os.getenv('AI_DOCUMENT_MODEL') or base,
                direct=os.getenv('AI_ASSISTANT_DIRECT')=='1',
                web=os.getenv('AI_WEB_SEARCH','1')=='1',deepseek_web=__import__('native24').enabled(),
                key_present=bool(os.getenv('AI_KEY')),configured=bool(os.getenv('AI_URL')),
                embeddings=os.getenv('MED_EMBED_MODEL'),protocol='validated JSON tool plan')

if __name__=='__main__':
    print(json.dumps(display_config(),ensure_ascii=False))

# Translate facets, never interpolate arbitrary user text into remote queries.
FACETS = (
    (r'علت|دلایل|چرا|علل|سبب|cause|etiolog','risk factors'),
    (r'درمان|درمون|معالجه|بهبود|treat|therapy','treatment'),
    (r'پیشگیری|جلوگیری|prevent','prevention'),
    (r'نشانه|علائم|علایم|علامت|symptom','symptoms'),
    (r'تشخیص|diagnos','diagnosis'),
    (r'عوارض|عارضه|side effects','adverse effects'),
    (r'مکانیسم|مکانیزم|سازوکار|mechanism','mechanism'),
    (r'اثربخشی|موثر|تاثیر|تأثیر|efficacy','efficacy'),
    (r'رژیم|تغذیه|غذا|diet','diet'),
    (r'چیست|چیه|تعریف|what is','definition'),
    (r'مقایسه|تفاوت|فرق|compare','comparison'),
    (r'سالمند|elderly','older adults'),
    (r'طولانی مدت|بلندمدت|long term','long term'),
    (r'جدیدترین|آخرین|تازه ترین|latest','latest'),
    (r'جامع|کامل|مفصل|با جزئیات|تحلیل','detailed explanation'),
)
def question_frame(q):
    text=web.cv.fold(q)
    ordered=[]
    for pattern,facet in FACETS:
        m=re.search(pattern,text,re.I)
        if m:ordered.append((m.start(),facet))
    subjects=[]
    for word,label in list(web.TOPICS.items())+list(web.DRUGS.items())+[(n,n) for n in drugs(q)]:
        for term in (word,label):
            i=(' '+text+' ').find(' '+web.cv.fold(term)+' ')
            if i>=0:subjects.append((i,label))
    return dict(aspects=[v for _,v in sorted(ordered)],
                subjects=list(dict.fromkeys(v for _,v in sorted(subjects)))[:6])

def focused_keys(q,key):
    if not key or key[0]!='research':return []
    choices=[]
    for facet in question_frame(q)['aspects']:
        if facet in ('definition','latest','comparison','detailed explanation') or facet in key:continue
        choices.append((*key,facet))
    return choices[:2]
