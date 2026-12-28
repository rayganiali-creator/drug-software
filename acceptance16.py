"""Public probes on a disposable DB, with no paid calls or patient data."""
import os,tempfile,json,contextlib,io
from pathlib import Path
import sys
import urllib.request
def run():
    with tempfile.TemporaryDirectory() as vol:
        os.environ.update(PILOT_DB=vol+'/app.db',MED_SOURCE=vol+'/source.db',AI_ASSISTANT_DIRECT='1')
        for k in ('AI_KEY','AI_MODEL','AI_URL','MED_EMBED_MODEL','BRAVE_SEARCH_KEY'):os.environ.pop(k,None)
        import server as s,cloud,agents13,engine16 as e
        with contextlib.redirect_stdout(io.StringIO()):cloud.setup()
        phone='09000000001'
        code=s.manage('add',phone,'patient','Local')
        def call(route,data,token=''):
            return s.dispatch(route,data,token,'127.0.0.1')
        token='Bearer '+call('login',dict(phone=phone,role='patient',code=code))['token']
        def job(q,cid):
            import secrets
            a=call('agent_start',dict(question=q,chat=cid,nonce=secrets.token_hex(10)),token)
            for _ in range(14):
                if a['status']!='pending':break
                agents13.tick(s)
                a=call('agent_status',dict(id=a['id']),token)
            return a
        results=[]
        for i,q in enumerate(['فشار خون بالا چه علائمی دارد؟','تحقیق درباره عوارض متفورمین','آخرین گایدلاین فشار خون ۲۰۲۵','مقایسه متفورمین و سماگلوتاید','عوارضش چیست؟','تعارض شواهد منیزیم و میگرن را بررسی کن','تحقیق درباره عوارض متفورمین','وارفارین برای چیست؟ تحقیق درباره میگرن و منیزیم؟'],1):
            cid=call('conversations',dict(action='create'),token)['id']
            if i==7:
                e.web.cache.clear()
                save=dict(os.environ)
                os.environ.update(https_proxy='http://127.0.0.1:1',HTTPS_PROXY='http://127.0.0.1:1',no_proxy='',NO_PROXY='')
            try:
                a=call('ask',dict(question=q,chat=cid),token) if i in (1,5,7) else job(q,cid)
                rows={k:a.get(k) for k in ('steps','research_trace','research_log','sources','answer','intent','usage','status','outcome') if a.get(k)!=None}
                results.append(dict(case=i,query=q,**rows))
                print(i,str(a.get('answer'))[:100],file=sys.stderr,flush=True)
            finally:
                if i==7:os.environ.update(save)
        print(json.dumps(results,ensure_ascii=False,indent=2))
if __name__=='__main__':run()
