"""Atomic reservations. No raw prompts, responses or keys in the ledger."""
import contextvars
import hashlib
import json
import os
from datetime import datetime, timezone, timedelta
import source_manager

question_id=contextvars.ContextVar("question_id",default=None)
job_id=contextvars.ContextVar('agent_job',default=None)
identity = contextvars.ContextVar('identity',default=('system','internal'))
SCHEMA = """
CREATE TABLE IF NOT EXISTS ai_policy(id INTEGER PRIMARY KEY, cap INTEGER NOT NULL);
INSERT OR IGNORE INTO ai_policy VALUES(1,1000);
CREATE TABLE IF NOT EXISTS ai_meter(
 uid TEXT, period TEXT, fingerprint TEXT, created INTEGER, feature TEXT, model TEXT,
 state TEXT, input INTEGER, output INTEGER, cost REAL, PRIMARY KEY(uid,period,fingerprint));
CREATE INDEX IF NOT EXISTS ai_period ON ai_meter(period,state);
"""


def quota(db,uid,ts):
    start=datetime.fromtimestamp(ts,timezone.utc).date().replace(day=1)
    month=str(start)[:7]
    cap=db.execute('SELECT cap FROM ai_policy WHERE id=1').fetchone()[0]
    used=db.execute("SELECT COUNT(DISTINCT coalesce(question_id,fingerprint)) FROM ai_meter WHERE uid=? AND period=? AND state='done'",(uid,month)).fetchone()[0]
    count=db.execute("SELECT n FROM limits WHERE k=?",('ai:'+month,)).fetchone()
    return dict(start=str(start),renew=str((start+timedelta(days=32)).replace(day=1)),cap=cap,
                used=used,remaining=max(0,cap-used),global_left=max(0,source_manager.monthly_cap()-(count[0] if count else 0)))


def reserve(api,payload, *, unlimited=False):
    uid,feature=identity.get()
    ts=api.now()
    question=job_id.get() or question_id.get() or os.urandom(16).hex()
    # Suppress concurrent and immediate identical retries without saving PHI.
    encoded=json.dumps(payload,ensure_ascii=False,sort_keys=True).encode()
    if len(encoded)>60000:
        raise api.Error(413)
    key=hashlib.sha256(encoded).hexdigest()
    with api.transaction() as db:
        period = datetime.fromtimestamp(ts, timezone.utc).strftime("%Y-%m")
        db.execute("DELETE FROM ai_meter WHERE state='pending' AND created<?",(ts-210,))
        existing=db.execute("SELECT 1 FROM ai_meter WHERE uid=? AND period=? AND question_id=?", (uid,period,question)).fetchone()
        recent=db.execute(
            "SELECT 1 FROM ai_meter WHERE uid=? AND fingerprint=? AND created>? AND (?=0 OR state='pending')",
            (uid,key,ts-30,int(unlimited)),
        ).fetchone()
        if recent:
            err=api.Error(429)
            err.reason='repeat'
            raise err
        if not unlimited and not existing:
            q=quota(db,uid,ts)
            pending=db.execute("SELECT COUNT(DISTINCT question_id) FROM ai_meter WHERE uid=? AND period=? AND state='pending' AND NOT EXISTS (SELECT 1 FROM ai_meter m WHERE m.uid=ai_meter.uid AND m.period=ai_meter.period AND m.question_id=ai_meter.question_id AND m.state='done')",(uid,period)).fetchone()[0]
            if pending>=q['remaining'] or not q['global_left']:
                err=api.Error(429)
                err.reason='global' if not q['global_left'] else 'account' if not q['remaining'] else 'pending'
                raise err
        db.execute("UPDATE ai_meter SET fingerprint=hex(randomblob(24)) WHERE uid=? AND fingerprint=?",(uid,key))
        db.execute("INSERT INTO ai_meter(uid,period,fingerprint,created,feature,model,state,job_id,question_id) VALUES(?,?,?,?,?,?,'pending',?,?)",(uid,period,key,ts,feature,payload['model'],job_id.get(),question))
        if not existing:
            db.execute("INSERT INTO limits VALUES(?,1,?) ON CONFLICT(k) DO UPDATE SET n=n+1",('ai:'+period,ts+32*86400))
    return uid,period,key


def finish(api,ticket,result):
    with api.transaction() as db:
        match=" WHERE uid=? AND period=? AND fingerprint=? AND state='pending'"
        if result is None:
            row=db.execute("SELECT question_id FROM ai_meter"+match,ticket).fetchone()
            db.execute("DELETE FROM ai_meter"+match,ticket)
            if row and not db.execute("SELECT 1 FROM ai_meter WHERE uid=? AND period=? AND question_id=?",(*ticket[:2],row[0])).fetchone():
                db.execute("UPDATE limits SET n=max(0,n-1) WHERE k=?",("ai:"+ticket[1],))
            return
        usage=result.get('usage') or {}
        if not isinstance(usage,dict):
            usage={}
        a,b=(usage.get(k) for k in ('prompt_tokens','completion_tokens'))
        if not all(type(v)==int and 0<=v<10**8 for v in (a,b)):
            a=b=None
        cost=None
        if a is not None:
            try:
                cost=(a*float(os.environ['AI_INPUT_TOMAN_M'])+b*float(os.environ['AI_OUTPUT_TOMAN_M']))/1e6
                if not 0<=cost<1e12:
                    cost=None
            except (KeyError,ValueError):
                pass
        import re
        reported=result.get("model")
        if not isinstance(reported,str) or not re.fullmatch(r"[a-zA-Z0-9._:/-]{1,120}",reported):
            reported=None
        db.execute("UPDATE ai_meter SET state='done',input=?,output=?,cost=?,reported=?"+match,(a,b,cost,reported,*ticket))


def stats(db,ts):
    return [dict(r) for r in db.execute("""SELECT period,feature,model,reported,max(created) latest,count(*) calls,
        count(input) measured,sum(input) input,sum(output) output,count(cost) priced,sum(cost) toman
        FROM ai_meter WHERE state='done' GROUP BY period,feature,model,reported ORDER BY latest DESC LIMIT 50""")]
