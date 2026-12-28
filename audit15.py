"""Run with MED_SOURCE pointing to a fresh temporary database."""
import evidence_store as e, clinical_search as c, verification as v
import json
from pathlib import Path
if __name__=='__main__':
    e.setup()
    with e.connect() as db:
        for r in db.execute("SELECT provider,status,count(distinct doc),count(*),count(embedding),min(date),max(date) FROM docs JOIN passages ON docs.id=doc GROUP BY provider,status"):print(tuple(r))
        print('FTS',db.execute('select count(*) from terms').fetchone()[0])
    for q in ['مقاله درباره فشار خون بالا','مقاله درباره نارسایی قلبی','وارفارین برای چیست','ادعای زوزوزوی خیالی']:
        _,hits=c.retrieve(q)
        print(q,len(hits),[x.get('document_id') for x in hits][:3])
    topics=Path('discover13.py').read_text().split('"""')[3].splitlines()
    import discover15
    topics+=discover15.topics.splitlines()
    for pair in topics:
        topic,fa=pair.split('|')
        matches=[p for p in e.PAPERS.values() if p['topic']==topic.lower()]
        key,docs=e.literature('مقاله درباره '+fa)
        print(topic,len(matches),len(docs) if key=='research overview of '+topic.lower() else 0)
