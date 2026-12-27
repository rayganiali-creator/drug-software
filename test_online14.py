import os,json,unittest
from unittest.mock import patch
import server,online14,test_upgrade

class Search(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_guard(self):
        for text in ['دوز متفورمین','میگرن شماره 09121234567','تداخل متفورمین و وارفارین','متفورمین @test','غیرپزشکی']:
            self.assertIsNone(online14.concepts(text))
        self.assertEqual(online14.concepts('عوارض متفورمین'),('label','metformin','adverse_reactions'))
        with patch.object(online14,'retrieve') as web:
            server.answer_public_question('میگرن',dict(answer='local'))
            web.assert_not_called()

    def test_mock_model_and_search(self):
        quote='This is an exact excerpt from the public label.'
        doc=dict(text=quote,source='sample',section='abstract',published='2026-01-01')
        sentence='اطلاعات بیشتر لازم است.'
        payload=dict(ids=[1],answer=sentence,claims=[dict(sentence=sentence,id=1,quote=quote)])
        online14.cache.clear()
        self.addCleanup(online14.cache.clear)
        with patch.dict(os.environ,AI_KEY='test',AI_WEB_SEARCH='1'),patch.object(online14,'search',return_value=[doc]) as search,patch.object(server,'model_completion',return_value=json.dumps(payload)) as model:
            for _ in range(2):
                response=self.call('patient','ask',dict(question='عوارض متفورمین'))
                self.assertEqual(response['answer'],sentence,response)
                self.assertEqual(model.call_args.args[1],320)
            self.assertEqual(search.call_count,1)
            self.assertEqual(len(self.call('patient','assistant_history')['turns']),2)
            payload['claims'][0]['quote']='untraceable supporting excerpt'
            model.return_value=json.dumps(payload)
            self.assertEqual(server.answer_public_question('عوارض متفورمین',dict(answer=server.NOT_IN_SOURCE))['answer'],server.NOT_IN_SOURCE)
