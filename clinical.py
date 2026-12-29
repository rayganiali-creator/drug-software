"""Local pilot triage. Never forward patient narratives to an external model."""
import re
import symptoms26
import cv_evidence as cv
import interactions as ddi

NHS = 'https://www.nhs.uk/'
REF = {**cv.SOURCES, **{k:NHS+'conditions/'+v+'/' for k,v in {
    'allergy':'anaphylaxis','low':'low-blood-pressure-hypotension','pulse':'arrhythmia',
    'overdose':'poisoning','edema':'oedema','bleed':'vomiting-blood','seizure':'what-to-do-if-someone-has-a-seizure-fit'
}.items()}}
for drug in ('losartan','metoprolol','amlodipine'):
    REF['miss_'+drug]=NHS+'medicines/'+drug+'/how-and-when-to-take-'+drug+'/'
DANGER='اگر علائم اکنون وجود دارند یا تازه رخ داده‌اند، همین حالا با اورژانس محل تماس بگیرید (ایران ۱۱۵). منتظر پاسخ آنلاین نمانید و خودتان رانندگی نکنید.'
AVOID='دارو را خودسرانه کم، زیاد یا قطع نکنید.'
RED=[
 ('allergy',r'(?:تورم|\bورم|باد کردن).{0,10}(?:لب|زبان|گلو)|(?:\bلب|زبان|گلو).{0,13}(?:ورم|متورم|باد کرده)|گلویم بسته|تاول.{0,15}دهان'),
 ('stroke',r'افتادگی.{0,8}صورت|کج شدن صورت|اختلال.{0,6}(?:تکلم|گفتار)|ضعف.{0,8}(?:یک طرف|یک دست)|بی حسی ناگهانی|سردرد ناگهانی.{0,8}شدید'),
 ('bleed',r'خونریزی شدید|استفراغ خونی|مدفوع سیاه'),
 ('seizure',r'تشنج|هوشیاری.{0,5}کم|اختلال هوشیاری|بیهوش|از هوش رفت'),
 ('overdose',r'اوردوز|بیش از حد خوردم|اشتباهی.{0,10}(?:دو|۲|2|چند)|دوز اضافی خوردم|دو بار خوردم|دوبار خوردم|مشتی قرص'),
 ('mi',r'فشار (?:روی )?(?:قفسه )?سینه|سنگینی سینه|درد شدید و ناگهانی|تنگی نفس (?:شدید|ناگهانی)|نفس.{0,8}بالا نمی|مشکل تنفس|نمی تونم نفس|نمیتونم نفس|نمی توانم نفس|عرق سرد.{0,15}درد'),
]
def norm(q):
    return cv.fold(q.translate(str.maketrans('۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩','01234567890123456789')))

def reply(intent,level,reason,action,refs,missing='',avoid='',follow=''):
    sources=list(dict.fromkeys(REF.get(k,k) for k in refs))
    parts=[x for x in (action,avoid,follow,missing) if x]
    body='\n'.join(parts)
    return dict(answer=body,response_text=body,intent=intent,urgency_level=level,urgency_reason=reason,
                immediate_actions=[action] if action else [],avoid_actions=[avoid] if avoid else [],
                follow_up=follow,referral_recommendation=follow or (action if level in (1,2) else ''),
                sources=sources,missing_information=[missing] if missing else [],
                safety_flags=[intent] if level in (1,2) else [],evidence_quality='pilot' if sources else 'insufficient')

# Symptom reports in either word order, including Persian possessive clitics.
_SITE = r'(?:قلب|سینه|سین)(?: ?(?:ام|اش|م|ش))?'
_CHEST = re.compile(
    r'\b(?:درد|فشار|سنگینی) (?:شدید |ناگهانی )+(?:در |روی )?(?:قفسه )?سینه\b|'
    rf'\b{_SITE} (?:خیلی |شدید |بدجور |یه کم |یکم |الان )*'
    r'(?:درد(?:م)?(?! (?:نمی|ندار|نیست|نکرد))|تیر می ?کش[هد]|سنگین(?:ه| شده| است)|می ?سوز[هد]|گرفته)\b'
    rf'|\b(?:درد|سنگینی|فشار) (?:توی |در |روی )?{_SITE} (?:دارم|داره|داریم|دارند|دارم الان)\b'
    r'|\b(?:قلبم|سینم|سینه ام)درد\b'
    r'|\b(?:برای )?درد (?:قلب|(?:قفسه )?سینه) (?:چه پیشنهادی|چی پیشنهاد|چه کار کنم|چیکار کنم|چکار کنم|چی کار کنم|چه کنم|چی بخورم)\b'
    r'|\bmy (?:heart|chest) hurts\b'
)


def assess(q, prior=None, saved=()):
    t=norm(q)
    has=lambda pattern:re.search(pattern,t)
    names=ddi.mentioned(q)
    if symptoms26.emergency(q) or (prior and prior.get('intent')=='headache'
            and symptoms26.emergency('سردرد '+q) and not symptoms26.anchors(q)):
        return reply('headache_alarm',1,'سردرد همراه علامت هشدار',DANGER,[symptoms26.NHS])
    oxygen=has(r"(?:اشباع اکسیژن|اکسیژن خونم|اکسیژنم|spo2)(?: شده| روی| الان)? (\d{2,3})\b")
    if oxygen and 0<int(oxygen[1])<=92:
        return reply("hypoxia",1,"اشباع اکسیژن پایین",DANGER,["https://www.england.nhs.uk/coronavirus/wp-content/uploads/sites/52/2020/06/C0445-remote-monitoring-in-primary-care-jan-2021-v1.1.pdf"])
    if has('درد ناگهانی شدید پشت|درد پارگی در سینه|درد ناگهانی و شدید پشت|درد پاره کننده'):
        return reply("aorta",1,"درد ناگهانی شدید",DANGER,['aorta'])
    if has('کف صورتی|خلط کف الود|لبم کبود|کبود شدن لب|نفس نمی کشم|تنگی نفس همراه درد'):
        return reply("respiratory",1,"مشکل تنفسی",DANGER,['ahf','pe'])
    if _CHEST.search(t):
        return reply("chest_pain",1,"درد یا فشار در قفسه سینه",
                     DANGER+" درد تازه یا فشاری، درد منتشر به بازو، فک یا پشت، تنگی نفس، "
                     "تعریق سرد یا تهوع می‌تواند نشانهٔ مشکل جدی باشد. علت درد از راه چت مشخص نمی‌شود.",
                     ["مرجع جامع بیماری‌ها و فارماکوتراپی قلب و عروق، فصل ۱۶، تریاژ درد قفسهٔ سینه",
                      "https://www.nhs.uk/conditions/chest-pain/"],
                     follow="اگر درد کاملاً برطرف شده و تازه رخ نداده، برای ارزیابی پزشکی سریع اقدام کنید.")
    for key,pattern in RED:
        if has(pattern):
            return reply(key,1,'علامت خطر احتمالی',DANGER,[key],avoid='دوز اضافه نخورید.')
    dizzy=has('سرگیجه|گیج می|سیاهی چشم|ضعف شدید|حس غش|نزدیک غش')
    swollen=has(r'\bورم|متورم|ادم پا')
    pulse=has(r'(?:نبض|ضربان)(?: قلب)?(?:م|ش| من)?(?: الان| شده| روی| حدود| بعد از [^ ]+| به| رسیده به)* (\d{2,3})\b')
    rate=int(pulse[1]) if pulse else None
    if (swollen or pulse or has('تپش قلب')) and (has('تنگی نفس|نفس کم|غش|درد سینه') or (dizzy and (not pulse or rate<50 or rate>120) and not swollen)):
        return reply('unstable',1,'علامت قلبی همراه نشانه خطر',DANGER+' بسته دارو، نوع فرآورده، مقدار و زمان آخرین مصرف و فهرست داروهای همراه را به تیم اورژانس بگویید.',(['edema'] if swollen else ['pulse']),avoid=AVOID)
    alert=cv.emergency(q)
    if alert:
        preg=has('باردار|حاملگی|زایمان')
        severe=alert.startswith('فشار سیستولیک')
        return reply('pressure_alert' if severe else 'red_flag',2 if severe else 1,'هشدار بالینی',alert,
                     ['preg'] if preg else ['bp'] if severe else ['mi','bp'] if 'فشار' in t else ['mi'])
    if has(r'دوز.{0,10}(دو برابر|دوبرابر)|دو برابر.{0,10}بخورم|دوز اضافه بخورم'):
        return reply('dose_change',3,'تغییر مقدار مصرف','بدون بررسی دستور تجویز دوز را دو برابر نکنید. پیش از تغییر مقدار با پزشک یا داروساز تماس بگیرید. اگر مقدار اضافه مصرف شده همین حالا از اورژانس راهنمایی بگیرید.',['overdose'])
    if prior and prior.get('intent') in ('bp','pressure_alert') and has('تاری دید|اختلال دید|سردرد شدید|تنگی نفس|بی حسی|گیجی'):
        return reply('red_flag',1,'علامت هشدار در ادامه بحث فشار خون',DANGER,['bp'])
    if prior and not names and not has('داروی جدید|موضوع جدید') and (dizzy or swollen or pulse or has('هر دو|یک طرف|میلی گرم|نوبت بعد|دوز بعد|صبح|شب|تنگی نفس|^[0-9]+ روی')):
        names=prior.get('drugs',[])
        if prior.get('intent')=='edema':
            swollen=True
            if has('تنگی نفس'):return reply('unstable',1,'ورم و تنگی نفس',DANGER,['edema'])
    def out(*a,**kw):
        r=reply(*a,**kw)
        r['_state']={'drugs':names,'intent':r['intent']}
        return r
    if prior and names and prior.get('drugs')==names and prior.get('intent')=='drug_context' and has(r'\d+ میلی گرم') and not pulse and not dizzy and not swollen:
        strength=has(r'(\d+) میلی گرم')[1]
        if prior.get('strength') and prior['strength']!=strength:
            result=out('drug_context',None,'ابهام','دو قدرت متفاوت گفتید. کدام روی بسته نوشته شده؟',[])
            return result
        result=out('drug_context',None,'شرح حال','متوجه شدم. اکنون چه علامتی دارید؟',[])
        result['_state']['strength']=strength
        result['_state']['twice']=bool(has('صبح و شب'))
        return result
    if rate is None and has('ضربانم|ضربان قلبم|نبضم') and has('پایین|کند|کم شده|خیلی سریع|خیلی بالا'):
        if dizzy or has('غش|تنگی نفس|درد سینه'):
            return out('unstable',1,'تغییر ضربان همراه علائم',DANGER,['pulse'])
        return out('pulse',2,'تغییر ضربان','در حالت استراحت نبض و فشار را بررسی کنید. اگر سرگیجه، غش، درد سینه یا تنگی نفس دارید فوراً اورژانس را خبر کنید.',['pulse'],'نبض در دقیقه، نام و مقدار دارو و زمان آخرین مصرف چه بوده؟',AVOID,'برای ارزیابی فوری با مرکز درمانی تماس بگیرید.')
    if rate is not None and (rate<50 or rate>120):
        return out('pulse',2,'ضربان غیرمعمول','اگر ضربان در استراحت است همین حالا ارزیابی پزشکی بگیرید. با سرگیجه، غش، درد سینه یا تنگی نفس فوراً با ۱۱۵ تماس بگیرید.',['pulse'],('در استراحت اندازه گرفتید؟ نوع فرآورده و زمان آخرین مصرف '+cv.LABELS[names[0]]['fa']+' چه بوده؟' if len(names)==1 and names[0] in cv.LABELS else 'در استراحت اندازه گرفتید؟ دارو، نوع فرآورده، مقدار و زمان مصرف چه بوده؟'),AVOID)
    if has('فراموش|یادم رفت|جا انداختم|نخوردم|یادم رفته|دوز جا مانده') or (prior and prior.get('intent')=='missed' and has('میلی گرم|نوبت بعد|دوز بعد')):
        drug=names[0] if len(names)==1 else ''
        detail='برای تصمیم درباره نوبت جاافتاده، پیش از مصرف با داروساز تماس بگیرید.'
        refs=['miss_'+drug] if 'miss_'+drug in REF else []
        if drug=='losartan' and has('قرص') and not has('پلاس|ترکیبی|همراه|هیدروکلر') and has(r'\d+ میلی گرم') and has('نوبت بعد|دوز بعد'):
            detail='راهنمای قرص ساده لوزارتان می‌گوید نوبت بعدی را طبق برنامه معمول مصرف کنید. اگر فرآورده ترکیبی یا دستور متفاوت دارید با داروساز بررسی کنید.'
        return out('missed',3,'نوبت جاافتاده',detail,refs,('' if drug else 'نام دقیق دارو چیست؟ ')+('' if has('میلی گرم') else 'قدرت و شکل دارو چیست؟ ')+('' if has('نوبت بعد|دوز بعد') else 'زمان معمول و نوبت بعدی چه ساعتی است؟'),'خودسرانه دوز جبرانی یا دوبرابر مصرف نکنید.')
    if len(names)==1 and has('تداخل') and has('داروهای قلب|داروهای فشار'):
        return out('clarify_pair',None,'داروی همراه نامشخص','برای بررسی تداخل به نام دقیق داروی همراه نیاز است.',[], 'نام و مقدار هر داروی قلب یا فشار چیست؟')
    if has('ضد التهاب|ضدالتهاب|nsaid') and has('فشار') and has('چرا|چطور|چگونه'):
        return out('education',5,'پرسش آموزشی','بعضی مسکن‌های ضدالتهاب می‌توانند دفع نمک و آب از کلیه را کم کنند و اثر بعضی داروهای فشار را کاهش دهند. فشار در همه افراد یکسان تغییر نمی‌کند.',['https://www.nhs.uk/medicines/nsaids/',cv.source('ibuprofen'),cv.source('losartan')])
    bp=has(r'(?:فشار(?: خون)?(?:م|ش)?(?: الان| شده| حدود| روی| امروز)* |^)(\d{2,3})(?: روی | بر | به | )(\d{1,3})\b')
    if bp and ('فشار' in t or 'روی' in t or '/' in q):
        a,b=map(int,bp.groups())
        if a<30:a*=10
        if b<25:b*=10
        if a>=180 or b>=120:
            return out('pressure_alert',2,'فشار بسیار بالا',cv.emergency(f'فشار {a} روی {b}'),['bp'])
        if a<90 or b<60:
            return out('low',2 if dizzy else 3,'فشار پایین','بنشینید یا دراز بکشید و ناگهانی بلند نشوید. در صورت غش، گیجی شدید، تنگی نفس یا درد سینه فوراً با ۱۱۵ تماس بگیرید.',['low'],'چه علائمی دارید و چه داروهایی مصرف کردید؟',AVOID,'در صورت علامت همین حالا ارزیابی پزشکی بگیرید.')
    else:bp=None
    combined=sorted(set(names)|set(saved))
    nsaid=set(combined)&{'ibuprofen','diclofenac','naproxen'}
    renal=set(combined)&set(cv.group('ace','arb','arni'))
    if nsaid and renal and (saved or has('خور|مصرف|گرفتم|کمردرد|فشارم')):
        water=bool(set(combined)&set(cv.group('loop','thiazide','mra','k')))
        extra=' وجود مدر در ترکیب خطر کلیوی را بیشتر می‌کند.' if water else ' مدر هم مصرف می‌کنید؟'
        if swollen:extra+=' ورم پا ممکن است از احتباس مایع یا دارو باشد. اگر یک‌طرفه، گرم یا دردناک است ارزیابی فوری لازم است.'
        return out('renal_ddi',2 if swollen else 3,'خطر کلیوی','اگر تنگی نفس، درد سینه یا کاهش شدید ادرار دارید فوراً اورژانس را خبر کنید. این ترکیب می‌تواند فشار را بالا ببرد و خطر آسیب کلیه را بیشتر کند، اما آسیب قطعی نیست.'+extra,[cv.source('losartan'),cv.source('ibuprofen'),'edema'],'مقدار و مدت مصرف، آخرین فشار، سابقه بیماری کلیه و کم‌آبی را بگویید.',AVOID,'امروز و پیش از مصرف مجدد مسکن با پزشک یا داروساز برای بررسی فشار، کلیه و پتاسیم تماس بگیرید.')
    if saved and len(combined)>1 and not (dizzy or swollen or bp):
        matches=ddi.check(combined,ddi.starter_rules())['matches']
        if matches:
            return out('profile_ddi',3,'هشدار احتمالی','\n'.join(ddi.describe(dict(m,source=None)) for m in matches[:4]),[m['source'] for m in matches[:4]],avoid=AVOID,follow='فهرست کامل را با داروساز بررسی کنید. این بررسی محدود است.')
        return out('unknown',None,'پوشش ناکافی',cv.MISSING,[])
    # General mechanism questions do not imply the user currently has edema.
    educational = (names and has(r'چرا|مکانیسم|مکانیزم|چگونه|چطور|علت')
                   and has(r'باعث|ایجاد|عارضه|عوارض|ناشی|مکانیسم|مکانیزم')
                   and not has(r'دارم|داره|کرده|کردم|کرده ام|گرفتم|شدم|خوردم|می خورم|میخورم|پام|پایم|پاهام|پاهامون|پاهایم|مچم|پاش|مادرم|پدرم|درد|قرمز|گرم|یک طرف|یک پا|تنگی نفس|نفس کم|ناگهانی|شدید|امروز|الان'))
    if swollen and not educational and has('پام|پاها|پا |مچ|کرده|دارم|هر دو|یک طرف'):
        known='amlodipine' in names
        unilateral=has('یک طرف|یک پا|قرمز|گرم|دردناک')
        return out('edema',2 if unilateral else 3,'ورم جدید',('آملودیپین می‌تواند ورم پا ایجاد کند، ولی علت قطعی نیست. ' if known else '')+'ورم همراه تنگی نفس یا درد سینه نیازمند تماس فوری با اورژانس است. ورم یک‌طرفه، دردناک، قرمز یا گرم را فوری بررسی کنید.',['edema','pe']+(['amlodipine'] if known else []),('' if unilateral or has('هر دو') else 'یک پا یا هر دو؟ درد، گرمی یا قرمزی دارید؟ ')+'از چه زمانی شروع شد؟ تنگی نفس دارید؟ مقدار دارو و داروهای همراه چیست؟',AVOID,'امروز با پزشک تماس بگیرید.')
    if bp or has(r'فشارم.*(?:بالا|پایین نمی|زیاد)|فشار خونم.*بالا|قرص اضافه بخورم'):
        return out('bp',3,'فشار گزارش‌شده','اگر درد سینه، تنگی نفس، ضعف یک‌طرفه یا اختلال دید دارید همین حالا با ۱۱۵ تماس بگیرید. در غیر این صورت پنج دقیقه آرام بنشینید، بازو هم‌سطح قلب باشد و با بازوبند مناسب دو بار به فاصله یک دقیقه فشار را اندازه بگیرید.',['bp','https://www.nhs.uk/conditions/high-blood-pressure-hypertension/'],('' if bp else 'عدد دقیق فشار چقدر است؟ ')+'علائم هشدار دارید؟ نام و مقدار داروی فعلی چیست؟','قرص اضافه نخورید.','اگر فشار همچنان بالاست امروز با پزشک تماس بگیرید.')
    if has('کلیه|کبد|دیالیز') and names and has('دارم|بخور|مصرف کنم|دوز|مجاز'):
        return out('organ',3,'نیاز به بررسی عملکرد اندام','بدون بررسی عملکرد کلیه یا کبد نمی‌توان ایمنی یا دوز را تعیین کرد.',[cv.source(n) for n in names if n in cv.LABELS],'نام فرآورده، مقدار و آخرین آزمایش مرتبط چیست؟',AVOID,'پیش از مصرف با پزشک یا داروساز بررسی کنید.')
    if (dizzy and not has('چرا|علت|چیست|چیه|عوارض')) or has('حالم بد|حال بد|خارش گرفته|کهیر زدم|تهوع دارم|بدحال|حالم خوب نیست|سرم گیج'):
        return out('reaction',2 if dizzy else 3,'عارضه مشکوک و تأییدنشده',('برای جلوگیری از افتادن بنشینید و رانندگی نکنید. اگر امن است فشار و نبض را اندازه بگیرید. ' if dizzy else '')+'اگر تورم لب یا زبان، مشکل تنفس، غش یا درد سینه دارید فوراً با اورژانس تماس بگیرید.',['pv','allergy','low'],('' if names else 'نام دارو چیست؟ ')+'چه مقدار و چه زمانی مصرف کردید؟ علامت، شدت و زمان شروع آن چیست؟',AVOID,'اگر علامت ادامه دارد همین حالا با پزشک تماس بگیرید.')
    if has(r'بعد از|از وقتی') and has('خوردم|مصرف کردم|شروع کردم') and has('شدم|شده|دارم|گرفتم') and not has('چرا|علت|چطور'):
        return out('suspected_event',3,'عارضه گزارش‌شده','ارتباط زمانی به تنهایی علت را ثابت نمی‌کند. در صورت تنگی نفس، غش یا تورم لب و زبان فوراً با اورژانس تماس بگیرید.',['pv','allergy'],('' if names else 'نام دقیق دارو چیست؟ ')+'علامت چه زمانی شروع شد، چقدر شدید است و چه مقدار دارو مصرف کردید؟',AVOID,'برای بررسی عارضه با پزشک یا داروساز تماس بگیرید.')
    if len(names)==1 and re.fullmatch(r'(?:من )?(?:قرص )?[^ ]+ (?:را |رو )?(?:می خورم|میخورم|مصرف می کنم|مصرف میکنم)',t):
        return out('drug_context',None,'شرح حال','چه قدرتی و چند بار در روز مصرف می‌کنید؟',[])
    return None

def present(r):
    sources=r.get('sources',[])
    r.setdefault('intent','reference' if sources else 'other')
    r.update(response_text=r['answer'])
    for k,v in dict(urgency_level=None,urgency_reason='',immediate_actions=[],avoid_actions=[],
                    follow_up='',referral_recommendation='',missing_information=[],safety_flags=[],
                    evidence_quality='retrieved' if sources else 'insufficient').items():
        r.setdefault(k,v)
    citations=[]
    for src in sources:
        for url in re.findall(r'https?://[^ |\n]+',src) or ['']:
            label=next((x for x in cv.LABELS.values() if x['set_id'] in url),{})
            citations.append(dict(citation_id=len(citations)+1,document_id=label.get('set_id',url),
                source_name=label.get('generic',src),publisher=url.split('/')[2] if url else None,
                source_url=url or None,document_version=label.get('published'),publication_date=label.get('published'),
                section=src.split(' | ')[-1] if ' | ' in src and not src.split(' | ')[-1].startswith('http') else None,
                evidence_type='product_label' if label else 'reference'))
    r['citations']=citations
    return r

def localize(result,country):
    numbers={'IR':'۱۱۵','US':'۹۱۱','CA':'۹۱۱','GB':'۹۹۹','DE':'۱۱۲','FR':'۱۱۲','AU':'۰۰۰'}
    number=numbers.get(country.upper()) if isinstance(country,str) else None
    if not country and result.get('intent') == 'chest_pain':
        return result
    for key in ('answer','response_text','immediate_actions','avoid_actions','follow_up','referral_recommendation'):
        def replace(s):
            s=s.replace(' (ایران ۱۱۵)','').replace(' در ایران شماره اورژانس ۱۱۵ است.','')
            s=s.replace(' (در ایران ۱۱۵)','').replace('۱۱۵','اورژانس محل')
            if number and 'اورژانس' in s:
                s=re.sub(r'اورژانس(?: محل)?','اورژانس ('+number+')',s,count=1)
            return s
        if key in result:
            val=result[key]
            result[key]=[replace(x) for x in val] if isinstance(val,list) else replace(val)
