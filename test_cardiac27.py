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

    @patch.dict(os.environ, AI_CARDIAC_LOCAL="1")
    def test_local_draft_then_polish(self):
        heart_faq.install()
        draft = "وارفارین یک داروی ضدانعقاد است."
        polished = "وارفارین از داروهای ضدانعقاد است."
        stages = []

        def completion(messages, tokens):
            stages.append(server.engine16.stage.get())
            if len(stages) == 1:
                evidence = json.loads(messages[-1]["content"])["evidence"]
                index = next(i for i, body in evidence.items() if "وارفارین" in body)
                return json.dumps(dict(ids=[int(index)], answer=draft, conflict=False))
            self.assertEqual(messages[-1]["content"], draft)
            return polished

        with patch.object(server, "model_completion", side_effect=completion), patch.object(server.engine16, "collect") as web:
            result = self.call("patient", "ask", {"question": "وارفارین چیست؟"})
            self.assertEqual(result["answer"], polished, result)
            self.assertTrue(result["sources"])
            self.assertEqual(stages, ["cardiac_draft", "cardiac_polish"])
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
            if server.engine16.stage.get() == "cardiac_draft":
                evidence = json.loads(messages[-1]["content"])["evidence"]
                index = next(i for i, body in evidence.items() if passage in body)
                return json.dumps(dict(ids=[int(index)], answer=passage))
            return passage

        with patch.object(server, "model_completion", side_effect=completion):
            result = self.call("patient", "ask", {"question": "فرمول فشار شریانی متوسط چیست؟"})
        self.assertIn(passage, result["answer"])
        self.assertIn("مرجع جامع", result["sources"][0])
