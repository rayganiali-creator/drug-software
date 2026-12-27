"""Reproducible, incremental CC BY review discovery. Review metadata before committing."""
import datetime,html,json,re,time,urllib.request,urllib.parse
from pathlib import Path
topics="""hypertension|فشار خون بالا
blood pressure measurement|اندازه گیری فشار خون
ambulatory blood pressure|پایش سرپایی فشار خون
home blood pressure|فشار خون خانگی
white coat hypertension|فشار خون روپوش سفید
masked hypertension|فشار خون پنهان
resistant hypertension|فشار خون مقاوم
secondary hypertension|فشار خون ثانویه
hypertensive emergency|اورژانس فشار خون
target organ damage|آسیب اندام هدف
blood pressure target|هدف فشار خون
coronary artery disease|بیماری عروق کرونر
chronic coronary syndrome|سندرم مزمن کرونری
acute coronary syndrome|سندرم حاد کرونری
STEMI|سکته قلبی با بالا رفتن قطعه اس تی
NSTEMI|سکته قلبی بدون بالا رفتن قطعه اس تی
heart failure|نارسایی قلب
preserved ejection fraction|نارسایی قلب با کسر جهشی حفظ شده
reduced ejection fraction|نارسایی قلب با کسر جهشی کاهش یافته
mildly reduced ejection fraction|نارسایی قلب با کسر جهشی کمی کاهش یافته
atrial fibrillation|فیبریلاسیون دهلیزی
ventricular arrhythmias|آریتمی بطنی
valvular heart disease|بیماری دریچه قلب
cardiomyopathy|کاردیومیوپاتی
pericarditis|پریکاردیت
peripheral artery disease|بیماری شریان محیطی
aortic aneurysm|آنوریسم آئورت
aortic dissection|دایسکشن آئورت
deep vein thrombosis|ترومبوز ورید عمقی
pulmonary embolism|آمبولی ریه
pulmonary hypertension|فشار خون ریوی
cardiac arrest|ایست قلبی
statins|استاتین ها
anticoagulants|داروهای ضد انعقاد
SGLT2 inhibitors|مهارکننده های SGLT2
beta blockers|بتابلوکرها
primary aldosteronism|آلدوسترونیسم اولیه"""
def fetch(topic,fa):
    query=f'TITLE:"{topic}" AND (TITLE:"systematic review" OR TITLE:"meta-analysis") AND FIRST_PDATE:[2022-01-01 TO 2026-10-01] AND OPEN_ACCESS:y'
    url='https://www.ebi.ac.uk/europepmc/webservices/rest/search?'+urllib.parse.urlencode(dict(query=query,format='json',resultType='core',pageSize=20))
    with urllib.request.urlopen(url,timeout=12) as res:
        data=json.load(res)
    for r in data['resultList']['result']:
        if r.get('license')!='cc by' or r.get('isOpenAccess')!='Y' or not all(r.get(k) for k in ('pmid','doi','title','authorString','firstPublicationDate','abstractText')):continue
        if re.search('protocol|retract|correction|erratum',r['title'],re.I):continue
        abstract=' '.join(html.unescape(re.sub('<[^>]+>',' ',r['abstractText'])).split())
        if len(abstract)<350:continue
        yield dict({k:r.get(k) for k in ('title','doi','pmid','pmcid','license','isOpenAccess','authorString','firstPublicationDate','journalTitle')},publisher=r.get('journalInfo',{}).get('journal',{}).get('title'),topic=topic.lower(),fa=fa,abstract=abstract,received=datetime.date.today().isoformat())
if __name__=='__main__':
    dest=Path('papers13.json')
    old=json.loads(Path('papers10.json').read_text())
    out=json.loads(dest.read_text()) if dest.exists() else {}
    for line in topics.splitlines():
        topic,fa=line.split('|')
        try:
            for doc in fetch({'blood pressure target':'blood pressure targets','white coat hypertension':'white-coat hypertension'}.get(topic,topic),fa):
                doc['topic']=topic.lower()
                if sum(d['topic']==topic.lower() for d in out.values())>=4:break
                if doc['doi'] not in old:out.setdefault(doc['doi'],doc)
            dest.write_text(json.dumps(out,ensure_ascii=False,indent=1))
            print(topic,len(out),flush=True)
        except Exception as e:print(topic,type(e).__name__,flush=True)
        time.sleep(.25)
