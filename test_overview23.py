import os,json,unittest
from unittest.mock import patch
import server,overview23,online14,heart_faq,test_upgrade,metering

@patch.dict(os.environ,AI_KEY='unit',AI_URL='https://api.avalai.ir/v1/chat/completions',
            AI_MODEL='deepseek-flash',AI_WEB_SEARCH='1',SERPAPI_KEY='unit',AI_MONTHLY_CALLS='1')
class Overview(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call
    uid=test_upgrade.Upgrade.uid

    def test_query(self):
        self.assertIn('causes',overview23.query('سرچ کن علت میگرن چیه'))
        self.assertIn('prevention',overview23.query('پیشگیری از میگرن'))
        self.assertFalse(overview23.query('میگرن شماره ۰۹۱۲۱۲۳۴۵۶۷'))
        self.assertFalse(overview23.query('دوز وارفارین'))
        self.assertTrue(online14.requested('سرچ کن'))
        self.assertEqual(overview23.extract({'organic_results':[dict(snippet='x'*55)]}),'')
        self.assertEqual(overview23.extract({'text_blocks':[dict(list=[dict(snippet='x'*55)])]}),'x'*55)

    def test_local_then_overview_single_question(self):
        online14.cache.clear()
        self.addCleanup(online14.cache.clear)
        heart_faq.install()
        sentence='این پاسخ آزمایشی است.'
        quote='This excerpt is only used to verify routing in a unit test.'
        def reply(data):
            return json.dumps(dict(choices=[dict(message=dict(content=json.dumps(data)))])).encode()
        with patch('server.HTTPSConnection') as http,patch('overview23.fetch') as web:
            conn=http.return_value
            conn.getresponse.return_value.status=200
            conn.getresponse.return_value.read.side_effect=[
                reply(dict(ids=[],answer='')),
                reply(dict(ids=[1],answer=sentence,claims=[dict(sentence=sentence,id=1,quote=quote)]))]
            web.side_effect=[dict(ai_overview=dict(page_token='abc')),
                             dict(ai_overview=dict(text_blocks=[dict(snippet=quote)]))]
            out=self.call('patient','ask',dict(question='وارفارین چیست؟'))
            self.assertEqual(out['answer'],sentence,out)
            calls=[json.loads(c.args[2]) for c in conn.request.call_args_list]
            self.assertEqual([x['model'] for x in calls],['gpt-4.1-nano','deepseek-flash'])
            self.assertEqual(calls[-1]['max_tokens'],8192)
            self.assertEqual(web.call_args_list[1].kwargs['engine'],'google_ai_overview')
            self.assertIn('Google AI Overview',out['sources'][0])
            self.assertEqual(self.call('patient','safety')['quota']['used'],1)
            self.assertEqual(self.call('patient','safety')['quota']['global_left'],0)
            self.call('patient','ask',dict(question='سرچ کن فیبرومیالژیا چیست'))
            self.assertEqual(web.call_count,2)

    def test_empty(self):
        with patch('overview23.fetch',return_value=dict(organic_results=[dict(snippet='x'*100)])),patch('server.model_completion') as m:
            out=self.call('patient','ask',dict(question='سرچ کن فیبرومیالژیا چیست'))
            self.assertIn('گوگل',out['answer'])
            self.assertNotIn('sources',out)
            m.assert_not_called()

    def test_local(self):
        heart_faq.install()
        def answer(messages,limit):
            self.assertEqual(server.engine16.stage.get(),'simple')
            passage=json.loads(messages[1]['content'])['references'][0]['text']
            return json.dumps(dict(ids=[1],answer='نمونه',claims=[dict(sentence='نمونه',id=1,quote=passage[:24])]))
        with patch('overview23.fetch') as search,patch('server.model_completion',side_effect=answer):
            out=self.call('patient','ask',dict(question='وارفارین چیست؟'))
            self.assertEqual(out['answer'],'نمونه',out)
            search.assert_not_called()

    def test_worker_and_polling(self):
        import agents13
        online14.cache.clear()
        self.addCleanup(online14.cache.clear)
        job=self.call('patient','agent_start',dict(nonce='demo',question='سرچ کن علت میگرن چیه'))
        def poll():
            return self.call('patient','agent_status',dict(id=job['id']))
        for _ in range(92):poll()
        passage='Example research excerpt used for transport verification only.'
        response=dict(answer='نمونه',ids=[1],claims=[dict(sentence='نمونه',id=1,quote=passage)])
        with patch('overview23.fetch',return_value=dict(ai_overview=dict(text_blocks=[dict(snippet=passage)]))) as web,patch('server.HTTPSConnection') as http:
            res=http.return_value.getresponse.return_value
            res.status=200
            res.read.return_value=json.dumps(dict(choices=[dict(message=dict(content=json.dumps(response)))])).encode()
            for _ in range(4):agents13.tick(server)
            out=poll()
            self.assertEqual(out['status'],'completed',out)
            self.assertIn('نمونه',out['answer'])
            self.assertEqual(web.call_count,1)
            self.assertEqual(self.call('patient','safety')['quota']['used'],1)
            self.assertEqual(json.loads(http.return_value.request.call_args.args[2])['model'],'deepseek-flash')
