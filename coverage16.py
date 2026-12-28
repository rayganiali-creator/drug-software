"""Reproduce the installed coverage with MED_SOURCE pointing to a scratch volume."""
import discover16 as feed, evidence_store as bank, clinical_search as cs
import csv,sys
bank.setup()
out=csv.writer(sys.stdout,lineterminator='\n')
out.writerow(['domain','probe','source','qualified','processed','fts_documents','passages','vectors','hit_at_3','latest_publication','received','gap'])
domains='Cardiology/Hypertension;Cardiology;Endocrinology;Neurology;Psychiatry;Pulmonology;Gastroenterology;Nephrology;Infectious diseases;Dermatology;Rheumatology;Hematology;Oncology;Pediatrics;Geriatrics;Emergency medicine;Clinical pharmacy;Pharmacology;Toxicology;Pharmacovigilance;Drug interactions;Medication safety;OTC;Toxicology'.split(';')
with bank.connect() as db:
    for domain,pair in zip(domains,feed.topics.splitlines(),strict=True):
        topic,fa=pair.split('|')
        ids={k for k,p in bank.PAPERS.items() if p['topic']==topic}
        rows=[r for r in db.execute("""SELECT name,date,received,count(p.id),count(p.embedding),count(t.rowid)
             FROM docs d JOIN passages p ON d.id=p.doc LEFT JOIN terms t ON t.rowid=p.id
             WHERE status='active' AND provider='Europe PMC' GROUP BY d.id""") if r[0] in ids]
        hits=cs.retrieve('مقاله درباره '+fa)[1][:3]
        match=sum(d.get('document_id') in ids for d in hits)
        out.writerow([domain,fa,'Europe PMC CC BY',len(ids),len(rows),sum(bool(r[5]) for r in rows),sum(r[3] for r in rows),
            sum(r[4] for r in rows),match,max((r[1] for r in rows),default=''),max((r[2] for r in rows),default=''),
            'abstracts only' if match else 'retrieval gap' if ids else 'no matching review'])
    for row in db.execute("""SELECT provider,count(distinct doc),count(*),count(embedding),sum(date < date('now','-5 years')) FROM docs JOIN passages ON doc=docs.id WHERE status='active' GROUP BY provider"""):
        print(tuple(row),file=sys.stderr)
