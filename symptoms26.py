"""Public anatomical anchors, kept separate from untrusted translation and search results."""
import re
import cv_evidence as cv

NHS='https://www.nhs.uk/conditions/headaches/'
SITES={'سر':'headache','بازو':'arm pain','شکم':'abdominal pain','معده':'stomach pain',
       'گوش':'earache','گلو':'sore throat','دندان':'toothache','دندون':'toothache',
       'کمر':'back pain','زانو':'knee pain','گردن':'neck pain','چشم':'eye pain',
       'پا':'leg pain','دست':'hand pain','شانه':'shoulder pain','شونه':'shoulder pain'}
STRICT={'headache':r'\bheadaches?\b|\bhead pain\b|سردرد|درد سر\b|سر درد',
        'arm pain':r'\barm pain\b|\bpain in (?:the |your )?arm\b|درد بازو|بازودرد'}
INTENSE=re.compile('خیلی|شدید|بدجور|وحشتناک|زیاد|بدترین|غیر قابل تحمل|طاقت فرسا')
REPORT=re.compile(r'دارم|داره|داریم|میکنه|می کنه|می کند|گرفتم|گرفته|میترکه|می ترکد|سرم\b|سر من\b|سردردم')

def anchors(q):
    text=cv.fold(q)
    result=[]
    for site,term in SITES.items():
        pattern=(rf'\b{site}(?:م|مونو|مون|ش|م هم| من| ام)?(?: (?:خیلی|شدید|بدجور|زیاد|الان|هم|داره|بدی|بد|یهو|یهویی|ناگهانی|ناگهان)){{0,4}} ?درد'
                 rf'|\bدرد (?:شدید |در |ناگهانی ){{0,2}}{site}(?:م|ش|مون)?\b')
        if re.search(pattern,text) and term not in result:result.append(term)
    if re.search(r'\bسرم (?:داره )?می ?ترک',text) and 'headache' not in result:result.append('headache')
    return result

def plain_pain(q):
    text=cv.fold(q)
    terms=anchors(text)
    if len(terms)!=1:return ''
    rest=re.sub(r'\b(?:میگم|می گم|من|خیلی|شدید|زیاد|داره|بدجور|الان|چرا|چی|کار|کنم|چیکار|درد|دارم|می ?کنه|می ?کند|دارم|دوباره|میکنم|واقعا|لطفا|سرچ|کن|بگو|می ?ترکه|گرفته|شدیدی|دردم|م|هم)\b',' ',text)
    rest=re.sub(r'\b(?:'+'|'.join(SITES)+r')(?:درد)?(?:م|ام)?\b',' ',rest)
    if rest.strip():return ''
    return ('severe ' if INTENSE.search(text) else '')+terms[0]+' causes warning signs what to do'

def emergency(q):
    t=cv.fold(q)
    if 'headache' not in anchors(t):return False
    return bool(re.search(r'ناگهانی|ناگهان|یهویی|یکدفعه|یهو|رعد اسا|بدترین|ضعف یک|بی حسی|کج شدن صورت|اختلال (?:دید|گفتار|تکلم|تعادل)|از دست دادن بینایی|سفتی گردن|گردنم سفت|گیجی|ضربه به سر|بعد از ضربه|نمی ?تونم حرف|تشنج|بیهوش',t))

def relevant(term,text):
    return all(not re.search(r'\b'+name+r'\b',term,re.I) or re.search(pattern,text,re.I)
               for name,pattern in STRICT.items())

def protect(q,result):
    t=cv.fold(q)
    if anchors(t)!=['headache'] or not REPORT.search(t):return result
    text=result.get('answer','')
    valid=(not result.get('limited') and result.get('sources') and
           re.search(STRICT['headache'],cv.fold(text)) and 'بازو' not in text)
    warning='اگر سردرد ناگهانی و بسیار شدید است یا همراه ضعف، اختلال دید یا گفتار، گیجی یا سفتی گردن است، همین حالا با اورژانس محل تماس بگیرید (در ایران ۱۱۵).'
    if INTENSE.search(t):warning+=' با توجه به شدت سردرد، امروز برای ارزیابی پزشکی اقدام کنید.'
    if not valid:
        result=dict(answer='',sources=[],limited=True,intent='headache',
                    research_trace=result.get('research_trace',{}))
        text='اگر علائم هشدار نداری، وعدهٔ غذایی را حذف نکن و مدتی از صفحه‌نمایش فاصله بگیر. این راهنمای عمومی از NHS است. پاسخ آنلاین قابل تأیید نبود.'
    result['answer']=warning+'\n'+text+'\nسردرد از چه زمانی شروع شد و ناگهانی بود یا تدریجی؟'
    result['sources']=list(dict.fromkeys([NHS]+result['sources']))
    result['_state']={'intent':'headache'}
    return result
