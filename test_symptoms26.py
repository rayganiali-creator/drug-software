import os, json, unittest
from unittest.mock import patch
import server,google25,symptoms26,test_upgrade

SAMPLES=['سر من خیلی درد میکنه','سرم خیلی درد میکنه','میگم سرم درد میکنه']
@patch.dict(os.environ,AI_KEY='unit',AI_URL='https://api.avalai.ir/v1/chat/completions',
            AI_MODEL='deepseek-flash',AI_WEB_SEARCH='1',AI_MONTHLY_CALLS='1000')
class Symptoms(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_queries(self):
        for q in SAMPLES:
            self.assertIn('headache',google25.translate(server,q))
        self.assertIn('arm pain',google25.translate(server,'بازوم درد میکنه'))
        self.assertFalse(google25.translate(server,'سرم درد میکنه شماره من ۰۹۱۲۱۲۳۴۵۶۷'))

    def test_alarm(self):
        with patch('server.HTTPSConnection') as conn:
            out=self.call('patient','ask',dict(question='سرم یهو خیلی درد گرفت'))
            self.assertEqual(out['urgency_level'],1)
            conn.assert_not_called()

    def test_wrong_page(self):
        with patch('verification.fetch',return_value=('url',{},'severe arm pain warning signs what to do')):
            self.assertIsNone(google25.page('url','severe headache causes warning signs what to do','today'))

    def test_chat(self):
        with patch('google25.search',return_value=[]):
            for q in SAMPLES:
                out=self.call('patient','ask',dict(question=q,chat=''))
                self.assertIn('سردرد',out['answer'])
                self.assertNotIn('بازو',out['answer'])
                self.assertNotIn('اطلاعات شناسایی',out['answer'])
            self.assertEqual(self.call('patient','ask',dict(question='یهو شروع شد',chat=''))['urgency_level'],1)

    def test_mismatch(self):
        r=symptoms26.protect(SAMPLES[1],dict(answer='علت درد بازو',sources=['invalid']))
        self.assertNotIn('بازو',r['answer'])
        self.assertEqual(r['sources'],[symptoms26.NHS])

    def test_retry(self):
        quote='Headaches may have several causes.'
        answer='سردرد می‌تواند علت‌های گوناگونی داشته باشد.'
        payload=dict(answer=answer,ids=[1],claims=[dict(sentence=answer,id=1,quote=quote)])
        with patch('server.HTTPSConnection') as http,patch('verification.fetch',return_value=(symptoms26.NHS,{},quote)):
            conn=http.return_value
            res=conn.getresponse.return_value
            res.status=200
            res.read.side_effect=[json.dumps(dict(results=[dict(url=symptoms26.NHS)])).encode(),
                b'{"choices":[{"finish_reason":"length"}]}',
                json.dumps(dict(choices=[dict(message=dict(content=json.dumps(payload)))])).encode()]
            out=self.call('patient','ask',dict(question=SAMPLES[2],chat=''))
            self.assertIn(answer,out['answer'],out)
            calls=conn.request.call_args_list
            self.assertEqual(len(calls),3)
            self.assertEqual(json.loads(calls[2].args[2])['model'],'gpt-4.1-nano')
            self.assertEqual(self.call('patient','safety')['quota']['used'],1)
