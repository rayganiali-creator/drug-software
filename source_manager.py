"""Manage reviewed public excerpts in the same FTS5 bank as the assistant."""
import datetime
import json
import os
from pathlib import Path
import sqlite3
from urllib.parse import urlsplit
import knowledge

def monthly_cap():
    if "AI_SERVICE_CAP" in os.environ:
        try:
            return min(1000,max(0,int(os.environ["AI_SERVICE_CAP"])))
        except ValueError:
            return 0
    try:
        return min(1000, max(0, int(os.getenv("AI_MONTHLY_CALLS", "1000"))))
    except ValueError:
        return 0


def manage(data, reviewer):
    target=Path(knowledge.path()).resolve()
    today=datetime.date.today()
    action=data.get('action','list')
    with sqlite3.connect(target.as_uri()+'?mode=rw',uri=True) as bank:
        if action!='list':
            bank.execute('BEGIN IMMEDIATE')
        records=[json.loads(r[0]) for r in bank.execute("SELECT DISTINCT item FROM faq")]
        if action=='add':
            fields=('title','url','version','section','published','expires','text','license')
            if data.get('reviewed') is not True or any(not isinstance(data.get(k),str) or not data[k].strip() for k in fields):
                raise ValueError()
            item={k:data[k].strip() for k in fields}
            url=urlsplit(item['url'])
            if url.scheme!='https' or not url.hostname or url.username or url.password or url.query:
                raise ValueError()
            if not datetime.date.fromisoformat(item['published'])<=today<datetime.date.fromisoformat(item['expires']):
                raise ValueError()
            item.update(source=item['title']+' | '+item['url'],approved=True,reviewer=reviewer,
                        document_id=item['url'],managed=True,questions=[item['title']+' '+item['section']])
            raw=json.dumps(item,ensure_ascii=False)
            if len(raw.encode())>4096 or len(item['text'])>1800 or any(i['text']==item['text'] for i in records):
                raise ValueError()
            alias=knowledge.norm(item['questions'][0])
            if bank.execute('SELECT 1 FROM faq WHERE q=?',(alias,)).fetchone():
                raise ValueError()
            bank.execute('INSERT INTO faq VALUES(?,?)',(alias,raw))
        elif action=='retire':
            matches=[i for i in records if i.get('managed') and i.get('document_id')==data.get('url') and i.get('version')==data.get('version') and i.get('section')==data.get('section')]
            if len(matches)!=1:
                raise ValueError()
            bank.execute('DELETE FROM faq WHERE item=?',(json.dumps(matches[0],ensure_ascii=False),))
        elif action!='list':
            raise ValueError()
        else:
            term=knowledge.norm(str(data.get('search','')))
            hits=[{k:i.get(k) for k in ('source','managed','section','published','url','text','version','license','expires')}
                  for i in records if term in knowledge.norm(i['text']+' '+i['source'])]
            import engine16
            return dict(count=len(records),matches=len(hits),items=sorted(hits,key=lambda i:not i['managed'])[:30],
                        vector_file=Path(str(target)+'.vectors').is_file(),model=os.getenv('AI_MODEL',''),
                        routes={k:engine16.simple_model() if k=='SIMPLE' else os.getenv('AI_'+k+'_MODEL') or os.getenv('AI_MODEL','') for k in ('SIMPLE','PLANNER','RESEARCH','DOCUMENT')},
                        monthly_cap=monthly_cap())
    knowledge._INDEX.clear()
    return {}
