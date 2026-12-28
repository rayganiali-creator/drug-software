import os,json,unittest
from unittest.mock import patch
import server,online14,heart_faq,test_upgrade,native24,agents13

URL='https://www.nhs.uk/conditions/migraine/'
def response(content,link=None):
    msg=dict(content=content)
    if link:msg['annotations']=[dict(type='url_citation',url_citation=dict(url=link))]
    return json.dumps(dict(choices=[dict(message=msg)])).encode()

@patch.dict(os.environ,AI_KEY='unit',AI_URL='https://api.avalai.ir/v1/chat/completions',
            AI_MODEL='deepseek-flash',AI_WEB_SEARCH='1',AI_GOOGLE_SEARCH='0',AI_MONTHLY_CALLS='1')
class Search(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_guard(self):
        self.assertIn('causes',native24.query('سرچ کن علت میگرن چیه'))
        self.assertFalse(native24.query('میگرن شماره ۰۹۱۲۱۲۳۴۵۶۷'))
        self.assertFalse(native24.query('دوز وارفارین'))
        self.assertFalse(native24.links(dict(content=URL)))
        self.assertFalse(native24.links(dict(annotations=[dict(type='url_citation',url='https://www.nhs.uk.bad.example/path')])))
        self.assertTrue(native24.enabled())
        with patch.dict(os.environ,AI_WEB_SEARCH='0'):self.assertFalse(native24.enabled())

    def check_route(self,job):
        online14.cache.clear()
        self.addCleanup(online14.cache.clear)
        heart_faq.install()
        quote='Example migraine and warfarin research excerpt for a unit test.'
        sentence='این پاسخ آزمایشی است.'
        final=json.dumps(dict(ids=[1],answer=sentence,claims=[dict(sentence=sentence,id=1,quote=quote)]))
        with patch('server.HTTPSConnection') as http,patch('verification.fetch',return_value=(URL,{},quote)) as web:
            conn=http.return_value
            conn.getresponse.return_value.status=200
            replies=[response('citation',URL),response(final)]
            if not job:replies.insert(0,response('{"ids":[],"answer":""}'))
            conn.getresponse.return_value.read.side_effect=replies
            if job:
                j=self.call('patient','agent_start',dict(nonce='demo',question='سرچ کن علت میگرن چیه'))
                for _ in range(92):self.call('patient','agent_status',dict(id=j['id']))
                for _ in range(4):agents13.tick(server)
                out=self.call('patient','agent_status',dict(id=j['id']))
            else:out=self.call('patient','ask',dict(question='وارفارین چیست؟'))
            self.assertIn(sentence,out['answer'],out)
            calls=[json.loads(c.args[2]) for c in conn.request.call_args_list]
            self.assertEqual([x['model'] for x in calls],([] if job else ['gpt-4.1-nano'])+['deepseek-flash']*2)
            self.assertEqual([i for i,x in enumerate(calls) if 'web_search_options' in x],[len(calls)-2])
            self.assertIn(quote,calls[-1]['messages'][-1]['content'])
            web.assert_called_once_with(URL)
            self.assertEqual(self.call('patient','safety')['quota']['used'],1)
            self.assertEqual(self.call('patient','safety')['quota']['global_left'],0)

    def test_worker(self):self.check_route(True)
    def test_escalate(self):self.check_route(False)

    def test_missing_citations(self):
        online14.cache.clear()
        with patch('server.HTTPSConnection') as http,patch('online14.search',return_value=[]) as fallback:
            res=http.return_value.getresponse.return_value
            res.status=200
            res.read.return_value=response('I searched '+URL)
            out=self.call('patient','ask',dict(question='سرچ کن علت میگرن چیه'))
            self.assertTrue(fallback.called)
            self.assertNotIn(URL,str(out))
            self.assertIn('دیپ‌سیک',out['answer'])
    def test_local(self):
        heart_faq.install()
        def answer(messages,limit):
            self.assertEqual(server.engine16.stage.get(),'simple')
            passage=json.loads(messages[1]['content'])['references'][0]['text']
            return json.dumps(dict(ids=[1],answer='نمونه',claims=[dict(sentence='نمونه',id=1,quote=passage[:24])]))
        with patch('verification.fetch') as search,patch('server.model_completion',side_effect=answer):
            out=self.call('patient','ask',dict(question='وارفارین چیست؟'))
            self.assertEqual(out['answer'],'نمونه',out)
            search.assert_not_called()
