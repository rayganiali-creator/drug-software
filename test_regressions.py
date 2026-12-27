import io
import json
import os
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from unittest.mock import patch

import server as s


class Demo(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        s.DB = temp.name + "/demo.db"
        s.init()
        self.users = {}
        self.phones = {}
        for i, role in enumerate(s.ROLES):
            phone = f"0900000000{i}"
            code = s.manage("add", phone, role, "داروساز کیان" if i == 2 else role)
            self.phones[role] = phone
            self.users[role] = self.call("login", phone=phone, role=role, code=code)

    def call(self, route, actor=None, expected=200, **body):
        raw = json.dumps(body).encode()
        status = []
        token = self.users[actor]["token"] if actor else ""
        env = {
            "REQUEST_METHOD": "POST",
            "PATH_INFO": "/v1/" + route,
            "REMOTE_ADDR": "127.0.0.1",
            "CONTENT_TYPE": "application/json",
            "CONTENT_LENGTH": str(len(raw)),
            "wsgi.input": io.BytesIO(raw),
            "HTTP_AUTHORIZATION": "Bearer " + token,
        }
        answer = s.application(env, lambda result, headers: status.append(result))
        self.assertEqual(expected, int(status[0].split()[0]))
        return json.loads(answer[0])

    def uid(self, r):
        return self.users[r]["user"]["id"]

    def test_demo_signup_search_and_chat(self):
        account = dict(phone="09000000008", role="patient", name="New demo",
                       code="a-demo-password-strong")
        with patch.dict(os.environ, {"PILOT_DEMO_SIGNUP": "0"}):
            self.call("register", expected=404, **account)
        with patch.dict(os.environ, {"PILOT_DEMO_SIGNUP": "1"}):
            self.call("register", expected=403, **dict(account, role="admin"))
            self.call("register", **account)
            self.call("register", expected=409, **account)
            credentials = {k: account[k] for k in ("phone", "role", "code")}
            self.users["new"] = self.call("login", **credentials)
            for role in ("physician", "pharmacist", "industry", "admin"):
                result = self.call("search", "new", role=role, q=self.phones[role])
                for person in result["people"]:
                    self.assertEqual(person["id"], self.uid(role))
                self.assertTrue(result["people"])
                if role != "admin":
                    self.call("request", "new", peer=self.uid(role))
                    self.call("respond", role, peer=self.uid("new"), accept=True)
                self.call("send", "new", peer=self.uid(role), text="hello", nonce=role)
                self.call("send", role, peer=self.uid("new"), text="reply", nonce="reply")
                thread = self.call("history", "new", peer=self.uid(role))
                self.assertEqual([m["body"] for m in thread["messages"]], ["reply", "hello"])

    def test_access_matrix(self):
        for a in s.ROLES:
            for b in s.ROLES:
                allowed = a != b and "admin" in (a, b)
                searchable = a != b and (allowed or b in s.PUBLIC_ROLES)
                self.assertEqual(
                    bool(self.call("search", a, role=b)["people"]), searchable
                )
                self.call(
                    "history", a, peer=self.uid(b), expected=200 if allowed else 403
                )

    def test_patient_consent_and_phone(self):
        args = (self.phones["patient"],)
        pharmacist = self.phones["pharmacist"]
        s.manage("grant", *args, peer=pharmacist)
        for query in ["كيان", "۰۹۰۰۰۰۰۰۰۰۲", "+989000000002"]:
            people = self.call("search", "patient", role="pharmacist", q=query)[
                "people"
            ]
            self.assertEqual(people, [dict(self.users["pharmacist"]["user"], connected=True)])
            self.assertNotIn("phone", people[0])
        self.assertEqual(
            [], self.call("search", "patient", role="pharmacist", q="09000")["people"]
        )
        self.call(
            "send",
            "patient",
            peer=self.uid("pharmacist"),
            text="سلام",
            nonce="1",
            sender=self.uid("admin"),
        )
        msg = self.call("history", "pharmacist", peer=self.uid("patient"))["messages"][
            0
        ]
        self.assertEqual(msg["sender"], self.uid("patient"))
        self.assertEqual(
            [], self.call("history", "admin", peer=self.uid("patient"))["messages"]
        )
        s.manage("revoke", *args, peer=pharmacist)
        self.call("history", "pharmacist", peer=self.uid("patient"), expected=403)
        self.call(
            "send",
            "patient",
            peer=self.uid("pharmacist"),
            text="سلام",
            nonce="2",
            expected=403,
        )

    def test_sessions(self):
        self.call("search", role="admin", expected=401)
        phone = self.phones["patient"]
        code = s.manage("rotate", phone)
        self.call("login", role="admin", phone=phone, code=code, expected=403)
        self.call("login", role="patient", phone=phone, code="bad", expected=401)
        self.call("search", "patient", role="admin", expected=401)
        self.call("logout", "admin")
        self.call("search", "admin", role="patient", expected=401)
        s.manage("disable", self.phones["industry"])
        self.call("search", "industry", role="admin", expected=401)
        with patch("server.now", return_value=s.now() + s.TTL + 1):
            self.assertEqual(self.call("session", "physician")["user"],
                             self.users["physician"]["user"])
        with patch("server.now", return_value=s.now() + 30 * 86400 + 1):
            self.call("session", "physician", expected=401)

    def test_retries(self):
        args = dict(peer=self.uid("admin"), nonce="a", text="hello")
        with ThreadPoolExecutor(max_workers=4) as pool:
            list(pool.map(lambda _: self.call("send", "industry", **args), range(5)))
        self.assertEqual(
            len(self.call("history", "industry", peer=args["peer"])["messages"]), 1
        )
        args["text"] = "different"
        self.call("send", "industry", expected=409, **args)
        for _ in range(15):
            self.call("send", "industry", expected=429 if _ == 14 else 409, **args)

    def test_full_pilot_and_revoked_device(self):
        for i in range(5):
            s.manage("add", f"0900000001{i}", "physician", "Test")
        with self.assertRaises(ValueError):
            s.manage("add", "09000000099", "patient", "Test")
        s.manage("disable", self.phones["patient"])
        self.call("history", "admin", peer=self.uid("patient"), expected=403)
        self.call("history", "patient", peer=self.uid("admin"), expected=401)

    def test_history_paging(self):
        for group in range(3):
            with patch("server.now", return_value=s.now() + group * 65):
                for index in range(15):
                    i = str(group * 15 + index)
                    self.call(
                        "send", "patient", peer=self.uid("admin"), text=i, nonce=i
                    )
        first = self.call("history", "admin", peer=self.uid("patient"))
        self.assertTrue(first["more"])
        second = self.call(
            "history",
            "admin",
            peer=self.uid("patient"),
            before=first["messages"][-1]["id"],
        )
        self.assertFalse(second["more"])
        self.assertEqual(
            [int(m["body"]) for m in first["messages"] + second["messages"]],
            list(reversed(range(45))),
        )

    def test_no_browser_or_unbounded_body(self):
        env = {
            "REQUEST_METHOD": "POST",
            "CONTENT_TYPE": "application/json",
            "CONTENT_LENGTH": "9000",
        }
        for headers, expected in [
            ({}, 413),
            ({"HTTP_ORIGIN": "https://example.invalid"}, 403),
            ({"CONTENT_TYPE": "text/plain"}, 415),
            ({"QUERY_STRING": "q=x"}, 403),
        ]:
            status = []
            s.application(
                dict(env, **headers), lambda result, headers: status.append(result)
            )
            self.assertEqual(int(status[0].split()[0]), expected)

    def test_care(self):
        path = s.DB + ".source"
        with patch.dict(os.environ, {"MED_SOURCE": path}), patch(
            "server.HTTPSConnection"
        ) as api:
            item = dict(
                text="demo",
                source="unit",
                reviewer="tester",
                approved=True,
                expires="2099-01-01",
            )
            s.knowledge.build(
                dict(
                    faq=[dict(item, questions=["آموزش دارو"])],
                    pairs=[dict(item, drugs=["A", "B"], level="danger")],
                ),
                path,
            )
            self.assertIn(
                "demo", self.call("ask", "patient", question="آموزش دارو؟")["answer"]
            )
            self.assertNotIn(
                "demo",
                self.call("ask", "patient", question="آموزش دارو و فوتبال")["answer"],
            )
            p = dict(
                name="demo",
                status="",
                history="",
                medications=[dict(drug=x, details="{}") for x in "AB"],
            )
            self.call("sync", "patient", profile=p, expected=403)
            self.call("consent", "patient", allow=True)
            self.assertEqual(len(self.call("sync", "patient", profile=p)["alerts"]), 1)
            for r in ["industry", "admin", "physician", "pharmacist"]:
                if r != "admin":
                    s.manage("grant", self.phones["patient"], peer=self.phones[r])
                self.call("care", r, patient=self.uid("patient"), expected=403)
                if r != "admin":
                    self.call("medical_request", r, peer=self.uid("patient"), scope="medications", purpose="medication_review")
                    self.call("medical_respond", "patient", peer=self.uid(r), scope="medications", accept=True)
                    self.assertFalse(self.call("care", r)["alerts"])  # Chart access alone does not permit automatic delivery.
                    self.assertEqual(
                        self.call("care", r, patient=self.uid("patient"))["profile"],
                        {"medications": p["medications"]},
                    )
            s.knowledge.build(
                dict(faq=[], pairs=[dict(item, drugs=["A", "B"], level="review")]), path
            )
            self.assertFalse(self.call("care", "pharmacist")["alerts"])
            self.assertEqual(len(self.call("care", "patient")["alerts"]), 1)
            self.call("share", "patient", peer=self.uid("physician"), allow=False)
            self.call("care", "physician", patient=self.uid("patient"), expected=403)
            self.call("consent", "patient", allow=False)
            self.assertFalse(self.call("care", "pharmacist")["alerts"])
            self.call("ask", "patient", question="داروهای من", expected=403)
            api.assert_not_called()

    def test_source_gate(self):
        with patch.dict(os.environ, {"MED_SOURCE": s.DB + ".kb"}):
            q = dict(
                text="demo",
                source="unit",
                reviewer="test",
                approved=True,
                expires="2099-01-01",
                questions=["A+", "گروه الف"],
            )
            data = dict(faq=[q], pairs=[])
            s.knowledge.build(data, s.knowledge.path())
            for vals in [
                dict(expires="2001-01-01"),
                dict(approved=False),
                dict(reviewer=""),
            ]:
                with self.assertRaises(ValueError):
                    s.knowledge.build(
                        dict(faq=[dict(q, **vals)], pairs=[]), s.knowledge.path()
                    )
            self.assertEqual(s.knowledge.lookup("A-"), [])
            self.assertEqual(s.knowledge.lookup("A+?"), [q])
            self.assertEqual(s.knowledge.lookup("گروه الف؟"), [q])

    def test_pulse_and_record(self):
        path = s.DB + ".kb"
        with patch.dict(os.environ, {"MED_SOURCE": path}):
            s.knowledge.build(
                dict(
                    faq=[],
                    pairs=[
                        dict(
                            drugs=["A", "B"],
                            level="danger",
                            source="unit",
                            reviewer="test",
                            approved=True,
                            expires="2099-01-01",
                            text="test",
                        )
                    ],
                ),
                path,
            )
            for r in ("industry", "admin", "patient"):
                self.call("subscribe", r, enabled=True, expected=403)
            key = self.call("subscribe", "physician", enabled=True)["key"]
            self.users["job"] = {"token": key}
            self.call("care", "job", expected=401)
            self.call("ask", "job", question="my health record", expected=401)
            s.manage("grant", self.phones["patient"], peer=self.phones["physician"])
            self.call("consent", "patient", allow=True)
            chart = dict(
                Conditions=[dict(name="example", status="Active", id="1")],
                Allergies=[dict(substance="sample", severity="Severe", id="2")],
                Symptoms=[],
            )
            p = dict(
                name="demo",
                clinical=chart,
                medications=[dict(drug=x, details="{}") for x in "AB"],
                history="",
                status="",
            )
            self.call("sync", "patient", profile=p)
            self.assertIn(
                "sample (شدید)",
                self.call("ask", "patient", question="حساسیت‌های من")["answer"],
            )
            self.assertIn(
                "example",
                self.call("ask", "patient", question="my health record")["answer"],
            )
            self.call("ask", "physician", question="my health record", expected=403)
            self.call(
                "sync",
                "patient",
                profile=dict(p, clinical=dict(chart, Symptoms=[{}])),
                expected=400,
            )
            self.assertEqual(self.call("pulse", "job"), {"event": ""})
            self.call("medical_request", "physician", peer=self.uid("patient"), scope="medications")
            self.call("medical_respond", "patient", peer=self.uid("physician"), scope="medications", accept=True)
            self.assertEqual(self.call("pulse", "job"), {"event": ""})
            self.call("safety","patient",action="consent",peer=self.uid("physician"),allow=True)
            r = self.call("pulse", "job")
            self.assertEqual(list(r), ["event"])
            self.assertRegex(r["event"], "^[0-9a-f]{64}$")
            self.call("logout", "physician")
            self.assertEqual(self.call("pulse", "job"), r)
            self.call("consent", "patient", allow=False)
            self.assertEqual(self.call("pulse", "job"), {"event": ""})
            self.call("ask", "patient", question="my health record", expected=403)
            with patch.object(s, "now", return_value=s.now() + 31 * 86400):
                self.call("pulse", "job", expected=401)

    def test_ai(self):

        with patch.dict(
            os.environ,
            {
                "AI_URL": "https://example.invalid/v1/chat/completions",
                "AI_KEY": "placeholder",
                "AI_MODEL": "fake",
                "AI_MONTHLY_CALLS": "1",
            },
        ), patch("server.HTTPSConnection") as mock:
            con = mock.return_value
            con.getresponse.return_value.status = 200
            con.getresponse.return_value.read.return_value = (
                b'{"choices":[{"message":{"content":"answer"}}]}'
            )
            self.call("ask", "patient", question="football")
            mock.assert_not_called()
            self.assertEqual(s.suggest("test"), {"answer": "answer"})
            payload = json.loads(con.request.call_args.args[2])
            self.assertEqual(payload["max_tokens"], 160)
            self.assertEqual(
                payload["messages"][-1], {"role": "user", "content": "test"}
            )
            with self.assertRaises(s.Error):
                s.suggest("test")
            self.assertEqual(con.request.call_count, 1)


if __name__ == "__main__":
    unittest.main()
