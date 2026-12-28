import os
import unittest
from unittest.mock import patch
from datetime import datetime, timezone
import knowledge
import server
import source_manager
import test_upgrade


class Quota(unittest.TestCase):
    setUp = test_upgrade.Upgrade.setUp
    call = test_upgrade.Upgrade.call

    @patch.dict(os.environ, AI_URL="https://example.org/chat", AI_MODEL="test", AI_KEY="test")
    @patch("server.HTTPSConnection")
    def test_last_call(self, http):
        os.environ.pop("AI_MONTHLY_CALLS", None)
        knowledge.build(dict(faq=[], pairs=[]), knowledge.path())
        key = "ai:" + datetime.now(timezone.utc).strftime("%Y-%m")
        with server.transaction() as db:
            db.execute("INSERT INTO limits VALUES(?,999,?)", (key,server.now()+600))
        res = http.return_value.getresponse.return_value
        res.status = 200
        res.read.return_value = b'{"choices":[{"message":{"content":"ok"}}]}'
        self.assertEqual(server.model_completion([],10),"ok")
        with self.assertRaises(server.Error) as error:
            server.model_completion([],10)
        self.assertEqual(error.exception.status,429)
        self.assertEqual(http.call_count,1)
        stats = self.call("admin","assistant_sources",{})
        self.assertEqual((stats["monthly_cap"],stats["used"],stats["remaining"]),(1000,1000,0))

    def test_config(self):
        for value, expected in [("400",400),("600",600),("800",800),("801",801),("1000",1000),("1001",1000),("0",0),("oops",0)]:
            with patch.dict(os.environ,AI_MONTHLY_CALLS=value):
                self.assertEqual(source_manager.monthly_cap(),expected)
