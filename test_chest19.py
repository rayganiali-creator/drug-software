import unittest
import clinical
import agents13
import test_upgrade


class Chest(unittest.TestCase):
    def test_triage(self):
        for q in ['قلبم درد میکنه','قلبم درد می‌کنه','قلبم خیلی درد میکند','قلبم تیر میکشه','سینه‌ام درد می‌کند','قفسه‌ی سینم سنگینه','درد قلب دارم','my chest hurts']:
            with self.subTest(q=q):
                r=agents13.execute(None,None,'patient','triage',q,[])
                self.assertEqual(r.get('urgency_level'),1)
                self.assertIn('اورژانس',r['answer'])
        for q in ['قلبم درد نمیکنه','علت درد قلب چیست','ضربان قلبم چنده']:
            self.assertNotEqual((clinical.assess(q) or {}).get('intent'),'chest_pain')

    def test_ask(self):
        case=test_upgrade.Upgrade()
        self.addCleanup(case.doCleanups)
        case.setUp()
        r=case.call('patient','ask',dict(question='برای درد قلب چه پیشنهادی داری؟',chat='',country='IR'))
        self.assertEqual(r['urgency_level'],1)
        self.assertIn('۱۱۵',r['answer'])
        self.assertIn('رانندگی نکنید',r['answer'])
