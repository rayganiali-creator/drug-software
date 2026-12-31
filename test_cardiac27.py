import json
import os
import unittest
from unittest.mock import patch

import cardiac27
import heart_faq
import server
import test_upgrade


class CardiacLocal(unittest.TestCase):
    setUp = test_upgrade.Upgrade.setUp
    call = test_upgrade.Upgrade.call

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1", AI_SIMPLE_MODEL="gpt-4.1-nano",
                AI_URL="https://example.org/chat", AI_KEY="unit",
                AI_MODEL="deepseek-flash", AI_RESEARCH_MODEL="gpt-4.1-nano",
                AI_SERVICE_CAP="0", AI_ANSWER_TOKENS="256")
    def test_only_deepseek_with_verified_excerpt(self):
        heart_faq.install()
        with server.transaction() as db:
            db.execute("UPDATE ai_policy SET cap=0")
        answer = "وارفارین یک داروی ضدانعقاد است."

        def request(method, path, body, headers):
            payload = json.loads(body)
            self.assertEqual(payload["model"], "deepseek-flash")
            self.assertNotIn("max_tokens", payload)
            evidence = json.loads(payload["messages"][-1]["content"])["evidence"]
            index = next(i for i, excerpt in evidence.items() if "وارفارین" in excerpt)
            response = dict(ids=[int(index)], answer=answer, conflict=False,
                            claims=[dict(sentence=answer, id=int(index), quote=evidence[index][:80])])
            provider = json.dumps(dict(choices=[dict(message=dict(content=json.dumps(response)))]))
            connection.getresponse.return_value.read.return_value = provider.encode()

        with patch.object(server, "HTTPSConnection") as http, patch.object(server.engine16, "collect") as web:
            connection = http.return_value
            connection.request.side_effect = request
            connection.getresponse.return_value.status = 200
            result = self.call("patient", "ask", {"question": "وارفارین چیست؟"})
            self.assertEqual(result["answer"], answer, result)
            self.assertTrue(result["sources"])
            connection.request.assert_called_once()
            web.assert_not_called()

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_no_source_and_url(self):
        with patch.object(server, "model_completion") as model, patch.object(server.verification, "verify") as web:
            result = self.call("patient", "ask", {"question": "کراتوکونوس چیست؟"})
            self.assertTrue(result["limited"])
            self.call("patient", "ask", {"question": "https://example.org/"})
            model.assert_not_called()
            web.assert_not_called()

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_imported_handbook_passage_reaches_assistant(self):
        passage = "MAP ≈ DBP + 1/3(SBP - DBP)"
        text = f"## فصل۱: فشار شریانی متوسط\n{passage}\n"
        with server.transaction() as db:
            cardiac27.handbook17.import_cardiovascular(db, text)
            self.assertEqual(db.execute("SELECT body FROM cardiac_handbook_source").fetchone()[0], text)

        def completion(messages, tokens):
            self.assertEqual(server.engine16.stage.get(), "cardiac_answer")
            evidence = json.loads(messages[-1]["content"])["evidence"]
            index = int(next(i for i, body in evidence.items() if passage in body))
            return json.dumps(dict(ids=[index], answer=passage,
                                   claims=[dict(id=index, sentence=passage, quote=passage)]))

        with patch.object(server, "model_completion", side_effect=completion):
            result = self.call("patient", "ask", {"question": "فرمول فشار شریانی متوسط چیست؟"})
        self.assertIn(passage, result["answer"])
        self.assertIn("مرجع جامع", result["sources"][0])


    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_rejects_unverified_support(self):
        heart_faq.install()
        answer = "وارفارین یک داروی ضدانعقاد است."
        fabricated = dict(ids=[1], answer=answer,
                          claims=[dict(id=1, sentence=answer, quote="نقل قول ساختگی برای آزمون")])
        with patch.object(server, "model_completion", return_value=json.dumps(fabricated)) as model:
            result = self.call("patient", "ask", {"question": "وارفارین چیست؟"})
        self.assertTrue(result["limited"])
        self.assertNotEqual(result["answer"], answer)
        model.assert_called_once()

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_educational_emergency_case_reaches_source_analysis(self):
        passage = "درد فشاری قفسه سینه با انتشار به بازو احتمال سندرم کرونری حاد را مطرح می‌کند."
        with server.transaction() as db:
            cardiac27.handbook17.import_cardiovascular(db, "## فصل۱۶: تریاژ\n" + passage + "\n")

        def completion(messages, tokens):
            request = json.loads(messages[-1]["content"])
            self.assertTrue(request["educational_case"])
            evidence = request["evidence"]
            index = int(next(i for i, body in evidence.items() if passage in body))
            return json.dumps(dict(ids=[index], answer=passage,
                                   claims=[dict(id=index, sentence=passage, quote=passage)]))

        with patch.object(server, "model_completion", side_effect=completion) as model:
            result = self.call("patient", "ask", {
                "question": "کیس آموزشی: بیمار ۶۲ ساله با فشار ۱۶۰/۹۵ درد فشاری قفسه سینه با انتشار به بازو دارد. اقدام چیست؟",
            })
            self.assertEqual(result["answer"], passage, result)
            urgent = self.call("patient", "ask", {"question": "قلبم درد می‌کنه چیکار کنم؟"})
            self.assertEqual(urgent["urgency_level"], 1)
            self.assertIn("۱۱۵", urgent["answer"])
            model.assert_called_once()

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_deepseek_can_search_for_additional_evidence(self):
        initial = "وارفارین یک داروی ضدانعقاد است."
        found = "برای سنجش اثر درمان، پایش INR اهمیت دارد."
        with server.transaction() as db:
            cardiac27.handbook17.import_cardiovascular(db, initial + "\n" + found + "\n")

        def completion(messages, tokens):
            request = json.loads(messages[-1]["content"])
            evidence = request["evidence"]
            if not any(found in line for line in evidence.values()):
                self.assertTrue(request["search_available"])
                return json.dumps({"search": ["پایش INR"]})
            index = int(next(i for i, line in evidence.items() if found in line))
            return json.dumps(dict(ids=[index], answer=found,
                                   claims=[dict(id=index, sentence=found, quote=found)]))

        with patch.object(server, "model_completion", side_effect=completion) as model:
            result = self.call("patient", "ask", {"question": "وارفارین چیست؟"})
            self.assertEqual(result["answer"], found, result)
            self.assertEqual(model.call_count, 2)
