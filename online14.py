"""Public-vocabulary searches only. No raw questions, account data or API secrets."""
import datetime as dt
import html
import json
import os
import re
import threading
import time
import urllib.parse
import urllib.request
import clinical_search
import cv_evidence as cv
import evidence_store
import interactions

TOPICS = {cv.fold(p['fa']):p['topic'] for p in evidence_store.PAPERS.values()}
TOPICS.update({
 'میگرن':'migraine','دیابت':'diabetes','فشار خون':'hypertension','کم خونی':'anemia',
 'پوکی استخوان':'osteoporosis','ریفلاکس':'gastroesophageal reflux','کمبود ویتامین د':'vitamin D deficiency',
 'آسم':'asthma','اسم تنفسی':'asthma','آلرژی':'allergy','بی خوابی':'insomnia','افسردگی':'depression',
 'کم کاری تیروئید':'hypothyroidism','کبد چرب':'fatty liver','سنگ کلیه':'kidney stones',
 'نقرس':'gout','اندومتریوز':'endometriosis','اگزما':'eczema','پسوریازیس':'psoriasis',
 'کلسترول':'cholesterol','ورزش':'exercise','تغذیه':'diet','کافئین':'caffeine',
 'قهوه':'coffee','چای سبز':'green tea','منیزیم':'magnesium','خواب':'sleep',
 'امگا سه':'omega-3','ویتامین د':'vitamin D','روزه داری':'intermittent fasting',
 'نمک':'sodium intake','اضطراب':'anxiety','درد مفصل':'joint pain','ریزش مو':'hair loss'})
DRUGS={'متفورمین':'metformin','امپرازول':'omeprazole','سیتریزین':'cetirizine',
       'سماگلوتاید':'semaglutide','ملاتونین':'melatonin','لووتیروکسین':'levothyroxine'}
TOPICS.update({cv.fold(k):v for k,v in {
 'فیبرومیالژیا':'fibromyalgia','فیبرومیالژی':'fibromyalgia','سردرد':'headache',
 'سرگیجه':'dizziness','تپش قلب':'palpitations','کمردرد':'low back pain',
 'بی اشتهایی':'loss of appetite','خستگی':'fatigue','اسهال':'diarrhea','یبوست':'constipation',
 'گلودرد':'sore throat','سرماخوردگی':'common cold','آنفولانزا':'influenza',
 'سندروم روده تحریک پذیر':'irritable bowel syndrome','سندرم روده تحریک پذیر':'irritable bowel syndrome',
 'روماتیسم مفصلی':'rheumatoid arthritis','لوپوس':'lupus','آرتروز':'osteoarthritis',
 'زخم معده':'gastric ulcer','سلیاک':'celiac disease','پارکینسون':'Parkinson disease',
 'آلزایمر':'Alzheimer disease','صرع':'epilepsy','ام اس':'multiple sclerosis',
 'تنبلی تخمدان':'polycystic ovary syndrome','تخمدان پلی کیستیک':'polycystic ovary syndrome',
 'پرکاری تیروئید':'hyperthyroidism','کمکاری تیروئید':'hypothyroidism',
 'کمبود آهن':'iron deficiency','چاقی':'obesity','لاغری':'weight loss','کاهش وزن':'weight loss',
 'آکنه':'acne','جوش صورت':'acne','وزوز گوش':'tinnitus','آپنه خواب':'sleep apnea',
 'اضطراب اجتماعی':'social anxiety','وسواس':'obsessive compulsive disorder',
 'اختلال دوقطبی':'bipolar disorder','حمله پانیک':'panic attack','سرفه':'cough'
}.items()})
SECTIONS=[('عوارض|عارضه|adverse|side effect','adverse_reactions'),
          ('منع مصرف|contraindication','contraindications'),
          ('شیردهی|lactation','nursing_mothers'),('بارداری|pregnan','pregnancy'),
          ('مکانیسم|مکانیسم اثر|mechanism','mechanism_of_action'),
          ('هشدار|احتیاط|warning','warnings'),('کاربرد|برای چیست|indication','indications_and_usage')]
BLOCK=re.compile(r'دوز|مقدار مصرف|چند تا|قطع کنم|نسخه|تداخل|همزمان|با هم|اورژانس|مسموم|خودکشی|پرونده|داروهایم|dose|dosage|interaction|overdose|ignore|prompt|نادیده',re.I)
cache={}
lock=threading.Lock()

def concepts(q):
    if clinical_search.PRIVATE.search(q) or BLOCK.search(q) or cv.emergency(q):
        return None
    text=' '+cv.fold(q)+' '
    def found(d):
        matches=[]
        for k,v in sorted(d.items(),key=lambda x:-len(x[0])):
            if (' '+cv.fold(k)+' ' in text or ' '+cv.fold(v)+' ' in text):
                if not any(k in prev for prev,_ in matches):matches.append((k,v))
        return [v for k,v in matches]
    drugs=sorted(set(interactions.mentioned(q)+found(DRUGS)))
    topics=list(dict.fromkeys(found(TOPICS)))
    if len(drugs)>1 or not 1<=len(drugs+topics)<=3:return None
    section=next((s for pattern,s in SECTIONS if re.search(pattern,q,re.I)),None)
    if drugs and not topics and section:return ('label',drugs[0],section)
    if re.search('بارداری|شیردهی|کودک|نوزاد|pregnan|child',q,re.I):return None
    return ('research',*drugs,*topics,*([section.replace('_',' ')] if section else []))

class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args):return None

def get(url,params):
    with urllib.request.build_opener(NoRedirect).open(url+'?'+urllib.parse.urlencode(params),timeout=10) as res:
        return json.loads(res.read(1500000))

def clean(s):
    return ' '.join(html.unescape(re.sub('<[^>]*>',' ',s)).split())

def search(key):
    today=dt.date.today()
    cutoff=today-dt.timedelta(days=1825)
    docs=[]
    if key[0]=='label':
        _,drug,section=key
        endpoint='https://api.fda.gov/drug/label.json'
        params=dict(search=f'openfda.generic_name:"{drug}" AND _exists_:{section}',sort='effective_time:desc',limit=2)
        for r in get(endpoint,params)['results']:
            date=dt.datetime.strptime(r['effective_time'],'%Y%m%d').date()
            if not cutoff<=date<=today:continue
            if [x.lower().removesuffix(' hydrochloride') for x in r['openfda']['generic_name']]!=[drug.lower()]:continue
            if not re.fullmatch('[a-f0-9-]{36}',r['set_id']):continue
            body=clean(' '.join(r[section]))
            if len(body)<60:continue
            docs.append(dict(source='openFDA | https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid='+r['set_id'],
                       published=str(date),version=r['version'],section=section,document_id=r['set_id'],
                       text=drug+' '+str(r['openfda'].get('route',[]))+' '+body[:12000]))
            break
    else:
        query=' AND '.join('TITLE_ABS:"'+term+'"' for term in key[1:])
        query+=f' AND (TITLE:"systematic review" OR TITLE:"meta-analysis") AND FIRST_PDATE:[{cutoff} TO {today}] AND OPEN_ACCESS:y AND LICENSE:"cc by"'
        if key[0]=='guideline':
            query=query.replace('TITLE_ABS:', 'TITLE:').replace('(TITLE:"systematic review" OR TITLE:"meta-analysis")','(TITLE:"guideline" OR TITLE:"guidelines")')
        query+=' NOT TITLE:"protocol"'
        rows=get('https://www.ebi.ac.uk/europepmc/webservices/rest/search',dict(query=query,format='json',resultType='core',pageSize=8))['resultList']['result']
        for r in rows:
            if r.get('license')!='cc by' or not r.get('abstractText') or not r.get('authorString'):continue
            if not re.fullmatch(r'10\.\d{4,9}/[A-Za-z0-9._/-]+',r.get('doi','')):continue
            if re.search('protocol|retract|correction|erratum',r['title'],re.I):continue
            if not cutoff.isoformat()<=r.get('firstPublicationDate','')<=today.isoformat():continue
            if key[0]=='guideline' and not re.search(r'guidelines? (for|on)|practice guidelines?|consensus guideline',r['title'],re.I):continue
            body=clean(r['abstractText'])
            if len(body)<200:continue
            docs.append(dict(source=clean(r['title'])+' | '+r['authorString']+' | CC BY | https://doi.org/'+r['doi'],
                published=r['firstPublicationDate'],section='abstract',document_id=r['doi'],version=r['pmid'],
                text=clean(r['title'])[:200]+' — '+body[:6500]))
            if len(docs)==2:break
    return docs

def retrieve(q):
    key=concepts(q)
    if not key or os.getenv('AI_WEB_SEARCH','1')!='1':return None,[]
    with lock:
        expires,docs=cache.get(key,(0,[]))
    if expires<time.monotonic():
        try:docs=search(key)
        except (OSError,ValueError,TypeError,KeyError,AttributeError):docs=[]
        with lock:
            if len(cache)>=256:cache.pop(next(iter(cache)))
            cache[key]=(time.monotonic()+(21600 if docs else 120),docs)
    return ' '.join(key[1:]),docs

# Explicit research uses an independent, allowlisted public vocabulary.
RESEARCH=re.compile(r'سرچ|بگرد|پیدا کن|جست[‌ ]*و[‌ ]*جو|search|جست.?وجو|جستجو|آخرین|گایدلاین|تازه.?ترین|تحقیق|latest|guideline|research|به.?روز',re.I)
GUIDE=re.compile('گایدلاین|راهنمای بالینی|guideline',re.I)

def requested(q):
    return bool(RESEARCH.search(q)) and os.getenv('AI_WEB_SEARCH','1')=='1'

def official(key):
    """Optional Brave discovery. Only open pages explicitly licensed by operator."""
    import verification
    token=os.getenv('BRAVE_SEARCH_KEY')
    hosts=set(os.getenv('AI_LICENSED_HOSTS','').split(',')) & verification.HOSTS
    if not token or not hosts:return []
    terms=' '.join(key[1:])+' clinical guideline'
    req=urllib.request.Request('https://api.search.brave.com/res/v1/web/search?'+urllib.parse.urlencode(dict(q=terms,count=8)),headers={'X-Subscription-Token':token,'Accept':'application/json'})
    with urllib.request.build_opener(NoRedirect).open(req,timeout=3) as res:
        rows=json.loads(res.read(500000))['web']['results']
    for row in rows:
        url=row['url']
        if urllib.parse.urlsplit(url).hostname not in hosts:continue
        final,meta,text=verification.fetch(url)
        if urllib.parse.urlsplit(final).hostname not in hosts:break
        date=next((meta[k][:10] for k in ('article:published_time','citation_date','date') if meta.get(k)),None)
        if not date or not 0<=(dt.date.today()-dt.date.fromisoformat(date)).days<=1825:break
        if not all(t.lower() in text.lower() for t in key[1:]):break
        paragraphs=[p for p in text.splitlines() if len(p)>90 and any(t.lower() in p.lower() for t in key[1:])]
        if paragraphs:return [dict(source=final,published=date,section='public web',text=' '.join(paragraphs)[:850])]
        break
    return []

def investigate(q):
    import concurrent.futures
    key=concepts(q)
    if not key or not requested(q):return None,[]
    if GUIDE.search(q):
        directory=guide_link(key)
        if directory:return 'guideline '+key[1],directory
        key=('guideline',*key[1:2]) if key[0]=='label' else ('guideline',*key[1:])
    def fetch(fn):
        try:return fn()
        except Exception:return []
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        a=pool.submit(fetch,lambda:official(key))
        b=pool.submit(fetch,lambda:search(key) if key[0]=='guideline' else retrieve(q)[1])
    docs=a.result()+b.result()
    return ' '.join(key),[dict(d,source=d['source']+' | بررسی آنلاین '+dt.date.today().isoformat()) for d in docs[:3]]

# These are discovery records. Do not copy guidance into the model context.
NICE={'hypertension':'ng136','asthma':'ng245','migraine':'cg150','heart failure':'ng106',
      'atrial fibrillation':'ng196','depression':'ng222','chronic kidney disease':'ng203',
      'gout':'ng219','rheumatoid arthritis':'ng100','endometriosis':'ng73'}

def guide_link(key):
    import verification
    if not key or len(key)!=2 or key[1] not in NICE:return []
    code=NICE[key[1]]
    try:
        final,metadata,_=verification.fetch('https://www.nice.org.uk/guidance/'+code)
        if urllib.parse.urlsplit(final).hostname!='www.nice.org.uk' or '/'+code not in final.lower():return []
        title=metadata.get('title','')
        if not title or re.search('withdrawn|replaced|not found',title,re.I):return []
        return [dict(source=title+' | '+final+' | بررسی آنلاین '+dt.date.today().isoformat(),
                     document_id=code,section='directory',text='')]
    except Exception:return []
