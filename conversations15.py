"""Owner-scoped assistant threads. Empty id is the legacy inbox."""
import json
import secrets
import permissions_api

def migrate(db):
    if 'job_id' not in {r[1] for r in db.execute('PRAGMA table_info(ai_meter)')}:
        db.execute('ALTER TABLE ai_meter ADD COLUMN job_id TEXT')
    db.execute('CREATE INDEX IF NOT EXISTS job_meter ON ai_meter(job_id)')
    db.execute("""CREATE TABLE IF NOT EXISTS conversations(
        uid TEXT REFERENCES users,id TEXT,title TEXT,updated INTEGER,PRIMARY KEY(uid,id))""")
    for table in ('assistant_turns','agent_jobs'):
        fields={r[1] for r in db.execute('PRAGMA table_info('+table+')')}
        if 'chat' not in fields:
            db.execute("ALTER TABLE "+table+" ADD COLUMN chat TEXT NOT NULL DEFAULT ''")
        if table=='assistant_turns' and 'nonce' not in fields:
            db.execute('ALTER TABLE assistant_turns ADD COLUMN nonce TEXT')
    db.execute('CREATE INDEX IF NOT EXISTS by_chat ON assistant_turns(uid,chat,id)')
    db.execute('CREATE UNIQUE INDEX IF NOT EXISTS unique_request ON assistant_turns(uid,chat,nonce)')

def require(api,db,uid,cid):
    if not isinstance(cid,str):raise api.Error(400)
    if not cid:return 'گفت‌وگوهای قبلی'
    row=db.execute('SELECT title FROM conversations WHERE uid=? AND id=?',(uid,cid)).fetchone()
    if not row:raise api.Error(404)
    return row[0]

def repeat(db,uid,cid,nonce):
    if nonce:
        r=db.execute('SELECT answer,metadata,created FROM assistant_turns JOIN assistant_detail ON turn=id WHERE uid=? AND chat=? AND nonce=?',(uid,cid,nonce)).fetchone()
        if r:return dict(answer=r[0],created=r[2],**json.loads(r[1]))

def manage(api,db,uid,data):
    action=data.get('action')
    cid=data.get('id','')
    now=api.now()
    if action=='list':
        rows=[dict(r) for r in db.execute('SELECT id,title,updated FROM conversations WHERE uid=? ORDER BY updated DESC,rowid DESC LIMIT 200',(uid,))]
        ts=db.execute("SELECT max(created) FROM assistant_turns WHERE uid=? AND chat=''",(uid,)).fetchone()[0]
        rows.append(dict(id='',title='گفت‌وگوهای قبلی',updated=ts or now))
        return dict(items=rows)
    if action=='create':
        cid=secrets.token_hex(16)
        db.execute('INSERT INTO conversations VALUES(?,?,?,?)',(uid,cid,'گفت‌وگوی جدید',now))
    else:
        require(api,db,uid,cid)
        if action=='rename' and cid:
            db.execute('UPDATE conversations SET title=?,updated=? WHERE uid=? AND id=?',(api.clean(data.get('title'),64),now,uid,cid))
        elif action=='remove_turn' and type(data.get('turn')) is int:
            if not db.execute('DELETE FROM assistant_turns WHERE uid=? AND chat=? AND id=?',(uid,cid,data['turn'])).rowcount:raise api.Error(404)
            db.execute("DELETE FROM agent_jobs WHERE uid=? AND chat=? AND status='completed'",(uid,cid))
        elif action=='delete':
            db.execute('DELETE FROM agent_jobs WHERE uid=? AND chat=?',(uid,cid))
            db.execute('DELETE FROM assistant_turns WHERE uid=? AND chat=?',(uid,cid))
            db.execute('DELETE FROM conversations WHERE uid=? AND id=?',(uid,cid))
        else:raise api.Error(400)
    permissions_api.audit(db,uid,uid,'conversation.'+action,'self',now)
    return dict(id=cid)
