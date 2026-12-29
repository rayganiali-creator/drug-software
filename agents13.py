"""Read-only clinical plans. SQLite leases fence stale workers and late results."""
import base64, json, re, secrets, time
import clinical, clinical_search, verification, metering, safety, permissions_api

SCHEMA="""
CREATE TABLE IF NOT EXISTS agent_jobs(
 id TEXT PRIMARY KEY, uid TEXT, session TEXT, nonce TEXT, question TEXT,
 plan TEXT, outputs TEXT DEFAULT '[]', status TEXT DEFAULT 'pending',
 created INTEGER, updated INTEGER, lease TEXT, attempts INTEGER DEFAULT 0,
 error TEXT, result TEXT, UNIQUE(uid,nonce));
CREATE INDEX IF NOT EXISTS agent_queue ON agent_jobs(status,updated);
"""
def view(r):
    plan=json.loads(r['plan'])
    done=len(json.loads(r['outputs']))
    phases={'triage':'بررسی علائم هشدار','medications':'بررسی داروها','retrieve':'بازیابی منابع','clinical':'آماده‌سازی پاسخ','verify':'بررسی محتوا','web':'جست‌وجو در وب'}
    phase=phases.get(plan[done][0],'') if done<len(plan) else ''
    return dict(id=r['id'],phase=phase,status=r['status'],progress=f"{done} / {len(plan)}",
                steps=[p[0] for p in plan],error=r['error'],**json.loads(r['result'] or '{}'))

def route(api,route,me,session,data):
    uid=me['id']
    if route=='agent_start':
        api.limit('plans:'+uid,15,60)
        nonce=api.clean(data.get('nonce'),80)
        q=api.clean(data.get('question'),3000)
        check=data.get('verify') is True or q.lower().startswith(('https://','http://'))
        if data.get('pdf') is not None:
            try:
                raw=base64.b64decode(data['pdf'],validate=True)
                if not check or not raw.startswith(b'%PDF-') or len(raw)>1200000:raise ValueError()
                q=verification.read_pdf(raw)[1][:3000]
            except (TypeError,ValueError):
                raise api.Error(400)
        plan=[['triage',q]]
        if check:
            plan=[['verify',q]]
        else:
            if data.get('use_medications') is True:
                if me['role']!='patient':raise api.Error(403)
                plan.append(['medications',q])
            parts=[p.strip() for p in re.split(r'[؟?؛\n]+|\s+(?:سپس|و بعد|همچنین)\s+',q) if p.strip()]
            if not 1<=len(parts)<=4:raise api.Error(400)
            merged=[]
            for p in parts:
                if merged and re.fullmatch(r'(?:مکانیسمش|مکانیزمش|سازوکارش|علتش|دلیلش) (?:چیه|چیست|رو توضیح بده)',p):
                    merged[-1]+='؟ '+p
                else:
                    merged.append(p)
            for p in merged:
                plan.append(['retrieve',p])
                if not api.cardiac27.enabled() and (api.google25.enabled() or api.online14.requested(p) or (not api.native24.enabled() and api.engine16.need.search(p))):plan.append(['web',p])
                plan.append(['clinical',p])
    with api.transaction() as db:
        if not active(db,session,uid,api.now()):raise api.Error(401)
        if route=='agent_start':
            api.conversations15.require(api,db,uid,data.get('chat',''))
            if not check and not data.get('use_medications'):
                # Resolve within the same chat and then within the current multipart request.
                row=api.intent15.recall(db,uid,data.get('chat',''),None,session,api.now(),q)
                anchor=row['question'] if row else ''
                for step in plan:
                    if step[0]=='retrieve':
                        original=step[1]
                        resolved,uncertain=api.intent15.resolve(original,anchor,{})
                        if uncertain:
                            resolved=original
                        anchor=resolved
                    if step[0] in ('retrieve','web','clinical'):
                        step[1]=resolved
            db.execute('INSERT OR IGNORE INTO agent_jobs(id,uid,session,nonce,question,plan,created,updated,chat) VALUES(?,?,?,?,?,?,?,?,?)',
                       (secrets.token_hex(16),uid,session,nonce,'بررسی سند PDF' if 'pdf' in data else q,json.dumps(plan),api.now(),api.now(),data.get("chat","")))
            r=db.execute('SELECT * FROM agent_jobs WHERE uid=? AND session=? AND nonce=?',(uid,session,nonce)).fetchone()
        else:
            key=api.clean(data.get('id'),40)
            if route=='agent_cancel':
                permissions_api.audit(db,uid,uid,'agent.cancel_request','self',api.now())
                db.execute("UPDATE agent_jobs SET status='cancelled',updated=?,lease=NULL WHERE uid=? AND session=? AND id=? AND status IN ('pending','running')",(api.now(),uid,session,key))
            r=db.execute('SELECT * FROM agent_jobs WHERE id=? AND uid=? AND session=?',(key,uid,session)).fetchone()
        if not r or route=='agent_start' and r['chat']!=data.get('chat',''):raise api.Error(404)
        info=view(r)
        info['usage']=dict(db.execute('''SELECT count(*) calls, sum(input) input_tokens, sum(output) output_tokens,
             CASE WHEN count(cost)=count(*) THEN coalesce(sum(cost),0) END toman
             FROM ai_meter WHERE uid=? AND job_id=?''',(uid,r['id'])).fetchone())
        return info

def active(db,session,uid,now):
    return db.execute('SELECT role FROM users JOIN sessions ON users.id=sessions.uid WHERE hash=? AND uid=? AND enabled=1 AND expires>?',(session,uid,now)).fetchone()

def execute(api,r,role,tool,q,prior):
    if tool=='triage':
        a=clinical.assess(q)
        if a and a.get('urgency_level') in (1,2):return a
        return {}
    if tool=='verify':
        if api.cardiac27.enabled():return dict(answer='بررسی آنلاین در حالت منابع قلبی غیرفعال است.',limited=True)
        answer=verification.verify(api,q)
        return dict(answer=answer,limited=answer==verification.MISSING or verification.UNSURE in answer or answer.startswith('فقط متن عمومی'))
    if tool=='medications':
        with api.transaction() as db:
            if role!='patient' or not active(db,r['session'],r['uid'],api.now()):raise PermissionError()
            p=db.execute('SELECT data FROM profiles WHERE uid=?',(r['uid'],)).fetchone()
            if not p or not p[0]:return dict(answer='پروندهٔ دارویی همگام نشده است.')
            permissions_api.audit(db,r['uid'],r['uid'],'agent.medications','one_question',api.now())
            a=safety.evaluate(db,r['uid'],json.loads(p[0]),api.now())
            return dict(answer='پروندهٔ شما • '+a['status']+'\n'+'\n'.join(f['title']+' '+f['detail'] for f in a['findings'][:5])+'\nنبود هشدار ایمنی را تضمین نمی‌کند.')
    if tool=='retrieve':
        _,docs=clinical_search.retrieve(q)
        return dict(references=[api.reference_label(d) for d in docs[:3]])
    if tool=='web':
        if api.cardiac27.enabled():return {}
        return dict(research=api.engine16.collect(api,q,clinical_search.retrieve(q)[1]))
    if tool=='clinical':
        local=clinical.assess(q)
        if local and (local.get('urgency_level') or 'research' not in prior[-1]):return local
        clarification=api.intent15.clarify(q,None)
        if clarification:return clarification
        if 'research' in prior[-1]:
            return api.answer_public_question(q,dict(answer=api.NOT_IN_SOURCE),role,research=prior[-1]['research'])
        allowed = None if api.cardiac27.enabled() else prior[-1]['references']
        return api.answer_public_question(q,dict(answer=api.NOT_IN_SOURCE),role,allowed=allowed)
    raise ValueError()

def tick(api):
    now=api.now()
    lease=secrets.token_hex(12)
    with api.transaction() as db:
        db.execute('DELETE FROM agent_jobs WHERE created<?',(now-86400,))
        r=db.execute("SELECT * FROM agent_jobs WHERE status='pending' OR (status='running' AND updated<?) ORDER BY updated,created LIMIT 1",(now-205,)).fetchone()
        if not r:return False
        outputs=json.loads(r['outputs'])
        plan=json.loads(r['plan'])
        tool,q=plan[len(outputs)]
        user=active(db,r['session'],r['uid'],now)
        if not user or now-r['created']>450 or r['attempts']>=2 or (r['status']=='running' and tool in ('verify','clinical')):
            db.execute("UPDATE agent_jobs SET status='failed',error='expired_or_interrupted',lease=NULL WHERE id=?",(r['id'],))
            return True
        db.execute("UPDATE agent_jobs SET lease=?,status='running',attempts=attempts+1,updated=? WHERE id=?",(lease,now,r['id']))
    job=metering.job_id.set(r['id'])
    token=metering.identity.set((r['uid'],'agent.'+tool))
    error=None
    try:
        result=execute(api,r,user[0],tool,q,outputs)
        outputs.append(result)
    except Exception as exc:
        error=type(exc).__name__
    finally:
        metering.identity.reset(token)
        metering.job_id.reset(job)
    with api.transaction() as db:
        if not db.execute('SELECT 1 FROM agent_jobs WHERE id=? AND lease=?',(r['id'],lease)).fetchone():return True
        if not active(db,r['session'],r['uid'],api.now()) or api.now()-now>=205 or api.now()-r['created']>450:
            error='expired'
        if error:
            retry=error in ('TimeoutError','OperationalError','ConnectionError') and not r['attempts'] and tool not in ('clinical','verify')
            db.execute('UPDATE agent_jobs SET status=?,error=?,lease=NULL,updated=? WHERE id=?',('pending' if retry else 'failed',error,api.now(),r['id']))
            return True
        done=len(outputs)==len(plan) or tool=='triage' and bool(result)
        final=None
        if done:
            sources=list(dict.fromkeys(s for o in outputs for s in o.get('sources',[])))[:8]
            response=result.copy() if tool=='triage' else dict(answer='\n\n'.join(o['answer'] for o in outputs if o.get('answer')),sources=sources)
            if tool=='clinical':
                response['answer']='\n\n'.join(f"{1+sum(x[0]=='clinical' for x in plan[:j])}. {o['answer']}" if plan[j][0]=='clinical' else o['answer'] for j,o in enumerate(outputs) if o.get('answer'))
            response['outcome']='limited' if any(o.get('limited') or o.get('answer')==api.NOT_IN_SOURCE or 'سرویس هوش مصنوعی' in o.get('answer','') for o in outputs) else 'answered'
            response['research_log']=[]
            for o in outputs:
                trace=o.get('research',{}).get('trace') or o.get('research_trace')
                if trace and trace not in response['research_log']:response['research_log'].append(trace)
                if o.get('limited') or 'تأیید نشده' in o.get('answer','') or 'پاسخ مدل' in o.get('answer',''):
                    response['outcome']='limited'
            response['tools_run']=[step[0] for step in plan[:len(outputs)]]
            final=json.dumps(api.remember_answer(db,r['uid'],r['session'],response,r['question'],r['chat'],r['nonce']))
            permissions_api.audit(db,r['uid'],r['uid'],'agent.completed',str(len(outputs)),api.now())
        db.execute('UPDATE agent_jobs SET outputs=?,status=?,updated=?,lease=NULL,attempts=0,error=NULL,result=? WHERE id=?',
                   (json.dumps(outputs),'completed' if done else 'pending',api.now(),final,r['id']))
    return True

def run(api):
    while True:
        try:
            if not tick(api):time.sleep(1)
        except Exception:
            time.sleep(2)
