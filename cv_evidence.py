"""Versioned educational evidence supplement. Not a prescribing database.
The files are an independent read-only layer; local reviewed records stay intact.
"""
import json
import re
import datetime
from pathlib import Path
from functools import lru_cache

ROOT = Path(__file__).parent
LABELS = json.loads((ROOT / "cv_labels.json").read_text())
SOURCES = dict(line.split() for line in (ROOT / "cv_sources.txt").read_text().splitlines())
TOPICS = [(key, names.split("؛"), text) for key,names,text in
          (line.split("|") for line in (ROOT / "cv_topics.txt").read_text().splitlines())]
VALID_UNTIL = datetime.date(2027,12,31)
MISSING = "فعلاً اطلاعات کافی در این مورد در منبع نیست؛ منبع در حال به‌روزرسانی است."
EXTRA = {
 "losartan":["لوزار","لوزارتان پتاسیم","لوزارتن","لوسارتان","cozaar"],
 "amlodipine":["املودیپین","آملودیپین بسيلات","نورواسک","نوروسک","norvasc"],
 "metoprolol":["متورال","متوپرولول سوکسینات","متوپرولول تارتارات","لوپرسور"],
 "bisoprolol":["بیسوپرولول","کونکور","کانکور"],"propranolol":["پرانول","ایندرال","پروپرانول"],
 "hydrochlorothiazide":["هیدروکلروتیازید","هیدروکلرتیازید","hctz"],
 "furosemide":["فوروسماید","فوروزماید","لازیکس","lasix"],"spironolactone":["آلداکتون","اسپیرونولکتون","aldactone"],
 "atorvastatin":["اتورواستاتین","لیپیتور","lipitor"],"rosuvastatin":["رزوواستاتین","کرستور","crestor"],
 "sacubitril":["entresto","انترستو","ساکوبیتریل والسارتان","sacubitril valsartan"],
 "nitroglycerin":["نیتروگلیسرین","نیترو گلیسیرین","نیترو گلیسرین","تی ان جی","tng","gtn"],
 "sildenafil":["ویاگرا","viagra","سیلدنافیل"],"tadalafil":["سیالیس","cialis"],
 "rivaroxaban":["زارلتو","xarelto"],"apixaban":["الیکوییس","الیکوئیس","eliquis"],
 "warfarin":["وارفارین","کومادین"],"aspirin":["آ اس آ","asa"],"ibuprofen":["بروفن","ادویل"],
 "potassium chloride":["مکمل پتاسیم","قرص پتاسیم","پتاسیم کلراید","کلرید پتاسیم","kcl"],
 "valsartan":["دیووان","والسارتن"],"enalapril":["انالاپریل","انالاپریل مالئات"],"captopril":["کاپتوپریل","کاپتوپریل زیر زبانی"],
 "empagliflozin":["جاردیانس","jardiance"],"dapagliflozin":["فورسیگا","farxiga"],
 "ezetimibe":["ازتیمیب"],"digoxin":["دیگوکسین","لانوکسین"],"rifampin":["ریفامپیسین","rifampicin"],
}
def active():
    return datetime.date.today() <= VALID_UNTIL

def source(n):
    return "openFDA | https://dailymed.nlm.nih.gov/dailymed/drugInfo.cfm?setid="+LABELS[n]["set_id"]

def group(*keys):
    return [n for n,d in LABELS.items() if d['class'] in keys]

def rules():
    def cross(left,right,ref,mechanism,outcome,management,level="review"):
        for a in left:
            for b in right:
                if a!=b:
                    yield dict(drugs=[a,b],mechanism=mechanism,outcome=outcome,management=management,
                               level=level,source="هشدار گروهی یا اختصاصی | "+source(ref),published=LABELS[ref]["published"])
    renal=group("ace","arb","arni")
    nsaid=["ibuprofen","naproxen","diclofenac"]
    kidney="پیش از مصرف همزمان، فهرست داروها را با داروساز بررسی کنید. ارزیابی فشار، پتاسیم و عملکرد کلیه ممکن است لازم باشد."
    bleed="خودسرانه داروی تجویزشده را قطع نکنید. مصرف همزمان باید بررسی شود. خونریزی شدید، استفراغ خونی یا مدفوع سیاه نیاز به ارزیابی فوری دارد."
    yield from cross(renal,nsaid,"losartan","داروهای ضدالتهاب غیراستروئیدی می‌توانند بر جریان خون کلیه اثر بگذارند.","احتمال کاهش اثر کنترل فشار و آسیب کلیه، به‌ویژه در کم‌آبی یا همراه مدر.",kidney)
    yield from cross(renal,["spironolactone","eplerenone","amiloride","triamterene","potassium chloride"],"spironolactone","کاهش دفع پتاسیم یا دریافت پتاسیم بیشتر.","خطر افزایش پتاسیم و اختلال ضربان به‌خصوص در نارسایی کلیه. بعضی از این ترکیب‌ها با پایش تجویز می‌شوند.",kidney)
    yield from cross(group("ace"),group("arb"),"losartan","مهار همزمان دو مسیر تنظیم فشار و کلیه.","خطر افت فشار، افزایش پتاسیم و آسیب کلیه. برای درمان معمول فشار توصیه نمی‌شود.",kidney)
    yield from cross(group("ace","arb"),["aliskiren"],"aliskiren","مهار مضاعف سامانه رنین و آنژیوتانسین.","این ترکیب در دیابت ممنوع است و می‌تواند باعث آسیب کلیه و افزایش پتاسیم شود.",kidney,"danger")
    yield from cross(group("ace"),["sacubitril"],"sacubitril","مهار همزمان ACE و نپریلیزین.","مصرف همزمان با ساکوبیتریل/والسارتان ممنوع است و خطر آنژیوادم دارد.","تغییر بین این دو نیازمند فاصله ایمنی زیر نظر پزشک است. در صورت تورم زبان یا گلو فوراً با اورژانس تماس بگیرید.","danger")
    yield from cross(group("arb"),["sacubitril"],"sacubitril","فرآورده ساکوبیتریل/والسارتان خودش حاوی یک ARB است.","همپوشانی دارویی و خطر افت فشار یا افزایش پتاسیم.",kidney)
    yield from cross(renal+group("thiazide","loop")+["spironolactone"],["lithium"],"lithium","تغییر دفع کلیوی لیتیوم.","احتمال مسمومیت با لیتیوم.","پزشک باید سطح لیتیوم و عملکرد کلیه را بررسی کند. لرزش شدید، گیجی یا عدم تعادل ارزیابی فوری می‌خواهد.")
    yield from cross(group("beta"),group("slow"),"verapamil","کاهش همزمان ضربان و هدایت الکتریکی قلب.","خطر کندی شدید نبض، افت فشار یا بلوک قلبی.","نیاز به بازبینی نبض و نوار قلب توسط پزشک دارد. در صورت غش یا تنگی نفس فوراً اورژانس را خبر کنید.")
    yield from cross(group("nitrate"),["sildenafil","tadalafil","vardenafil","avanafil","riociguat"],"nitroglycerin","تقویت گشادشدن عروق.","مصرف همزمان ممنوع است و می‌تواند افت فشار خطرناک ایجاد کند.","در صورت درد سینه یا غش با اورژانس تماس بگیرید و نام و زمان آخرین مصرف هر دو دارو را بگویید.","danger")
    yield from cross(["riociguat"],["sildenafil","tadalafil","vardenafil"],"riociguat","افزایش اثر گشادکننده عروق.","خطر افت شدید فشار. مصرف همزمان ممنوع است.","ترکیب را پیش از مصرف فوراً با پزشک بررسی کنید.","danger")
    yield from cross(["apixaban","rivaroxaban","dabigatran","edoxaban","enoxaparin","heparin","fondaparinux"],nsaid+["aspirin","clopidogrel","ticagrelor","prasugrel"],"apixaban","اثر همزمان بر انعقاد، پلاکت یا مخاط گوارش.","خطر خونریزی بیشتر می‌شود. در برخی موارد ترکیب عمداً با نظارت تجویز می‌شود.",bleed)
    yield from cross(["clopidogrel","ticagrelor","prasugrel"],nsaid,"clopidogrel","مهار پلاکت همراه با آسیب احتمالی مخاط گوارش.","احتمال خونریزی گوارشی.",bleed)
    yield from cross(["clopidogrel"],["omeprazole","esomeprazole"],"clopidogrel","مهار CYP2C19 می‌تواند فعال شدن کلوپیدوگرل را کاهش دهد.","کاهش اثر ضدپلاکتی.","از مصرف همزمان پرهیز می‌شود. برای انتخاب جایگزین با پزشک مشورت کنید و ضدپلاکت را خودسرانه قطع نکنید.")
    yield from cross(["warfarin"],["amiodarone","rifampin","clarithromycin"],"warfarin","تغییر متابولیسم وارفارین.","ریفامپین می‌تواند اثر ضدانعقادی را کم و آمیودارون یا کلاریترومایسین می‌توانند آن را زیاد کنند.","شروع یا قطع داروی همراه باید با پایش INR هماهنگ شود.")
    yield from cross(["digoxin"],["amiodarone","verapamil","clarithromycin"],"digoxin","افزایش مواجهه بدن با دیگوکسین.","احتمال مسمومیت شامل تهوع، اختلال دید و اختلال ضربان.","سطح دیگوکسین و عملکرد کلیه باید بازبینی شود. در صورت علائم ارزیابی فوری بگیرید.")
    yield from cross(["digoxin"],group("loop","thiazide"),"digoxin","مدر ممکن است پتاسیم یا منیزیم را کم کند.","حساسیت قلب به دیگوکسین و خطر آریتمی بیشتر می‌شود.","پایش الکترولیت‌ها، کلیه و علائم مسمومیت لازم است.")
    yield from cross(["simvastatin","lovastatin"],["clarithromycin","gemfibrozil","grapefruit juice"],"simvastatin","افزایش مواجهه با استاتین یا تشدید آسیب عضلانی.","احتمال درد و آسیب شدید عضله.","پیش از مصرف، داروساز باید ترکیب را بررسی کند. ضعف شدید یا ادرار تیره ارزیابی فوری می‌خواهد.")
    yield from cross(["simvastatin"],["amlodipine","diltiazem","verapamil","amiodarone"],"simvastatin","افزایش غلظت سیمواستاتین.","خطر آسیب عضلانی و نیاز به محدودیت دوز.","دوز مجاز را پزشک یا داروساز براساس داروی همراه بررسی کند.")
    yield from cross(["dofetilide"],["hydrochlorothiazide","trimethoprim","verapamil"],"dofetilide","افزایش اثر یا غلظت دوفتیلید.","خطر طولانی شدن QT و آریتمی جدی؛ ترکیب ممنوع است.","قبل از مصرف فوراً با پزشک تماس بگیرید. غش یا تپش شدید نیازمند اورژانس است.","danger")
    yield from cross(["spironolactone"],["trimethoprim","potassium chloride","amiloride","triamterene","eplerenone"],"spironolactone","کاهش دفع یا افزایش بار پتاسیم.","خطر افزایش شدید پتاسیم و آریتمی.",kidney)
    yield from cross(["apixaban","rivaroxaban"],["rifampin"],"apixaban","القای آنزیم‌ها و ناقل‌های دفع دارو.","کاهش اثر ضدانعقادی و افزایش خطر لخته.","پزشک باید درمان جایگزین را بررسی کند. دارو را خودسرانه تغییر ندهید.")

def fold(q):
    return ' '.join(re.sub(r'[^\w]+',' ',q.lower().translate(str.maketrans('يكآأإ','یکااا'))).replace('فشارخون','فشار خون').split())

def emergency(q):
    text=fold(q).translate(str.maketrans('۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩','01234567890123456789'))
    pregnant=bool(re.search('باردار|حاملگی|زایمان|پره اکلامپسی',text))
    red=re.search(r'درد (?:قفسه ?سینه|سینه|شدید پشت)|درد دارم.{0,8}سینه|سینه.{0,10}درد|تنگی نفس (?:شدید|ناگهانی)|نفس(?:م)? بالا نمی|افتادگی صورت|ضعف یک طرف|کج شدن صورت|اختلال تکلم|بیهوش|از هوش رفت|غش کردم|تورم زبان|تورم گلو|\bلب.{0,10}\bورم|استفراغ خونی|خونریزی شدید|مدفوع سیاه',text)
    pressure='فشار' in text or pregnant
    flag=pressure and re.search(r'تاری دید|درد بالای شکم|اختلال دید|سردرد شدید|گیجی|تنگی نفس|تشنج|بی حسی',text)
    if red or flag:
        return "اگر این نشانه‌ها اکنون وجود دارند، فوراً با اورژانس محل تماس بگیرید (در ایران ۱۱۵). منتظر پاسخ آنلاین یا اندازه‌گیری دوباره نمانید، خودتان رانندگی نکنید و خودسرانه داروی اضافه نخورید."
    if pressure:
        pair=re.search(r'(?<!\d)(\d{2,3})\s+(?:روی |به |بر )?(\d{1,3})(?!\d)',text)
        single=re.search(r'فشار(?:م|ش| خونم| خونش| خون)?\s*(?:برابر|شده|حدود)?\s*(\d{2,3})(?!\d|\s*(?:میلی|mg))', text)
        if pair and not re.search(r'روی|بر|به',pair[0]) and '/' not in q and not single:
            pair=None
        if pair or single:
            a,b=map(int,pair.groups()) if pair else (int(single[1]),0)
            if a<30:a*=10
            if b<25:b*=10
            if a>=(160 if pregnant else 180) or b>=(110 if pregnant else 120):
                if pregnant:return "این فشار در بارداری یا پس از زایمان نیاز به ارزیابی فوری دارد. همین حالا با اورژانس تماس بگیرید."
                return next(t for k,n,t in TOPICS if n[0]=='اورژانس فشار')+" در ایران شماره اورژانس ۱۱۵ است."
    return None

# Exact sections are kept locally; only small relevant passages go to the model.
INTENTS = (
 ("contraindications",r"منع مصرف|ممنوع|نباید مصرف|contraindicat","منع مصرف"),
 ("drug_interactions",r"تداخل|interaction|همزمان","تداخلات"),
 ("warnings_and_cautions",r"هشدار|احتیاط|پایش|مانیتور|ایمنی|فارماکو|کلیه|کبد|باردار|شیرده|خطر","هشدار و پایش"),
 ("adverse_reactions",r"عارض|عوارض|side effect|سرفه|\bورم|گیجی|سرگیجه|تهوع|خستگی|ادم|عضلانی|خونریزی","عوارض"),
 ("indications_and_usage",r"چیست|چیه|برای چی|کاربرد|چیکار|چکار|استفاده|واسه چی|به چه درد|مصرف می|درمان|به کار|indication","کاربرد"),
)
FOCUS={"سرفه":"cough","تورم":"edema","ورم":"edema","ادم":"edema","کلیه":"renal","کبد":"hepat","باردار":"pregnan","شیرده":"lactat","سرگیجه":"dizziness","عضلانی":"myopath","خونریزی":"bleeding","پتاسیم":"potassium","تهوع":"nausea","خستگی":"fatigue"}
CLASS_FA={
"ace":"مهارکننده ACE","arb":"مسدودکننده گیرنده آنژیوتانسین","ccb":"مسدودکننده کانال کلسیم","slow":"مسدودکننده کانال کلسیم کاهنده ضربان","beta":"بتابلوکر","thiazide":"مدر تیازیدی یا شبه‌تیازیدی","loop":"مدر لوپ","mra":"آنتاگونیست گیرنده مینرالوکورتیکوئید","k":"مدر نگهدارنده پتاسیم","alpha":"مسدودکننده آلفا","central":"کاهنده فشار با اثر مرکزی","vaso":"گشادکننده عروق","renin":"مهارکننده مستقیم رنین","arni":"ساکوبیتریل همراه والسارتان","sglt":"مهارکننده SGLT2","hf":"داروی قلبی","nitrate":"نیترات","angina":"ضدآنژین","statin":"استاتین","lipid":"کاهنده چربی","platelet":"ضدپلاکت","anticoag":"ضدانعقاد","rhythm":"درمان اختلال ریتم","acute":"درمان بیمارستانی","pah":"درمان تخصصی فشار شریان ریوی","other":"داروی همراه"}
def intent(text):
    return next(((key,label) for key,pattern,label in INTENTS if re.search(pattern,text)),(None,None))

def drug_evidence(n,q):
    d=LABELS[n]
    text=fold(q)
    key,kind=intent(text)
    if "کاربردش" in text:key,kind="indications_and_usage","کاربرد"
    if "عوارضش" in text:key,kind="adverse_reactions","عوارض"
    if not key:
        if len(text.split())>3 and not topic_evidence(q)[0]:return None,[]
        key,kind='indications_and_usage','کاربرد'
    focus=next(((word,needle) for word,needle in FOCUS.items() if re.search(r'\b'+re.escape(word),text)),None)
    if focus and key=='indications_and_usage':key,kind="warnings_and_cautions","هشدار"
    canonical=d['fa']+' '+kind+(' '+focus[0] if focus else '')
    topic,_=topic_evidence(q)
    if topic:
        canonical+=' '+topic
    if n=='aspirin' and key=='indications_and_usage':
        return canonical,[{'source':SOURCES['acs'],'text':'آسپرین در درمان بعضی سندرم‌های حاد کرونری نقش ضدپلاکتی دارد. مصرف پیشگیرانه برای همه مناسب نیست و خطر خونریزی باید بررسی شود.'}]
    result=[]
    keys=[key]
    if key in ('adverse_reactions','warnings_and_cautions'):
        keys+=['boxed_warning','warnings_and_cautions','adverse_reactions']
    for section in dict.fromkeys(keys):
        raw=d['sections'].get(section,'')
        if not raw:continue
        paragraphs=re.split(r'(?<=[.!?])\s+(?=[A-Z0-9])',raw)
        if focus:
            paragraphs=[v for v in paragraphs if focus[1] in v.lower()]
        sentences=[]
        for sentence in paragraphs:
            if len(sentence)>1450 or re.search(r'\d\s*(mg|mcg|μg|mL|grams?)\b',sentence,re.I):continue
            if len(' '.join(sentences+[sentence]))>1550:break
            sentences.append(sentence)
        passage=' '.join(sentences)
        if len(passage)<30:continue
        result.append(dict(text=f"{d['fa']} ({d['generic']})، {CLASS_FA[d['class']]} — {section}: {passage}",source=source(n),
                           document_id=d['set_id'],version=d['published'],published=d['published'],section=section))
    return canonical,result

def topic_evidence(q):
    text=' '+fold(q)+' '
    matches=[]
    for k,names,body in TOPICS:
        terms=[fold(n) for n in names if (' '+fold(n)+' ') in text]
        if terms:
            matches.append((max(terms,key=len),k,body))
    if not matches:return None,[]
    matches.sort(key=lambda m:len(m[0]),reverse=True)
    label=matches[0][0]
    # Avoid a generic hypertension match eclipsing a more specific topic.
    matches=[m for m in matches if m[0]==label or m[0] not in label]
    concepts=['علائم','علایم','عوارض','درمان','دارو','اورژانس','پایش','پیشگیری','تشخیص','علت','خطر','فارماکوویژیلانس','تفاوت']
    words=[w for w in concepts if w in text and w not in label]
    if label=='فشار خون بالا' and 'دارو' in words:words.append('درمان')
    if 'فشار' in text and any(w in words for w in ('درمان','دارو')) and label=='فشار خون بالا':
        matches.insert(0,next((n[0],k,t) for k,n,t in TOPICS if n[0]=='درمان فشار خون'))
    if any(k=='pv' for _,k,_ in matches) and 'فشار' in text:
        matches.extend((n[0],k,t) for k,n,t in TOPICS if n[0]=='پایش داروهای فشار')
    query=' '.join([m[0] for m in matches[:3]]+words)
    return query,[dict(text=t,source=SOURCES[k],document_id=k,version='cv-1') for _,k,t in matches[:4]]

def public_intent(question, name=None):
    """Reject unrecognized qualifiers instead of silently changing the question."""
    text=fold(question)
    if re.search(r'دوز|مقدار مصرف|چند تا|چندتا|چند میلی|چقدر بخور|قطع کنم|جایگزین|تجویز|چه قدر|ساعت|چه وقت|چه زمانی|\d', text):
        return False
    vocab=set(fold("""سلام لطفا ممنون میشه یه یک کمی بیشتر برام بگو توضیح بده بدی بدانم میخوام بدونم درباره مورد در موردش از برای واسه به با تا تو در و یا هم که این اون من رو را ایا اگر داره دارن دارد دارند هست هستند هستن است نیست می کنه کند میکنه میکند میشه شود می شود چی چیه چیست چیه چطور چگونه کدام چه چرا کدوم چه جوری چجوری چیزهایی هایی ها ی ش خوبه مفیده چیکار چکار کار استفاده کاربرد کاربردش مصرف میشه کاربردی قرص کپسول دارو داروی داروهای دارویی درمان درمانش بیماری بیماران بیمار قلبی عروقی قلب عارضه عوارض عوارضش جانبی شایع مهم خطرناک خطر خطرات علائم علایم علامت نشانه نشانه‌ها نشونه نشونه‌ها علامتی داره تشخیص علت علل پیشگیری کنترل فشار فشارم بالا بالاست خون اورژانس وضعیت اورژانسی موقع وقتی باید کرد کنم کنیم چیه پایش پایشش مانیتورینگ ایمنی هشدار هشدارها احتیاط منع ممنوع تداخل تداخلات تداخلش تداخلاتش غذایی داروهایی داروها کدوما کدامند همزمان عوارضی باعث ایجاد بشه میشود بده درد به چه میخوره میخورد تفاوت فرق side effects interaction interactions what is indication""").split())
    vocab.update(FOCUS)
    vocab.update("همون همان ان درمانش نشانه هاش علائمش غذا خوراکی موارد اصلی انواع مزمن رایج".split())
    vocab.update("هستن کدوماست داروهام چیا چیان بیشتره بشناسم توضیحاتی راجع بهم بدین چطوری میتونم بفهمم شایعترین ترین بدهید بگید کدامند علایمش علائمش داره نشون میده پیش میاد بوجود اطلاعات دارم".split())
    if name:
        for alias in [name,LABELS[name]['fa'],*EXTRA.get(name,[])]:
            vocab.update(fold(alias).split())
    for _,aliases,_ in TOPICS:
        for alias in aliases:
            if ' '+fold(alias)+' ' in ' '+text+' ':
                vocab.update(fold(alias).split())
    return set(text.split()) <= vocab
