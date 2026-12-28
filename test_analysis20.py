import unittest
import clinical,clinical_search,heart_faq,test_upgrade,server,metering,agents13


class Analysis(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_analysis(self):
        heart_faq.install()
        q='چرا آملودیپین باعث ورم پا میشه؟ مکانیسمش چیه؟'
        self.assertIsNone(clinical.assess(q))
        job=self.call('patient','agent_start',dict(nonce='mechanism',question=q))
        with server.transaction() as db:
            import json
            plan=json.loads(db.execute('SELECT plan FROM agent_jobs WHERE id=?',(job['id'],)).fetchone()[0])
            self.assertEqual([p for tool,p in plan if tool=='clinical'],[q.rstrip('؟')])
        query,docs=clinical_search.retrieve(q)
        self.assertIn('مکانیسم',query)
        self.assertIn('PMC8099365',docs[0]['source'])
        self.assertIn('PMC8099365',agents13.execute(server,None,'patient','retrieve',q,[])['references'][0])
        self.assertEqual(clinical.assess('آملودیپین میخورم پام ورم کرده و تنگی نفس دارم')['urgency_level'],1)

    def test_ledger(self):
        with server.transaction() as db:
            db.execute("INSERT INTO ai_meter(uid,period,fingerprint,state,model,created) VALUES('u','m','key','pending','requested',1)")
        metering.finish(server,('u','m','key'),dict(model='reported'))
        with server.transaction() as db:
            row=metering.stats(db,server.now())[0]
            self.assertEqual((row['model'],row['reported']),('requested','reported'))

    def test_limit_reasons(self):
        import os
        from unittest.mock import patch
        with patch.dict(os.environ,AI_KEY='unit',AI_URL='https://example.org/chat',AI_MODEL='deepseek-flash',AI_ANSWER_TOKENS='1200'),patch('server.HTTPSConnection') as http:
            import json
            token=metering.identity.set(('u','ask'))
            self.addCleanup(metering.identity.reset,token)
            res=http.return_value.getresponse.return_value
            res.status=200
            res.read.return_value=b'{"choices":[{"message":{"content":"ok"}}]}'
            server.model_completion([],500)
            self.assertEqual(json.loads(http.return_value.request.call_args.args[2])['max_tokens'],1200)
            with self.assertRaises(server.Error) as err:
                server.model_completion([],500)
            self.assertEqual(err.exception.reason,'repeat')
            res.status=429
            with self.assertRaises(server.Error) as err:
                server.model_completion([{}],500)
            self.assertEqual(err.exception.reason,'provider')
