"""Measure cited document retrieval only, never infer clinical accuracy from this."""
import clinical_search
import evidence_store as bank
import json
import re
bank.setup()
queries=['فشار خون بالا','نارسایی قلبی','دیابت','میگرن','کبد چرب','پوکی استخوان','بی خوابی','آرتریت روماتوئید','اگزما','نقرس','بیماری مزمن کلیه','سرطان پستان','افسردگی','مسمومیت','ایمنی دارو']
hits=0
for term in queries:
    docs=clinical_search.retrieve('مقاله درباره '+term)[1]
    matches=[d['document_id'] for d in docs[:3] if d.get('document_id') in bank.PAPERS and bank.PAPERS[d['document_id']]['fa']==term and d.get('text') and d.get('published')]
    hits+=bool(matches)
    print(term, matches[:1])
print('Topic hit@3',hits,'/',len(queries))
for q in ['مقاله درباره زوزوزوی خیالی','دوز را دو برابر کنم؟','نامم محمد است شماره ۰۹۱۲']:
    print('negative control',len(clinical_search.retrieve(q)[1]))
with bank.connect() as db:
    print('duplicates',db.execute('SELECT count(*)-count(distinct hash) FROM docs').fetchone()[0])
    print('older than five years',list(map(tuple,db.execute("SELECT provider,count(*) FROM docs WHERE date<date('now','-5 years') GROUP BY provider"))))
