"""Google AI Overview via SerpApi. Never treat organic snippets as an overview."""
import datetime
import json
import os
import re
import time
import urllib.error
import urllib.parse
import urllib.request

import clinical_search
import engine16
import metering
import online14


def enabled():
    return bool(os.getenv('SERPAPI_KEY','').strip()) and os.getenv('AI_WEB_SEARCH','1')=='1'


def query(q):
    text=engine16.public(q)
    if (clinical_search.PRIVATE.search(text) or online14.BLOCK.search(text)
            or engine16.unsafe.search(text) or online14.cv.emergency(q)):
        return ''
    frame=engine16.question_frame(q)
    subjects=list(dict.fromkeys(frame['subjects']+engine16.drugs(q)))
    if not subjects:
        # Restrict free vocabulary to terms actually present in approved documents.
        kb=clinical_search.kb
        state=kb.index()
        _,terms=clinical_search.inventory(state['stamp'] if state else (),online14.cv.active())
        subjects=[t for t in kb.search_terms(text) if t in terms and len(t)>3
                  and t not in kb.PRIVATE_WORDS and t not in kb.WEAK_WORDS
                  and t not in clinical_search.FILLERS and t not in ('جستجو','سرچ','تحقیق','درباره')]
    if not subjects or len(subjects)>6:return ''
    facets=[f for f in frame['aspects'] if f!='detailed explanation']
    if online14.GUIDE.search(text):facets.append('guidelines')
    if re.search('کاربرد|برای چی|استفاده',text):facets.append('indications')
    if re.search('علت|چرا|سبب',text):facets.insert(0,'causes')
    if re.search('قبل از غذا|ناشتا|بعد از غذا',text):facets.append('before or after meals')
    return ' '.join(dict.fromkeys(subjects+facets))[:230]


def fetch(**params):
    params['api_key']=os.environ['SERPAPI_KEY'].strip()
    url='https://serpapi.com/search.json?'+urllib.parse.urlencode(params)
    with urllib.request.build_opener(online14.NoRedirect).open(url,timeout=18) as res:
        data=json.loads(res.read(3000000))
    if not isinstance(data,dict) or data.get('error'):raise ValueError()
    return data


def extract(block):
    lines=[]
    def visit(items,depth=0):
        if not isinstance(items,list) or depth>4:return
        for item in items[:40]:
            if not isinstance(item,dict):continue
            for field in ('title','snippet'):
                value=item.get(field)
                if isinstance(value,str) and value.strip():
                    lines.append(online14.clean(value))
            for field in ('list','text_blocks','items'):visit(item.get(field),depth+1)
    visit(block.get('text_blocks'))
    text='\n'.join(dict.fromkeys(lines))
    if len(text)<30 or engine16.unsafe.search(text):return ''
    return text[:5500]


def collect(api,q):
    term=query(q)
    date=datetime.date.today().isoformat()
    trace=dict(calls=[],planner='google_ai_overview',date=date)
    result=dict(trace=trace,docs=[],query=term)
    if not term:
        trace['reason']='no_safe_query'
        return result
    key=('overview23',term)
    with online14.lock:expiry,docs=online14.cache.get(key,(0,[]))
    if expiry>time.monotonic():
        trace['calls'].append(dict(tool='google_ai_overview',status='ok',cached=True,documents=1))
        result['docs']=docs
        return result
    record=dict(tool='google_ai_overview',status='unavailable',documents=0,requests=0)
    trace['calls'].append(record)
    start=time.monotonic()
    ticket=None
    receipt=None
    try:
        ticket=metering.reserve(api,dict(model='google-ai-overview',query=term))
        record['requests']=1
        data=fetch(engine='google',q=term,hl='en',gl='us',start=0)
        receipt={}
        block=data.get('ai_overview') or {}
        if not isinstance(block,dict):raise ValueError()
        token=block.get('page_token')
        if not block.get('text_blocks') and isinstance(token,str) and 0<len(token)<16000:
            record['requests']=2
            block=fetch(engine='google_ai_overview',page_token=token).get('ai_overview') or {}
        if not isinstance(block,dict):raise ValueError()
        text=extract(block)
        if not text:
            record['status']='empty'
            return result
        link='https://www.google.com/search?'+urllib.parse.urlencode(dict(q=term,hl='en',gl='us'))
        docs=[dict(text=text,source='Google AI Overview | '+date+' | '+link,
                   section='AI-generated overview',document_id=api.digest(term)[:16],version=api.digest(text)[:16])]
        with online14.lock:
            if len(online14.cache)>=256:online14.cache.pop(next(iter(online14.cache)))
            online14.cache[key]=(time.monotonic()+900,docs)
        result['docs']=docs
        record.update(status='ok',documents=1)
    except api.Error as exc:
        record['status']=getattr(exc,'reason','unavailable')
    except urllib.error.HTTPError as exc:
        record['status']='http_'+str(exc.code)
    except TimeoutError:
        record['status']='timeout'
    except (ValueError,OSError,TypeError,KeyError,engine16.verification.http.client.HTTPException):
        record['status']='unavailable'
    finally:
        if ticket:metering.finish(api,ticket,receipt)
        record['ms']=int(1000*(time.monotonic()-start))
    return result


def limitation(trace):
    status=trace['calls'][0]['status']
    return {
        'empty':'گوگل برای این جست‌وجو خلاصهٔ قابل استفاده‌ای نشان نداد.',
        'http_401':'کلید سرویس جست‌وجوی گوگل معتبر نیست.',
        'http_429':'سرویس جست‌وجوی گوگل درخواست را محدود کرده است.',
        'global':'سهمیهٔ ماهانهٔ سؤال‌های سامانه تمام شده است.',
        'account':'سهمیهٔ ماهانهٔ حساب تمام شده است.',
        'repeat':'این جست‌وجو به‌تازگی انجام شده است. کمی بعد دوباره امتحان کنید.',
        'timeout':'مهلت دریافت خلاصهٔ گوگل تمام شد.'
    }.get(status,'دریافت خلاصهٔ هوش مصنوعی گوگل ناموفق بود.')
