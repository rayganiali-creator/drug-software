import unittest, test_upgrade, server, agents13, evidence_store
from unittest.mock import patch

class Jobs(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call
    def test_queue(self):
        def start(i,q,**extra):
            return self.call('patient','agent_start',dict(nonce=str(i),question=q,**extra))['id']
        def status(i):
            return self.call('patient','agent_status',dict(id=i))
        evidence_store.setup()
        q='وارفارین برای چیست؟ مقاله درباره فشار خون بالا؟'
        i=start(1,q)
        self.assertEqual(i,start(1,q))
        self.call('physician','agent_status',dict(id=i),404)
        agents13.tick(server)
        server.init()
        for _ in range(5):agents13.tick(server)
        self.assertEqual(status(i)['status'],'completed',status(i))
        self.assertEqual(len(self.call('patient','assistant_history')['turns']),1)
        j=start(2,'https://example.invalid/a')
        for _ in range(2):agents13.tick(server)
        self.assertEqual(status(j)['answer'],server.verification.MISSING)
        k=start(3,q)
        self.call('patient','agent_cancel',dict(id=k))
        self.assertFalse(agents13.tick(server))
        self.assertEqual(status(k)['status'],'cancelled')
        self.call('physician','agent_start',dict(nonce='x',question=q,use_medications=True),403)

    def test_injected_timeout(self):
        i=self.call('patient','agent_start',dict(nonce='x',question='warfarin'))['id']
        with patch.object(agents13,'execute',side_effect=TimeoutError()):
            for state in ('pending','failed'):
                agents13.tick(server)
                self.assertEqual(self.call('patient','agent_status',dict(id=i))['status'],state)
