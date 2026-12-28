import os,unittest
from unittest.mock import patch
import server,heart_faq,intent15,test_safety,test_upgrade

class Integrated(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call
    sync=test_safety.Safety.sync

    def test_memory(self):
        heart_faq.install()
        def ask(q,chat=''):
            return self.call('patient','ask',dict(question=q,chat=chat))
        with patch.dict(os.environ,AI_KEY=''):
            ask('وارفارین چیست؟')
            ask('عوارضش چیه؟')
            ask('ممنون')
            ask('خب')
            self.assertIn('خونریزی',ask('با آسپرین چی؟')['answer'])
            chat=self.call('patient','conversations',dict(action='create'))['id']
            self.assertNotIn('warfarin',ask('با آسپرین چی؟',chat)['answer'])
            ask('وارفارین چیست؟')
            ask('میگرن چیه؟')
            self.assertNotIn('warfarin',ask('با آسپرین چی؟')['answer'])

    def test_models(self):
        self.assertTrue(intent15.simple_local('لوزارتان چیست؟',[{}],False))
        for q in ['مکانیسم لوزارتان چیست؟','تداخل آسپرین با وارفارین چیست؟','چرا؟']:
            self.assertFalse(intent15.simple_local(q,[{}],False))
        self.assertFalse(intent15.simple_local('دارو چیست؟',[{}],True))
        self.assertFalse(intent15.simple_local('دارو چیست؟',[],False))

    def test_unknown(self):
        self.sync(['warfarin','unknown'])
        self.assertEqual(self.call('patient','safety')['interaction'],'unknown')

    def test_pair(self):
        self.sync(['warfarin','aspirin'])
        self.assertEqual(self.call('patient','safety')['interaction'],'alert')

    def test_no_match(self):
        self.sync(['amlodipine','atorvastatin'])
        self.assertEqual(self.call('patient','safety')['interaction'],'clear')

    def test_routing_transport_stub(self):
        import json
        heart_faq.install()
        with patch.dict(os.environ,AI_KEY='unit',AI_URL='https://api.avalai.ir/v1/chat/completions',AI_MODEL='deepseek-flash',AI_SIMPLE_MODEL='',AI_WEB_SEARCH='0'),patch('server.HTTPSConnection') as http:
            response=http.return_value.getresponse.return_value
            response.status=200
            response.read.return_value=b'{"choices":[{"message":{"content":"invalid model response"}}]}'
            server.answer_public_question('وارفارین چیست؟',dict(answer='fallback'))
            models=[json.loads(c.args[2])['model'] for c in http.return_value.request.call_args_list]
            self.assertEqual(models,['gpt-4.1-nano','deepseek-flash'])
            self.assertEqual(server.engine16.stage.get(),'answer')

    def test_multi_followup(self):
        import json
        job=self.call('patient','agent_start',dict(nonce='followup',question='وارفارین چیست؟ عوارضش چیست؟'))
        with server.transaction() as db:
            plan=json.loads(db.execute('SELECT plan FROM agent_jobs WHERE id=?',(job['id'],)).fetchone()[0])
        self.assertIn('warfarin',[p for tool,p in plan if tool=='clinical'][-1])
