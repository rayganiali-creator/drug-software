import json
import unittest
from unittest.mock import patch
import server, safety, test_upgrade
from datetime import date

class Lifecycle(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call
    uid=test_upgrade.Upgrade.uid

    def sync(self,names):
        self.call('patient','sync',dict(profile=dict(name='x',status='',history='',medications=[
            dict(drug=n,details=json.dumps(dict(doseAmount=d,muted=['600'],generic=n))) for n,d in names])))

    def test_expire_suspend_renew(self):
        self.call('patient','consent',dict(allow=True))
        self.sync([('وارفارین','1')])
        for role in ['physician','pharmacist','industry']:
            u=self.uid(role)
            p=self.uid('patient')
            self.call(role,'request',dict(peer=p))
            self.call('patient','respond',dict(peer=u,accept=True))
            grant=dict(peer=u,fields=['medications'],days=1)
            self.call('patient','review_reply',grant)
            self.call(role,'care',dict(patient=p))
            self.call('patient','review_suspend',dict(peer=u))
            self.call(role,'care',dict(patient=p),403)
            self.call(role,'review_again',dict(peer=p))
            self.call(role,'care',dict(patient=p),403)
            self.call('patient','review_reply',dict(peer=u,fields=[]))
            self.call('patient','review_reply',dict(grant,renew=True))
            self.call('patient','review_reply',dict(grant,renew=True,days=2))
            self.call('patient','review_reply',dict(peer=u,fields=[],revoke=True))
            self.call(role,'care',dict(patient=p),403)
            self.call('patient','review_reply',dict(grant,renew=True))
            with patch.object(server,'now',return_value=server.now()+86401):
                self.call(role,'care',dict(patient=p),403)
                self.assertEqual(self.call(role,'reviews')['items'][0]['status'],'expired')
            self.call('patient','review_reply',dict(grant,renew=True))
            self.call(role,'care',dict(patient=p))
        self.assertTrue(any(x['action']=='review.expired' for x in self.call('patient','audit')['events']))

    def test_drug_log(self):
        self.call('patient','consent',dict(allow=True))
        self.sync([('warfarin','1'),('aspirin','1')])
        self.assertTrue(self.call('patient','care')['alerts'])
        self.sync([('warfarin','2'),('aspirin','1')])
        self.sync([('Coumadin','2')])
        self.assertFalse(self.call('patient','care')['alerts'])
        self.call('physician','medication_history',{},403)
        items=self.call('patient','medication_history')['items']
        self.assertEqual(len(items),6)
        self.assertIn('قطع شده',[r['action'] for r in items])
        self.assertFalse(safety.minutes({'doseBegin':'2027-01-01','reminder':['500']},date(2026,1,1)))

    def test_audit_edit(self):
        peer=self.uid('admin')
        self.call('patient','send',dict(peer=peer,nonce='abcd',text='initial'))
        def latest():
            return self.call('admin','history',dict(peer=self.uid('patient')))['messages'][0]
        mid=latest()['id']
        self.call('patient','edit_message',dict(message_id=mid,text='revised'))
        self.assertGreater(latest()['edited_at'],0)
        self.call('patient','delete_message',dict(message_id=mid))
        self.assertGreater(latest()['deleted_at'],0)
        with server.transaction() as db:
            self.assertEqual([r[0] for r in db.execute('SELECT previous FROM message_versions ORDER BY id')],['initial','revised'])

    def test_schedule_only_and_inactive_alert(self):
        self.call('patient','consent',dict(allow=True))
        peer=self.uid('physician')
        self.sync([('warfarin','1'),('aspirin','1')])
        self.call('patient','request',dict(peer=peer))
        self.call('physician','respond',dict(peer=self.uid('patient'),accept=True))
        self.call('patient','review_reply',dict(peer=peer,fields=['medications']))
        self.call('patient','safety',dict(action='consent',peer=peer,allow=True))
        self.assertEqual(len(self.call('physician','care')['alerts']),1)
        with server.transaction() as db:
            profile=json.loads(db.execute('SELECT data FROM profiles WHERE uid=?',(self.uid('patient'),)).fetchone()[0])
            cached=db.execute("SELECT fingerprint FROM safety_cache").fetchone()[0]
        m=profile['medications'][0]
        m['details']=json.dumps(dict(json.loads(m['details']),reminder=['540','1320']))
        self.call('patient','sync',dict(profile=profile))
        with server.transaction() as db:
            self.assertEqual(db.execute("SELECT fingerprint FROM safety_cache").fetchone()[0],cached)
        self.sync([('warfarin','1')])
        self.assertFalse(self.call('physician','care')['alerts'])
        self.assertEqual(self.call('physician','safety')['alerts'][0]['state'],'پایان یافته')
