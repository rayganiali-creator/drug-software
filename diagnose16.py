"""Deployment-only CLI. Default reads configuration and uses public sources, no model calls."""
import argparse,json,os
import engine16,server,metering
def run():
    parser=argparse.ArgumentParser()
    parser.add_argument('--live-model',action='store_true',help='Use configured metered model for one public comparison (up to two paid calls)')
    args=parser.parse_args()
    print(json.dumps(engine16.display_config(),ensure_ascii=False))
    if not args.live_model:
        for key in [('guideline','hypertension'),('label','metformin','adverse_reactions'),('research','migraine','magnesium')]:
            print(json.dumps(engine16.execute(key)[0],ensure_ascii=False))
        return
    if not all(os.getenv(k) for k in ('AI_MODEL','AI_KEY','AI_URL')):raise SystemExit('Missing model configuration')
    token=metering.identity.set(('system','diagnostic16'))
    try:
        q='مقایسه کاربرد متفورمین و سماگلوتاید'
        result=engine16.collect(server,q,[])
        print(json.dumps(result['trace'],ensure_ascii=False))
        reply=server.answer_public_question(q,dict(answer=server.NOT_IN_SOURCE),'pharmacist',research=result)
        print(json.dumps({k:reply.get(k) for k in ('answer','sources','claims')},ensure_ascii=False))
    finally:metering.identity.reset(token)
if __name__=='__main__':run()
