import os,unittest
from unittest.mock import patch
import test_upgrade,server,agents13,online14

class Threads(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_isolation(self):
        def manage(action,**args):
            return self.call('patient','conversations',dict(action=action,**args))
        a,b=[manage('create')['id'] for _ in range(2)]
        q=dict(chat=a,question='من متوپرولول مصرف می‌کنم.',nonce='one')
        r=self.call('patient','ask',q)
        self.assertEqual(self.call('patient','ask',q)['turn_id'],r['turn_id'])
        self.assertEqual(self.call('patient','assistant_history',dict(chat=b))['turns'],[])
        self.call('physician','assistant_history',dict(chat=a),404)
        self.call('patient','ask',dict(chat=b,question='عوارضش چیست؟',parent=r['turn_id']),404)
        manage('rename',id=a,title='دارو')
        server.init()
        res=self.call('patient','assistant_history',dict(chat=a))
        self.assertEqual(res['title'],'دارو')
        self.assertEqual(len(res['turns']),1)
        manage('remove_turn',id=a,turn=r['turn_id'])
        self.assertEqual(self.call('patient','assistant_history',dict(chat=a))['turns'],[])
        manage('delete',id=a)
        self.call('patient','assistant_history',dict(chat=a),404)
        self.assertIn(b,[v['id'] for v in manage('list')['items']])

    def test_agent_thread(self):
        a=self.call('patient','conversations',dict(action='create'))['id']
        r=self.call('patient','agent_start',dict(chat=a,nonce='p',question='تحقیق درباره موضوع ناشناخته'))
        self.assertIn('web',r['steps'])
        for _ in r['steps']:agents13.tick(server)
        self.assertEqual(self.call('patient','agent_status',dict(id=r['id']))['status'],'completed')
        self.assertEqual(len(self.call('patient','assistant_history',dict(chat=a))['turns']),1)
        self.assertFalse(self.call('patient','assistant_history')['turns'])

    def test_pagination(self):
        for i in range(23):
            self.call('patient','ask',dict(chat='',question='من متوپرولول مصرف می‌کنم.',nonce=str(i)))
        r=self.call('patient','assistant_history')
        self.assertTrue(r['more'])
        self.assertEqual(len(self.call('patient','assistant_history',dict(before=r['turns'][-1]['turn_id']))['turns']),3)

    def test_intent(self):
        import intent15
        self.assertEqual(intent15.context('عوارضش چیست؟','وارفارین چیست؟'),'warfarin عوارضش چیست؟')
        self.assertEqual(intent15.context('میگرن چیست؟','وارفارین چیست؟',True),'میگرن چیست؟')
        self.assertEqual(intent15.classify('تفاوت دو دارو چیست؟'),'compare')
        for q,intent in [('عوارضش چیست؟','clarify'),('به پزشک پیام بده','action_unavailable')]:
            self.assertEqual(self.call('patient','ask',dict(question=q,chat=''))['intent'],intent)
