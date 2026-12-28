"""CC BY review supplement, kept separate for rollback and review."""
from discover13 import fetch
import json,time
from pathlib import Path
topics="""hypertension|فشار خون بالا
myocardial infarction|سکته قلبی
hyperthyroidism|پرکاری تیروئید
epilepsy|صرع
anxiety|اضطراب
chronic obstructive pulmonary disease|بیماری انسدادی مزمن ریه
ulcerative colitis|کولیت اولسراتیو
kidney stones|سنگ کلیه
influenza|آنفلوانزا
psoriasis|پسوریازیس
osteoarthritis|آرتروز
iron deficiency|کمبود آهن
colorectal cancer|سرطان کولورکتال
childhood obesity|چاقی کودکان
frailty|شکنندگی سالمندان
cardiac arrest|ایست قلبی
medication reconciliation|تطبیق دارویی
pharmacodynamics|فارماکودینامیک
drug toxicity|سمیت دارویی
adverse drug reactions|واکنش های ناخواسته دارویی
drug interactions|تداخلات دارویی
medication errors|خطاهای دارویی
over the counter|داروهای بدون نسخه
drug induced liver injury|آسیب کبدی ناشی از دارو"""
if __name__=='__main__':
    dest=Path('papers16.json')
    old=set().union(*(json.loads(Path(f'papers{i}.json').read_text()) for i in [10,13,15]))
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
        time.sleep(.35)
