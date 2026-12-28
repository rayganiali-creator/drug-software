import os
from pathlib import Path
import unittest
import handbook17 as guide
import test_upgrade


class Guide(unittest.TestCase):
    def test_rank_only(self):
        rows=[dict(text='دیابت'),dict(text='نارسایی قلبی')]
        self.assertEqual(guide.rerank('نارسایی قلبی',rows),rows[::-1])
        self.assertEqual(guide.rerank('unrelated',rows),rows)
        self.assertEqual(guide.rerank('نارسایی قلبی',[]),[])

    def test_authorization(self):
        case=test_upgrade.Upgrade()
        self.addCleanup(case.doCleanups)
        case.setUp()
        case.call('patient','handbook',{},403)
        case.call('admin','handbook',{'action':'import','text':'invalid'},400)
        self.assertEqual(case.call('admin','handbook')['count'],0)
        if os.getenv('GUIDE17_FILE'):
            text=Path(os.environ['GUIDE17_FILE']).read_text()
            self.assertEqual(guide.fit(text),guide.model())
            for _ in range(2):
                self.assertEqual(case.call('admin','handbook',dict(action='import',text=text))['count'],100)
            for i,q in enumerate(['پرفشاری خون','کرونری','نارسایی قلبی','آریتمی','احیا','تریاژ','وارفارین','مسمومیت'],1):
                self.assertIn(i,[r['section'] for r in case.call('admin','handbook',dict(query=q))['hits']])
