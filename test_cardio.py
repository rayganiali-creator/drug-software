import json
import unittest
from unittest.mock import patch
import cv_evidence as cv
import interactions
import test_upgrade


class Cardio(unittest.TestCase):
    setUp = test_upgrade.Upgrade.setUp
    call = test_upgrade.Upgrade.call

    def ask(self, q, role="patient"):
        return self.call(role, "ask", {"question": q})

    def test_inventory(self):
        for n, label in cv.LABELS.items():
            self.assertIn(n, interactions.mentioned(label["fa"]))
            self.assertTrue(label["set_id"] and label["published"] and label["sections"])
            for key, _, kind in cv.INTENTS:
                cv.drug_evidence(n, kind)
        for k, names, _ in cv.TOPICS:
            self.assertIn(k, cv.SOURCES)
            self.assertTrue(cv.topic_evidence(names[0])[1])
        pairs = set()
        for rule in cv.rules():
            pair = frozenset(rule["drugs"])
            self.assertTrue(pair <= interactions.INDEX.keys(), pair)
            self.assertNotIn(pair, pairs)
            pairs.add(pair)

    @patch("server.model_completion")
    def test_triage(self, model):
        for text in ("فشارم ۱۸ روی ۱۲", "فشارم ۱۸۰/۱۲۰", "فشارم ۱۸", "درد قفسه سینه دارم", "باردارم فشارم ۱۶ روی ۱۱"):
            self.assertIn("اورژانس", self.ask(text)["answer"])
        self.assertIsNone(cv.emergency("قرص فشار لوزارتان ۵۰ و آملودیپین ۵"))
        model.assert_not_called()

    @patch("server.model_completion")
    def test_pairs(self, model):
        self.assertIn("کلیه", self.ask("لوزارتان با ژلوفن مشکلی داره؟")["answer"])
        self.assertIn("ممنوع", self.ask("تداخل نیتروگلیسیرین و سیلدنافیل")["answer"])
        self.assertEqual(self.ask("تداخل آملودیپین و لوزارتان")["answer"], cv.MISSING)
        model.assert_not_called()

    @patch("server.model_completion")
    def test_roles(self, model):
        model.return_value = json.dumps(dict(ids=[1], answer="فشار خون بالا اغلب علامتی ندارد."))
        for role in ("patient", "physician", "pharmacist"):
            response = self.ask("علائم فشار خون بالا چیه؟", role)
            self.assertIn("nice.org.uk", str(response.get("sources")))
            self.assertIn("علامتی", response["answer"])
        self.assertEqual(model.call_count, 3)

    @patch("server.model_completion")
    def test_history(self, model):
        model.return_value = json.dumps(dict(ids=[1], answer="لوزارتان برای درمان فشار خون بالا به کار می‌رود."))
        self.assertIn("openFDA", str(self.ask("لوزارتان برای چی خوبه؟")))
        model.return_value = json.dumps(dict(ids=[1], answer="سرگیجه ممکن است رخ دهد."))
        self.ask("عوارضش چیه؟")
        self.assertIn("adverse_reactions", str(model.call_args))
        self.assertEqual(model.call_count, 2)

    @patch("server.model_completion")
    def test_abstain(self, model):
        for q in ("دوز لوزارتان چقدره؟", "لوزارتان برای سرطان", "لوزارتان برای علی رضایی چیه؟"):
            self.assertEqual(self.ask(q)["answer"], cv.MISSING)
        model.assert_not_called()
        for ids, text in [([], ""), ([92], "غلط"), ([1], "۵۰ میلیگرم")]:
            model.return_value = json.dumps(dict(ids=ids, answer=text))
            self.assertEqual(self.ask("عوارض لوزارتان")["answer"], cv.MISSING)
