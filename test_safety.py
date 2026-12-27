import os,json,unittest
from datetime import datetime, timedelta
from unittest.mock import patch
import test_upgrade
import safety,verification,server,metering


class Safety(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    uid=test_upgrade.Upgrade.uid
    call=test_upgrade.Upgrade.call

    def sync(self,drugs,details=None):
        self.call('patient','consent',{'allow':True})
        self.call('patient','sync',dict(profile=dict(name='P',medications=[
            dict(drug=d,details=json.dumps(details or {})) for d in drugs],history='',status='')))

    def test_delivery(self):
        self.sync(['warfarin','آسپرین','Coumadin','unknown'])
        for role in ['physician','pharmacist','industry']:
            u=self.uid(role)
            self.call(role,'request',dict(peer=self.uid('patient')))
            self.call('patient','respond',dict(peer=u,accept=True))
            self.call('patient','safety',dict(action='consent',peer=u,allow=True),403)
            self.call('patient','review_reply',dict(peer=u,fields=['medications']))
            self.assertFalse(self.call(role,'safety')['alerts'])
            self.assertFalse(self.call(role,"care")["alerts"])
            if role=='industry':
                self.call('patient','safety',dict(action='consent',peer=u,allow=True),403)
                continue
            for _ in range(2):
                state=self.call('patient','safety',dict(action='consent',peer=u,allow=True))
                self.assertGreaterEqual(len(state['findings']),3)
            inbox=self.call(role,'safety')['alerts']
            self.assertEqual(len(inbox),1)
            self.assertEqual(len(self.call(role,"care")["alerts"]),1)
            msg=dict(action='respond',state='پاسخ',text='پیگیری کنید',id=inbox[0]['id'])
            self.call('industry','safety',msg,403)
            self.call(role,'safety',msg)
            self.assertEqual(self.call('patient','safety')['alerts'][0]['reply'],msg['text'])
            self.call('patient','review_reply',dict(peer=u,fields=[],revoke=True))
            self.assertFalse(self.call(role,'safety')['alerts'])
            self.assertFalse(self.call(role,"care")["alerts"])
            self.call(role,'safety',msg,403)

    def test_doses(self):
        stamp=int(datetime(2026,12,24,8,0,tzinfo=safety.TEHRAN).timestamp())
        with patch('server.now',return_value=stamp),patch.dict(os.environ,DOSE_GRACE_MINUTES='10'):
            self.sync(['warfarin'],dict(reminder=['480','480','510']))
            for _ in range(2):
                out=self.call('patient','safety')
                self.assertEqual(len(out['doses']),1)
            with patch('server.now',return_value=stamp+1800):
                out=self.call('patient','safety')
                self.assertEqual(out['doses'][1]['status'],'تأیید نشده')
                msg=dict(action='dose',id=out['doses'][1]['id'],state='مصرف شد')
                self.call('physician','safety',msg,403)
                self.assertEqual(self.call('patient','safety',msg)['doses'][1]['status'],'مصرف با تأخیر')
                self.call('patient','safety',msg,409)
                self.sync([])
                self.assertFalse(any(x['open'] for x in self.call('patient','safety')['doses']))
                self.assertEqual(out['quota']['used'],0)

    def test_meter(self):
        cmd=dict(action='cap',value=1)
        self.call('patient','safety',cmd,403)
        self.assertEqual(self.call('patient','safety')['quota']['cap'],1000)
        self.call('admin','safety',cmd)
        payload=dict(model='local')
        token=metering.identity.set((self.uid('patient'),'ask'))
        try:
            t=metering.reserve(server,payload)
            with self.assertRaises(server.Error):
                metering.reserve(server,payload)
            metering.finish(server,t,None)
            t=metering.reserve(server,payload)
            with patch.dict(os.environ,AI_INPUT_TOMAN_M='100000',AI_OUTPUT_TOMAN_M='200000'):
                metering.finish(server,t,dict(usage=dict(prompt_tokens=20,completion_tokens=10)))
            self.assertEqual(self.call('admin','safety')['usage'][0]['toman'],4)
            self.assertEqual(self.call('patient','safety')['quota']['remaining'],0)
            self.assertEqual(self.call('physician','safety')['quota']['remaining'],1)
            with server.transaction() as db:
                self.assertEqual(metering.quota(db,self.uid('patient'),server.now()+32*86400)['remaining'],1)
        finally:
            metering.identity.reset(token)

    def test_links(self):
        for url in ['https://127.0.0.1/','https://www.nhs.uk@invalid.com/','https://www.nhs.uk/?token=x','https://www.instagram.com/reel/123']:
            self.assertEqual(self.call('patient','verify_content',dict(content=url))['answer'],verification.MISSING)
        self.assertEqual(self.call('patient','ask',dict(question='https://localhost/'))['answer'],verification.MISSING)
        self.assertFalse(self.call('patient','safety')['quota']['used'])

    def test_schedule(self):
        day=datetime(2026,12,24).date()
        plan=dict(doseDays=['4'],doseMode='interval',doseStart=480,doseInterval=8)
        self.assertEqual(list(safety.minutes(plan,day)),[480,960])
        self.assertFalse(safety.minutes(plan,day+timedelta(days=1)))
        self.assertFalse(safety.minutes(dict(plan,doseAlerts=False),day))
        self.assertFalse(safety.minutes(dict(plan,doseEnd='2026-12-23'),day))

    def test_supplement_and_cache(self):
        self.sync(['وارفارین','علف چای','آب کرنبری'])
        with patch.object(safety.interactions,'check',wraps=safety.interactions.check) as check:
            out=self.call('patient','safety')
            self.assertEqual(len(out['findings']),3)
            self.assertEqual(check.call_count,0)
            self.sync(['وارفارین','علف چای'],dict(doseAmount='5'))
            self.assertGreater(check.call_count,0)
            self.assertEqual(self.call('patient','safety')['quota']['used'],0)
        self.call('patient','consent',dict(allow=False))
        with server.transaction() as db:
            self.assertFalse(db.execute('SELECT * FROM safety_cache').fetchall())

    def test_claim_grounding(self):
        claim='Warfarin helps prevent blood clots.'
        quote='Prevention and treatment of venous thrombosis.'
        item=dict(claim=claim,quote=quote,id=0,label=0,reason='همسویی در کاربرد عمومی دارو دیده می‌شود.')
        with patch.object(verification,'evidence',return_value=[dict(text=quote,source='test source')]):
            for bad in [dict(id=4),dict(quote='A different quote not in source.'),dict(claim='A different claim entirely.')]:
                with patch.object(server,'model_completion',return_value=json.dumps(dict(claims=[dict(item,**bad)]))):
                    self.assertIn(verification.UNSURE,verification.verify(server,claim))
            with patch.object(server,'model_completion',return_value=json.dumps(dict(claims=[item]))):
                self.assertIn(quote,verification.verify(server,claim))

    def test_parallel_quota(self):
        from concurrent.futures import ThreadPoolExecutor
        self.call('admin','safety',dict(action='cap',value=1))
        uid=self.uid('physician')
        def reserve(i):
            metering.identity.set((uid,'ask'))
            try:
                return metering.reserve(server,dict(model=str(i)))
            except server.Error as e:
                self.assertEqual(e.status,429)
        with ThreadPoolExecutor(4) as pool:
            self.assertEqual(sum(bool(x) for x in pool.map(reserve,range(4))),1)

    def test_context(self):
        p=dict(medications=[dict(drug=d,details=json.dumps(dict(doseAmount='40 mg'))) for d in ['simvastatin','amlodipine','spironolactone']],
               clinical=dict(Conditions=[dict(name='CKD')],Allergies=[dict(substance='سیمواستاتین')]))
        self.assertEqual(len(list(safety.contextual(p))),3)
        p['medications'][0]['details']='{"doseAmount":"40"}'
        self.assertEqual(len(list(safety.contextual(p))),2)
