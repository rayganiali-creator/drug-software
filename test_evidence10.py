import os
import tempfile
from unittest.mock import patch
import unittest
import test_upgrade
import evidence_store as store
import clinical_search
import clinical
import interactions
import knowledge

class Evidence(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        volume=tempfile.TemporaryDirectory()
        cls.addClassCleanup(volume.cleanup)
        env=patch.dict(os.environ,MED_SOURCE=volume.name+'/medical.db')
        env.start()
        cls.addClassCleanup(env.stop)
        store.setup()

    def test_inventory(self):
        store.setup()
        summary=store.summary()
        self.assertEqual(len(summary['sources']),92)
        for key,bucket in [('openFDA',store.PRODUCTS),('FDA FAERS',store.SIGNALS),('Europe PMC',store.PAPERS)]:
            self.assertEqual(summary['stats'][key]['processed'],len(bucket))
            self.assertGreater(summary['stats'][key]['vectors'],0)

    def test_new_questions(self):
        products='macitentan selexipag epoprostenol mavacamten dopamine vasopressin droxidopa argatroban bivalirudin tirofiban'.split()
        questions=[
            ('مکانیسم اثر {} چیه؟','mechanism_of_action'),
            ('{} در بارداری','pregnancy'),
            ('{} برای سالمندان','geriatric_use'),
            ('عوارض {}','adverse_reactions'),
            ('تداخلات {}','drug_interactions')]
        for n in products:
            for query,section in questions:
                q=query.format(store.PRODUCTS[n]['fa'])
                with self.subTest(q=q):
                    _,items=clinical_search.retrieve(q)
                    self.assertTrue(items)
                    self.assertEqual(items[0].get('section'),section)
                    self.assertIn(store.PRODUCTS[n]['set_id'],items[0]['source'])
                    self.assertIn(n,items[0]['text'])

    def test_reports(self):
        for n in store.SIGNALS:
            with self.subTest(drug=n):
                r=store.pharmacovigilance(n)
                self.assertIn('علّی',r['answer'])
                self.assertIn(store.SIGNALS[n]['url'],r['sources'])

    def test_research(self):
        for fa in ('آسم','میگرن','دیابت','سکته قلبی','نارسایی قلبی','فشار خون مقاوم','فیبریلاسیون دهلیزی','آمبولی ریه'):
            _,papers=clinical_search.retrieve('مقاله درباره '+fa)
            self.assertTrue(papers,fa)
            self.assertIn('https://doi.org/',papers[0]['source'])
            self.assertIn('CC BY',papers[0]['source'])

    def test_version_gate(self):
        with store.connect() as bank:
            a=store.ingest(bank,'test','item','1','https://example.org','2025-01-01',{'test':'old'},'now',True)
            b=store.ingest(bank,'test','item','2','https://example.org','2025-03-01',{'test':'new'},'now')
            self.assertEqual(store.ingest(bank,'test','item','2','https://example.org','2025-03-01',{'test':'new'},'now'),b)
        self.assertEqual(store.catalogue({'id':b})['document']['status'],'pending')
        store.moderate(dict(action='approve',id=b,reviewed=True))
        self.assertEqual(store.catalogue({'id':a})['document']['status'],'superseded')
        store.moderate(dict(action='reindex',id=b))
        store.moderate(dict(action='retire',id=b))
        self.assertEqual(store.catalogue({'id':b})['document']['status'],'inactive')

    def test_pv(self):
        review=store.assess_event(['amlodipine'],'دو روز بعد از مصرف ورم پا')
        self.assertEqual(review['causality'],'unassessed')
        self.assertTrue(review['label_mentions'])
        self.assertTrue(store.profile_flags(['لوزارتان','لوزار']))
        self.assertTrue(store.profile_flags(['لوزارتان','والسارتان']))

    def test_emergencies(self):
        for text in ['اکسیژن خونم ۸۸','خلط کف آلود دارم','درد ناگهانی شدید پشت']:
            a=clinical.assess(text)
            clinical.localize(a,None)
            self.assertEqual(a['urgency_level'],1)
            self.assertNotIn('۱۱۵',a['answer'])
            self.assertIn('اورژانس',a['answer'])

class Permissions(unittest.TestCase):
    setUp=test_upgrade.Upgrade.setUp
    call=test_upgrade.Upgrade.call

    def test_admin_only(self):
        for role in ('patient','physician','pharmacist','industry'):
            self.call(role,'assistant_registry',{'action':'sync'},403)

    def test_ddi_and_triage(self):
        for other in ['وارفارین','متوپرولول']:
            r=self.call('patient','ask',dict(question='تداخل فلوکستین با '+other))
            self.assertTrue(r['sources'])
        r=self.call('patient','ask',dict(question='متوپرولول خوردم ضربانم خیلی پایین آمده'))
        self.assertEqual(r['urgency_level'],2)
        r=self.call('patient','ask',dict(question='ضربان قلبم پایین آمده و سرگیجه دارم',country='GB'))
        self.assertIn('۹۹۹',r['answer'])
        self.assertNotIn('۱۱۵',r['answer'])

    def test_registry_integrated(self):
        knowledge.build({'faq':[],'pairs':[]},knowledge.path())
        store.setup()
        summary=self.call('admin','assistant_registry')
        self.assertEqual(summary['stats']['openFDA']['active'],163)
        docs=self.call('admin','assistant_registry',dict(action='documents',query='losartan'))['documents']
        self.assertEqual(len(docs),2)
        reply=self.call('patient','ask',dict(question='گزارش عوارض لوزارتان در FAERS'))
        self.assertIn('علّی',reply['answer'])
        with patch('server.model_completion',return_value='{"ids":[],"answer":""}') as llm:
            answer=self.call('patient','ask',dict(question='مکانیسم اثر سماگلوتاید'))
            self.assertIn('mechanism_of_action',str(llm.call_args))
            self.assertNotIn('سمت سرور',answer['answer'])
            self.assertEqual(answer['answer'],store.cv.MISSING)
