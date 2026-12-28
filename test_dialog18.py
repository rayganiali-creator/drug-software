import os
import unittest
from unittest.mock import patch
import test_upgrade
import intent15
import heart_faq
import clinical_search


class Dialog(unittest.TestCase):
    def test_followup(self):
        case=test_upgrade.Upgrade()
        self.addCleanup(case.doCleanups)
        case.setUp()
        heart_faq.install()
        def ask(q):
            return case.call('patient','ask',dict(question=q,chat=''))
        with patch.dict(os.environ,AI_KEY=''):
            ask('وارفارین برای چیه؟')
            ask('عوارضش چیه؟')
            result=ask('با آسپرین چی؟')
            self.assertIn('خونریزی',result['answer'])
            self.assertEqual(ask('شب بخورمش یا صبح؟')['intent'],'clarify')
            self.assertEqual(ask('تورم زبان دارم')['urgency_level'],1)
        for q,term in [('چجوری فشارمو تو خونه بگیرم؟','اندازه گیری'),('وارفارین رو با چی نباید بخورم؟','تداخل')]:
            query,docs=clinical_search.retrieve(intent15.normalize_query(q))
            self.assertTrue(docs)
            self.assertIn(term,query)
            self.assertNotIn('ورم',query)

    def test_switch(self):
        for q in ['آسپرین برای چیه؟','موضوع جدید','میگرن چیه؟']:
            self.assertEqual(intent15.resolve(q,'وارفارین چیه؟',{}),(q,None))
        self.assertIn('نباید',intent15.purpose('با چی نباید بخورم؟')['constraints'])
