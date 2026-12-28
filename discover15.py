"""Incremental discovery, subject to human review before packaging."""
from discover13 import fetch
import json,time
from pathlib import Path
topics="""diabetes|دیابت
hypothyroidism|کم کاری تیروئید
migraine|میگرن
depression|افسردگی
asthma|آسم
gastroesophageal reflux|ریفلاکس
chronic kidney disease|بیماری مزمن کلیه
pneumonia|پنومونی
eczema|اگزما
rheumatoid arthritis|آرتریت روماتوئید
anemia|کم خونی
breast cancer|سرطان پستان
pediatrics|اطفال
older adults|سالمندان
endometriosis|اندومتریوز
emergency medicine|طب اورژانس
clinical pharmacy|داروسازی بالینی
pharmacokinetics|فارماکوکینتیک
poisoning|مسمومیت
pharmacovigilance|فارماکوویژیلانس
drug interactions|تداخلات دارویی
medication safety|ایمنی دارو
clinical practice guidelines|راهنمای بالینی
self medication|خوددرمانی
osteoporosis|پوکی استخوان
insomnia|بی خوابی
gout|نقرس
fatty liver|کبد چرب"""
if __name__=='__main__':
    dest=Path('papers15.json')
    old=set().union(*(json.loads(Path(f'papers{i}.json').read_text()) for i in [10,13]))
    out=json.loads(dest.read_text()) if dest.exists() else {}
    for pair in topics.splitlines():
        topic,fa=pair.split('|')
        try:
            for d in fetch(topic,fa):
                if sum(p['topic']==topic for p in out.values())>=3:break
                if d['doi'] not in old:out.setdefault(d['doi'],d)
            dest.write_text(json.dumps(out,ensure_ascii=False,indent=1))
            print(topic,len(out),flush=True)
        except Exception as e:print(topic,type(e).__name__,flush=True)
        time.sleep(.4)
