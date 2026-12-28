"""Patient safety events and separate, revocable clinician delivery."""
from collections import Counter
from datetime import datetime, timedelta, timezone
import hashlib
import json
import os
from urllib.parse import quote

import interactions
import evidence_store
import knowledge
import metering
import permissions_api as acl

SCHEMA="""
CREATE TABLE IF NOT EXISTS safety_cache(
 patient TEXT PRIMARY KEY REFERENCES profiles(uid) ON DELETE CASCADE,
 fingerprint TEXT, assessment TEXT);
CREATE TABLE IF NOT EXISTS safety_consent(
 patient TEXT REFERENCES profiles(uid) ON DELETE CASCADE, peer TEXT REFERENCES users,
 PRIMARY KEY(patient,peer));
CREATE TABLE IF NOT EXISTS safety_alert(
 id INTEGER PRIMARY KEY AUTOINCREMENT,patient TEXT,peer TEXT,key TEXT,priority TEXT,
 text TEXT,state TEXT DEFAULT 'جدید',reply TEXT DEFAULT '',created INTEGER,updated INTEGER,
 FOREIGN KEY(patient,peer) REFERENCES safety_consent ON DELETE CASCADE, UNIQUE(patient,peer,key));
CREATE TABLE IF NOT EXISTS dose_event(
 id INTEGER PRIMARY KEY AUTOINCREMENT,patient TEXT REFERENCES profiles(uid) ON DELETE CASCADE,
 drug TEXT,due INTEGER,status TEXT,updated INTEGER, UNIQUE(patient,drug,due));
CREATE INDEX IF NOT EXISTS dose_due ON dose_event(patient,due);
CREATE TRIGGER IF NOT EXISTS safety_disconnect AFTER DELETE ON grants BEGIN
 DELETE FROM safety_consent WHERE patient=OLD.patient AND peer=OLD.peer;
END;
CREATE TRIGGER IF NOT EXISTS safety_block AFTER INSERT ON contact_blocks BEGIN
 DELETE FROM safety_consent WHERE (patient=NEW.actor AND peer=NEW.peer) OR (patient=NEW.peer AND peer=NEW.actor);
END;
CREATE TRIGGER IF NOT EXISTS safety_revoke AFTER UPDATE ON clinical_permissions
 WHEN NEW.scope='medications' AND NEW.status!='granted' BEGIN
 DELETE FROM safety_consent WHERE patient=NEW.patient AND peer=NEW.peer;
END;
CREATE TRIGGER IF NOT EXISTS safety_chart AFTER UPDATE ON chart_reviews
 WHEN NEW.status!='granted' OR instr(NEW.fields,'"medications"')=0 BEGIN
 DELETE FROM safety_consent WHERE patient=NEW.patient AND peer=NEW.peer;
END;
"""
TEHRAN=timezone(timedelta(hours=3,minutes=30))
OPEN=('موعد مصرف','تأیید نشده','بعداً')


def authorized(db,p,u):
    row=db.execute("""SELECT 1 FROM users a JOIN users b ON b.id=? JOIN grants g ON g.peer=b.id AND g.patient=a.id
        WHERE a.id=? AND a.enabled AND a.role='patient' AND b.enabled AND b.role IN ('physician','pharmacist')""",(u,p)).fetchone()
    return bool(row and 'medications' in acl.scopes(db,p,u))


def publish(db,p,key,priority,text,ts):
    for (u,) in db.execute("SELECT peer FROM safety_consent WHERE patient=?",(p,)).fetchall():
        if not authorized(db,p,u):
            db.execute("DELETE FROM safety_consent WHERE patient=? AND peer=?",(p,u))
            continue
        if db.execute("""INSERT OR IGNORE INTO safety_alert(patient,peer,key,priority,text,created,updated)
                         VALUES(?,?,?,?,?,?,?)""",(p,u,key,priority,text,ts,ts)).rowcount:
            acl.audit(db,p,u,'safety.sent',priority,ts)


def ingredient_name(m):
    # A user-entered generic supplements an unrecognized trade name only.
    generic=json.loads(m['details']).get('generic')
    if isinstance(generic,str) and interactions.ingredient(m['drug']) not in interactions.ALIASES and interactions.ingredient(generic) in interactions.ALIASES:
        return generic
    return m['drug']


def evaluate(db,p,profile,ts):
    drugs=[ingredient_name(m) for m in profile['medications']]
    rules=knowledge.lookup()+list(interactions.starter_rules())
    clinical_meds=[(m['drug'],{k:v for k,v in json.loads(m['details']).items() if k not in ('doseDays','doseMode','doseStart','doseInterval','reminder','muted','doseAlerts')}) for m in profile['medications']]
    scope=[p,'ddi-12',clinical_meds,profile.get('clinical'),profile.get('status'),rules]
    fingerprint=hashlib.sha256(json.dumps(scope,sort_keys=True).encode()).hexdigest()
    cached=db.execute("SELECT assessment FROM safety_cache WHERE patient=? AND fingerprint=?",(p,fingerprint)).fetchone()
    if cached:
        assessment=json.loads(cached[0])
    else:
        assessment=interactions.check(drugs,rules)
        db.execute("INSERT OR REPLACE INTO safety_cache VALUES(?,?,?)",(p,fingerprint,json.dumps(assessment,ensure_ascii=False)))
    matches=assessment['matches']
    findings=list(contextual(profile))
    seen=set()
    active_keys=set()
    for r in sorted(matches,key=lambda r:r['level']!='danger'):
        pair=' + '.join(sorted(r['drugs']))
        if pair in seen:
            continue
        seen.add(pair)
        detail=interactions.describe(r)
        findings.append(dict(title=pair,detail=detail))
        key=hashlib.sha256(detail.encode()).hexdigest()
        active_keys.add(key)
        publish(db,p,key,'اولویت بالا' if r['level']=='danger' else 'بررسی',detail,ts)
    for row in db.execute("SELECT id,key FROM safety_alert WHERE patient=? AND length(key)=64 AND key NOT LIKE 'miss:%'",(p,)).fetchall():
        if row['key'] not in active_keys:
            db.execute("UPDATE safety_alert SET state='پایان یافته',key='archived:'||id,updated=? WHERE id=?",(ts,row['id']))
    for flag in evidence_store.profile_flags(drugs):
        if 'هم‌گروه' in flag:
            findings.append(dict(title='هم‌پوشانی احتمالی',detail=flag))
    for name,n in Counter(map(interactions.ingredient,drugs)).items():
        if n>1:
            findings.append(dict(title='احتمال تکرار • '+name,detail='نام‌ها به یک مادهٔ مؤثره نگاشت شدند. مقدار و شکل دارو را با داروساز بررسی کنید.'))
    status=('اولویت بالا • بررسی سریع با متخصص' if any(r['level']=='danger' for r in matches)
            else 'نیاز به بررسی' if findings else 'شواهد ناکافی' if assessment['unknown']
            else 'کمتر از دو دارو برای مقایسه')
    known=set(interactions.INDEX.values())
    recognized={interactions.ingredient(d) for d in drugs}
    code=('alert' if matches else 'clear' if len(recognized)>=2 and recognized<=known
          and not findings else 'unknown')
    if code=='clear':
        status='بررسی محدود به تداخل‌های ثبت‌شده است'
    if assessment['unknown']:
        findings.append(dict(title='زوج‌های بدون شواهد کافی',detail='\n'.join(' + '.join(pair) for pair in assessment['unknown'][:50])))
    return dict(status=status,findings=findings[:50],interaction=code)


def minutes(d,date):
    if str(d.get('doseBegin',''))>date.isoformat():
        return []
    if d.get('doseAlerts') is False or (d.get('doseEnd') and str(d['doseEnd'])[:10]<date.isoformat()):
        return []
    if d.get('doseDays') and str(date.isoweekday()) not in d['doseDays']:
        return []
    if d.get('doseMode')=='interval':
        start,step=d.get('doseStart',0),d.get('doseInterval',0)
        if type(start)==type(step)==int and 0<=start<1440 and 1<=step<=24:
            return range(start,1440,60*step)
        return []
    return sorted({int(x) for x in d.get('reminder',[]) if str(x).isascii() and str(x).isdigit() and len(str(x))<=4 and int(x)<1440})


def tick(db,p,profile,ts,begin):
    today=datetime.fromtimestamp(ts,TEHRAN).replace(hour=0,minute=0,second=0,microsecond=0)
    try:
        delay=60*max(5,min(720,int(os.getenv('DOSE_GRACE_MINUTES','60'))))
    except ValueError:
        delay=3600
    active=set()
    db.execute("DELETE FROM dose_event WHERE patient=? AND due<?",(p,ts-30*86400))
    db.execute("DELETE FROM safety_alert WHERE patient=? AND updated<? AND state!='جدید'",(p,ts-30*86400))
    for m in profile['medications']:
        name=m['drug']
        d=json.loads(m['details'])
        if not isinstance(d.get('doseDays',[]),list) or not isinstance(d.get('reminder',[]),list):
            continue
        for day in (today-timedelta(days=1),today):
            date=day.date()
            logs=profile.get('journal',{}).get('local.doses.'+str(date),[])
            taken={x.split('\t')[0] for x in logs}
            for minute in minutes(d,date):
                if isinstance(d.get("muted"),list) and str(minute) in d["muted"]:
                    continue
                due=int(day.timestamp())+minute*60
                if due>ts:
                    continue
                active.add((name,due))
                if due>=begin-60:
                    db.execute("INSERT OR IGNORE INTO dose_event(patient,drug,due,status,updated) VALUES(?,?,?,?,?)",(p,name,due,OPEN[0],ts))
                if quote(name,safe="!'()*-._~")+':'+str(minute) in taken:
                    db.execute("UPDATE dose_event SET status='مصرف شد',updated=? WHERE patient=? AND drug=? AND due=? AND status IN (?,?,?)",(ts,p,name,due,*OPEN))
    for row in db.execute("SELECT * FROM dose_event WHERE patient=? AND status IN (?,?,?)",(p,*OPEN)).fetchall():
        if (row['drug'],row['due']) not in active:
            db.execute("UPDATE dose_event SET status='بسته' WHERE id=?",(row['id'],))
        elif row['status']!=OPEN[1] and ts>=(row['updated'] if row['status']==OPEN[2] else row['due'])+delay:
            db.execute("UPDATE dose_event SET status=?,updated=? WHERE id=?",(OPEN[1],ts,row['id']))


def process(db,p,ts):
    r=db.execute("SELECT data,updated FROM profiles WHERE uid=?",(p,)).fetchone()
    if not r or not r['data']:
        return {}
    profile=json.loads(r['data'])
    tick(db,p,profile,ts,r['updated'])
    return evaluate(db,p,profile,ts)


def reminders(db,uid,ts):
    notices=[]
    for r in db.execute("SELECT id,status FROM dose_event WHERE patient=? AND status IN (?,?) AND due>? ORDER BY due DESC LIMIT 10",(uid,*OPEN[:2],ts-86400)):
        notices.append(dict(name='مرکز ایمنی',id=uid,level='review',text=f"مرکز ایمنی • {r[1]} • #{r[0]}"))
    for r in db.execute("SELECT * FROM safety_alert WHERE (peer=? AND state='جدید') OR (patient=? AND reply!='' AND updated>?) ORDER BY updated DESC LIMIT 20",(uid,uid,ts-86400)):
        if authorized(db,r['patient'],r['peer']):
            notices.append(dict(name='مرکز ایمنی',id=uid,level='review',text=f"مرکز ایمنی • {r['state']} • #{r['id']}"))
    return notices


def handle(api,db,me,d):
    uid,role,ts=me['id'],me['role'],api.now()
    act=d.get('action','list')
    if act=='cap':
        if role!='admin':
            raise api.Error(403)
        if type(d.get('value'))!=int or not 0<=d['value']<=100000:
            raise api.Error(400)
        db.execute("UPDATE ai_policy SET cap=?",(d['value'],))
        acl.audit(db,uid,uid,'quota.set',str(d['value']),ts)
    elif act=='consent':
        peer=d.get('peer')
        if role!='patient' or type(d.get('allow'))!=bool or not isinstance(peer,str):
            raise api.Error(403)
        if d['allow']:
            if not authorized(db,uid,peer) or not db.execute("SELECT 1 FROM profiles WHERE uid=?",(uid,)).fetchone():
                raise api.Error(403)
            db.execute("INSERT OR IGNORE INTO safety_consent VALUES(?,?)",(uid,peer))
        else:
            db.execute("DELETE FROM safety_consent WHERE patient=? AND peer=?",(uid,peer))
        acl.audit(db,uid,peer,'safety.allow' if d['allow'] else 'safety.stop','medications',ts)
    elif act=='dose':
        if role!='patient' or type(d.get('id'))!=int or d.get('state') not in ('مصرف شد','مصرف نشد','بعداً'):
            raise api.Error(403)
        r=db.execute("SELECT * FROM dose_event WHERE patient=? AND id=?",(uid,d['id'])).fetchone()
        if not r or r['status'] not in OPEN or r['due']<ts-2*86400:
            raise api.Error(409)
        state=d['state']
        if state=='مصرف شد' and r['status'] in OPEN[1:]:
            state='مصرف با تأخیر'
        db.execute("UPDATE dose_event SET status=?,updated=? WHERE id=?",(state,ts,r['id']))
        acl.audit(db,uid,uid,'dose.update',str(r['id']),ts)
        if state=='مصرف نشد':
            count=db.execute("SELECT COUNT(*) FROM dose_event WHERE patient=? AND drug=? AND due>? AND status=?",(uid,r['drug'],ts-7*86400,state)).fetchone()[0]
            if count>=2:
                publish(db,uid,'miss:'+r['drug']+str(ts//86400),'پیگیری',r['drug']+' • حداقل دو نوبت عدم مصرف گزارش‌شده در هفت روز اخیر',ts)
    elif act=='respond':
        if type(d.get('id'))!=int or d.get('state') not in ('بررسی شد','رد شد','اطلاعات بیشتر','پاسخ'):
            raise api.Error(400)
        r=db.execute("SELECT patient FROM safety_alert WHERE peer=? AND id=? AND state!='پایان یافته'",(uid,d['id'])).fetchone()
        if not r or not authorized(db,r[0],uid):
            raise api.Error(403)
        db.execute("UPDATE safety_alert SET state=?,reply=?,updated=? WHERE id=?",(d['state'],api.clean(d.get('text'),400),ts,d['id']))
        acl.audit(db,uid,r[0],'safety.response',str(d['id']),ts)
    elif act!='list':
        raise api.Error(400)
    out=dict(quota=metering.quota(db,uid,ts),alerts=[],peers=[],doses=[])
    if role=='admin':
        out['usage']=metering.stats(db,ts)
    if role=='patient':
        out.update(process(db,uid,ts))
        for r in db.execute("SELECT u.id,u.name,u.role,c.peer FROM grants g JOIN users u ON g.peer=u.id LEFT JOIN safety_consent c ON c.patient=g.patient AND c.peer=g.peer WHERE g.patient=?",(uid,)):
            if authorized(db,uid,r[0]):
                out['peers'].append(dict(id=r[0],name=r[1]+' • '+r[2],allow=bool(r[3])))
        rows=db.execute("SELECT * FROM dose_event WHERE patient=? AND due>? AND status!='بسته' ORDER BY due DESC",(uid,ts-7*86400)).fetchall()
        counts=Counter(r['status'] for r in rows)
        if counts:
            out['summary']='۷ روز اخیر • '+'، '.join(f'{k} {v}' for k,v in counts.items())
        for r in rows[:40]:
            out['doses'].append(dict(id=r['id'],label=r['drug']+' '+datetime.fromtimestamp(r['due'],TEHRAN).strftime('%m/%d %H:%M'),status=r['status'],open=r['status'] in OPEN))
    for r in db.execute("""SELECT a.*,u.name FROM safety_alert a JOIN users u ON u.id=CASE WHEN a.patient=? THEN a.peer ELSE a.patient END
        WHERE patient=? OR peer=? ORDER BY updated DESC LIMIT 50""",(uid,uid,uid)):
        if authorized(db,r['patient'],r['peer']):
            item={k:r[k] for k in ('id','name','priority','text','state','reply')}
            item['text']=datetime.fromtimestamp(r['created'],TEHRAN).strftime('%Y-%m-%d %H:%M')+' • گزارش زمان ثبت؛ فهرست فعلی را دوباره بررسی کنید.\n'+item['text']
            if r['state']=='جدید' and ts-r['created']>86400:
                item['state']='بدون پاسخ • پیگیری مستقیم لازم است'
            out['alerts'].append(item)
            acl.audit(db,uid,r['patient'],'safety.view',str(r['id']),ts)
    return out


def contextual(profile):
    """Patient-only. Never put conditions or allergy information in medication-only alerts."""
    import re
    import cv_evidence as cv
    chart=profile.get('clinical',{})
    names={interactions.ingredient(ingredient_name(m)) for m in profile['medications']}
    for row in chart.get('Allergies',[]):
        name=interactions.ingredient(row['substance'])
        if name in names:
            yield dict(title='هم‌نامی با حساسیت ثبت‌شده • '+name,
                       detail='این تطابق بر اساس پروندهٔ خودتان است. پیش از مصرف بعدی فوراً با پزشک یا داروساز هماهنگ کنید. در صورت تورم زبان یا تنگی نفس فوراً اورژانس را خبر کنید.')
    if not cv.active():
        return
    renal=any(re.fullmatch(r'بیماری مزمن کلیه|نارسایی کلیه|ckd|chronic kidney disease|renal impairment',
                           row['name'].strip(),re.I) for row in chart.get('Conditions',[]))
    if renal and 'spironolactone' in names:
        yield dict(title='اسپیرونولاکتون و عملکرد کلیه',
                   detail='کاهش عملکرد کلیه احتمال بالا رفتن پتاسیم را افزایش می‌دهد. بررسی پتاسیم و عملکرد کلیه را با پزشک پیگیری کنید.\n'+cv.source('spironolactone'))
    if 'simvastatin' in names and 'amlodipine' in names:
        for m in profile['medications']:
            if interactions.ingredient(m['drug'])!='simvastatin':
                continue
            amount=json.loads(m['details']).get('doseAmount')
            match=re.fullmatch(r'(\d{1,4})\s*(?:mg|میلی گرم|میلی‌گرم|میلیگرم)',str(amount).strip(),re.I)
            if match and int(match[1])>20:
                yield dict(title='بررسی فوری مقدار سیمواستاتین همراه آملودیپین',
                           detail='اگر مقدار واردشده مقدار واقعی مصرف در یک نوبت باشد، از حد روزانهٔ برچسب برای این ترکیب بیشتر است. قدرت قرص و مقدار مصرف را پیش از نوبت بعد با متخصص بررسی کنید.\n'+cv.source('simvastatin'))
