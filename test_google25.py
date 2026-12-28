import os,json,unittest
from unittest.mock import patch
import server,google25,test_upgrade,agents13,heart_faq

URL='https://www.nhs.uk/conditions/alopecia/'
def reply(content):
    return json.dumps(dict(choices=[dict(message=dict(content=content))])).encode()

@patch.dict(os.environ,AI_KEY='unit',AI_URL='https://api.avalai.ir/v1/chat/completions',
            AI_MODEL='deepseek-flash',AI_WEB_SEARCH='1',AI_MONTHLY_CALLS='1')
class Search(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_direct_and_worker(self):
        self.route(False)

    def test_worker(self):
        self.route(True)

    def test_even_local(self):
        heart_faq.install()
        self.route(False,'وارفارین چیست؟','warfarin medical uses')

    def route(self,job,q='درمان آلوپسی آره آتا چیست؟',term='alopecia areata treatment'):
        passage=term+' excerpt for transport test only.'
        answer='نمونه تست'
        payload=dict(answer=answer,ids=[1],claims=[dict(sentence=answer,id=1,quote=passage)])
        with patch('server.HTTPSConnection') as http,patch('verification.fetch',return_value=(URL,{},passage)) as fetch:
            conn=http.return_value
            res=conn.getresponse.return_value
            res.status=200
            res.read.side_effect=[reply(term),json.dumps(dict(results=[dict(url='https://localhost/a'),dict(url=URL,snippet='not evidence')])).encode(),reply(json.dumps(payload))]
            if job:
                j=self.call('patient','agent_start',dict(nonce='demo',question=q))
                for _ in range(4):agents13.tick(server)
                out=self.call('patient','agent_status',dict(id=j['id']))
            else:out=self.call('patient','ask',dict(question=q))
            self.assertIn(answer,out['answer'],out)
            calls=conn.request.call_args_list
            self.assertEqual([x.args[1] for x in calls],['/v1/chat/completions','/v1/search/serper-search','/v1/chat/completions'])
            self.assertIn(term,json.loads(calls[1].args[2])['query'])
            final=json.loads(calls[2].args[2])
            self.assertEqual(final['model'],'deepseek-flash')
            self.assertIn(passage,str(final))
            self.assertNotIn('not evidence',str(final))
            fetch.assert_called_once_with(URL)
            self.assertEqual(self.call('patient','safety')['quota']['used'],1)

    def test_urgent_and_private(self):
        with patch('server.HTTPSConnection') as http:
            self.call('patient','ask',dict(question='درد شدید قفسه سینه و تنگی نفس دارم'))
            http.assert_not_called()
            self.assertFalse(google25.translate(server,'اسمم زهرا شماره ۰۹۱۲۱۲۳۴۵۶۷'))
            http.assert_not_called()

    def test_empty(self):
        with patch('server.HTTPSConnection') as http:
            res=http.return_value.getresponse.return_value
            res.status=200
            res.read.side_effect=[reply('keratoconus diagnosis'),b'{"results":[]}']
            out=self.call('patient','ask',dict(question='کراتوکونوس چیست؟'))
            self.assertIn('گوگل',out['answer'])
            self.assertEqual(out['research_trace']['calls'][0]['status'],'empty')
