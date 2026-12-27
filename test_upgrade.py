import io
import json
import os
import tempfile
import unittest
from unittest.mock import patch

import knowledge
import server


class Upgrade(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        server.DB = directory.name + "/app.db"
        settings = patch.dict(os.environ, {"MED_SOURCE": directory.name + "/bank.db", "AI_ASSISTANT_DIRECT": "1"})
        settings.start()
        self.addCleanup(settings.stop)
        server.init()
        self.accounts = {}
        for index, role in enumerate(server.ROLES):
            phone = f"0900000000{index}"
            code = server.manage("add", phone, role, role)
            auth = self.call(None, "login", {"phone": phone, "code": code, "role": role})
            self.accounts[role] = auth

    def test_device_sync(self):
        send = lambda path, data={}: self.call("patient", path, data)
        base = send("consent", {"allow": True})["base"]
        profile = dict(name="test", medications=[], history="", status="", journal={"local.taken.2026-01-01": ["A"]})
        version = send("sync", dict(profile=profile, base=base))["base"]
        self.assertNotEqual(base, version)
        self.assertEqual(send("consent", {"allow": True})["base"], version)
        self.assertEqual(send("restore_profile")["profile"], profile)
        self.call("patient", "sync", dict(profile=profile, base=base), 409)
        self.call("patient", "sync", {"profile": profile}, 409)
        self.call("physician", "restore_profile", {}, 403)
        self.assertEqual(send("rename", {"name":"New"})["name"], "New")
        send("consent", {"allow": False})
        self.call("patient", "restore_profile", {}, 403)

    def uid(self, role):
        return self.accounts[role]["user"]["id"]

    def call(self, actor, route, payload=None, expected=200):
        raw = json.dumps(payload or {}).encode()
        response = []
        env = {
            "REQUEST_METHOD": "POST", "PATH_INFO": "/v1/" + route,
            "CONTENT_TYPE": "application/json", "CONTENT_LENGTH": str(len(raw)),
            "REMOTE_ADDR": "127.0.0.1", "wsgi.input": io.BytesIO(raw),
        }
        if actor:
            env["HTTP_AUTHORIZATION"] = "Bearer " + self.accounts[actor]["token"]
        body = b"".join(server.application(env, lambda status, headers: response.append(status)))
        self.assertEqual(int(response[0].split()[0]), expected, (actor, route, body))
        return json.loads(body)

    def test_login_recovers_role_and_restricts_admin_entry(self):
        for role, status in (("patient", 200), ("physician", 200), ("admin", 403)):
            phone = f"0911111111{server.ROLES.index(role)}"
            password = server.manage("add", phone, role, role)
            auth = self.call(None, "login", {"phone": phone, "code": password}, status)
            if status == 200:
                self.assertEqual(auth["user"]["role"], role)
                self.assertEqual(auth["user"]["name"], role)
        self.call(None, "login", {"phone": "09111111114", "code": "invalid"}, 401)

    def test_registration_validates_certificate_without_storing_it(self):
        data = {"phone": "09111111110", "role": "patient", "name": "New patient",
                "code": "example test passphrase", "certificate_number": "not numeric"}
        with patch.dict(os.environ, {"PILOT_DEMO_SIGNUP": "1"}):
            self.call(None, "register", data, 400)
            data["certificate_number"] = "12345"
            self.call(None, "register", data)
        auth = self.call(None, "login", {"phone": data["phone"], "code": data["code"]})
        self.assertNotIn("certificate_number", auth["user"])
        with server.transaction() as db:
            row = db.execute("SELECT * FROM users WHERE id=?", (auth["user"]["id"],)).fetchone()
            self.assertNotIn("12345", tuple(row))

    def test_replies_and_reports(self):
        for role in server.ROLES[:-1]:
            self.call(role, "send", {"peer": self.uid("admin"), "text": "hello", "nonce": "first"})
            mid = self.call("admin", "history", {"peer": self.uid(role)})["messages"][0]["id"]
            self.call("admin", "send", {"peer": self.uid(role), "text": "reply", "reply_to": mid, "nonce": role})
            self.assertEqual(self.call(role, "history", {"peer": self.uid("admin")})["messages"][0]["quote"], "hello")
            self.call("admin", "report", {"message_id": mid})
            self.call(role, "report", {"message_id": mid}, 404)
        self.call("patient", "send", {"peer": self.uid("admin"), "text": "other", "reply_to": mid, "nonce": "new"}, 400)
        self.call("patient", "reports", expected=403)
        self.assertEqual(len(self.call("admin", "reports")["items"]), 4)

    def test_edits_and_deletion(self):
        peer = self.uid("admin")
        self.call("patient","send",{"peer":peer,"nonce":"abc","text":"old"})
        history = lambda: self.call("admin","history",{"peer":self.uid("patient")})["messages"]
        mid = history()[0]["id"]
        edit = {"message_id":mid,"text":"new"}
        self.call("admin","edit_message",edit,404)
        self.call("physician","delete_message",edit,404)
        self.call("patient","edit_message",edit)
        self.assertEqual(history()[0]["body"],"new")
        self.call("admin","send",{"peer":self.uid("patient"),"nonce":"def","text":"ok","reply_to":mid})
        self.assertEqual(history()[0]["quote"],"new")
        self.call("patient","delete_message",edit)
        rows = history()
        self.assertTrue(rows[1]["deleted"])
        self.assertEqual(rows[1]["body"],"")
        self.assertIsNone(rows[0]["quote"])
        self.call("patient","edit_message",edit,404)
        self.call("admin","react",dict(edit,kind="like"),404)
        self.call("physician","rename",{"name":"Doc","affiliation":"Clinic"})
        self.assertEqual(self.call("physician","session")["user"]["affiliation"],"Clinic")

    def test_private_events(self):
        for role in ("admin","physician","pharmacist","industry"):
            self.call(role,"my_events",{},403)
        for _ in range(2):
            self.call("patient","save_event",{"drug":"A","description":"Example"})
        rows = self.call("patient","my_events")["items"]
        self.assertEqual(len(rows),1)
        self.call("patient","delete_event",{"id":rows[0]["id"]})
        self.assertEqual(self.call("patient","my_events")["items"],[])
        self.call("patient","save_event",{"drug":"A","description":"Example"})
        with server.transaction() as db:
            db.execute("UPDATE private_events SET created=0")
        self.assertEqual(self.call("patient","my_events")["items"],[])

    def test_patient_peer_prohibition(self):
        phone = "09000000009"
        code = server.manage("add",phone,"patient","Other Patient")
        self.accounts["other"] = self.call(None,"login",{"phone":phone,"code":code})
        peer = self.uid("other")
        self.assertEqual(self.call("patient","search",{"role":"patient","q":phone})["people"],[])
        self.call("patient","request",{"peer":peer},403)
        with server.transaction() as db:
            db.execute("INSERT INTO grants VALUES(?,?)",(self.uid("patient"),peer))
        self.call("patient","send",{"peer":peer,"text":"blocked","nonce":"1"},403)
        self.call("other","history",{"peer":self.uid("patient")},403)
        self.assertEqual(self.call("physician","search",{"role":"patient","q":"Other"})["people"],[])
        self.assertEqual(self.call("physician","search",{"role":"patient","q":"Other Patient"})["people"][0]["id"],peer)

    def test_two_stage_both_directions(self):
        patient = self.uid("patient")
        self.call("patient","consent",{"allow":True})
        self.call("patient","sync",{"profile":{"name":"P","status":"notes","history":"log",
            "medications":[{"drug":"A","details":'{"doseAmount":"1","secret":"hide"}'}],
            "clinical":{"Conditions":[],"Symptoms":[],"Allergies":[]}}})
        for actor in server.PUBLIC_ROLES:
            peer = self.uid(actor)
            self.call(actor,"request",{"peer":patient})
            self.call(actor,"send",{"peer":patient,"text":"test","nonce":"hello"},403)
            self.call("patient","respond",{"peer":peer,"accept":False})
            self.assertFalse(any(r["peer"]==peer for r in self.call("patient","reviews")["items"]))
            self.call(actor,"request",{"peer":patient})
            self.call("patient","respond",{"peer":peer,"accept":True})
            self.call(actor,"send",{"peer":patient,"text":"test","nonce":"hello"})
            self.call(actor,"care",{"patient":patient},403)
            self.call(actor,"review_reply",{"peer":patient,"fields":["clinical"]},403)
            self.call("patient","review_reply",{"peer":peer,"fields":["age"],"age":999},400)
            if actor=="industry":
                self.call("patient","review_reply",{"peer":peer,"fields":["clinical","medications"]},403)
                self.call("patient","review_reply",{"peer":peer,"fields":["medications"]})
                self.assertEqual(set(self.call(actor,"care",{"patient":patient})["profile"]),{"medications"})
                self.call("patient","review_reply",{"peer":peer,"fields":[],"revoke":True})
                self.call(actor,"care",{"patient":patient},403)
                continue
            self.call("patient","review_reply",{"peer":peer,"fields":["clinical","medications","age","sex","history"],"age":33,"sex":"female"})
            view=self.call(actor,"care",{"patient":patient})["profile"]
            self.assertNotIn("status",view)
            self.assertEqual(view["age"],33)
            self.assertEqual(view["sex"],"female")
            self.assertEqual(view["history"],"log")
            self.assertIn("clinical",view)
            self.assertNotIn("secret",view["medications"][0]["details"])
            self.call("patient","review_reply",{"peer":peer,"fields":[],"revoke":True})
            self.call(actor,"care",{"patient":patient},403)
            self.call("patient","history",{"peer":peer})

    def test_patient_initiates_then_refuses_chart(self):
        p=self.uid("patient")
        for role in server.PUBLIC_ROLES:
            peer=self.uid(role)
            self.call("patient","request",{"peer":peer})
            self.call(role,"respond",{"peer":p,"accept":True})
            self.assertTrue(any(x["peer"]==peer and x["status"]=="pending" for x in self.call("patient","reviews")["items"]))
            self.call("patient","review_reply",{"peer":peer,"fields":[]})
            self.call(role,"care",{"patient":p},403)
            self.call("patient","send",{"peer":peer,"text":"ok","nonce":role})

    def test_interactions(self):
        reply = self.call("patient", "ask", {"question": "آیا وارفارین و آسپرین تداخل دارند؟"})
        self.assertIn("خونریزی", reply["answer"])
        self.assertNotIn("NHS", reply["answer"])
        self.assertIn("NHS", str(reply["sources"]))
        result = self.call("patient", "interactions", {"items": ["وارفارین","aspirin","unknown"]})
        self.assertEqual(len(result["unknown"]), 2)
        self.assertEqual(result["matches"][0]["level"], "danger")
        food = self.call("patient", "interactions", {"items": ["Plavix","آب گریپ فروت"]})
        self.assertEqual(food["matches"][0]["level"], "review")

    def test_chat_and_receipts(self):
        doctor = self.uid("physician")
        patient = self.uid("patient")
        payload = {"peer": doctor, "text": "test message", "nonce": "message-one"}
        self.call("patient", "send", payload, 403)
        self.call("patient", "request", {"peer": doctor})
        self.assertEqual(self.call("physician", "requests")["incoming"][0]["peer"], patient)
        self.call("physician", "respond", {"peer": patient, "accept": False})
        self.call("patient", "send", payload, 403)
        self.call("patient", "request", {"peer": doctor})
        self.call("physician", "respond", {"peer": patient, "accept": True})
        self.call("patient", "send", payload)
        self.call("patient", "send", payload)
        messages = self.call("physician", "history", {"peer": patient})["messages"]
        self.assertEqual(len(messages), 1)
        mid = messages[0]["id"]
        self.call("patient", "receipts", {"peer": doctor, "ids": [mid], "seen": True})
        self.assertIsNone(self.call("patient", "history", {"peer": doctor})["messages"][0]["seen"])
        self.call("physician", "receipts", {"peer": patient, "ids": [mid], "seen": True})
        self.call("pharmacist", "react", {"message_id": mid, "kind": "like"}, 404)
        self.call("physician", "react", {"message_id": mid, "kind": "heart"})
        row = self.call("patient", "history", {"peer": doctor})["messages"][0]
        self.assertIsNotNone(row["seen"])
        self.assertEqual(row["reactions"], {"heart": 1})
        self.assertEqual(self.call("patient", "inbox")["people"][0]["id"], doctor)
        self.call("physician", "block", {"peer": patient, "blocked": True})
        self.call("patient", "send", payload, 403)
        self.call("patient", "request", {"peer": doctor}, 403)
        self.call("patient", "react", {"message_id": mid, "kind": "like"}, 403)

    def test_chat_event_unblocks_on_send(self):
        from concurrent.futures import ThreadPoolExecutor
        import threading
        reached_wait = threading.Event()
        previous_wait = server.CHAT_WAKE.wait

        def signal_wait(*args, **kwargs):
            reached_wait.set()
            return previous_wait(*args, **kwargs)

        with patch.object(server.CHAT_WAKE, "wait", side_effect=signal_wait):
            with ThreadPoolExecutor(max_workers=1) as pool:
                waiter = pool.submit(self.call, "admin", "events", {"revision": 0})
                self.assertTrue(reached_wait.wait(2))
                self.call("patient", "send", {
                    "peer": self.uid("admin"), "text": "Wake event", "nonce": "notify",
                })
                self.assertEqual(waiter.result(timeout=3), {"revision": 1})
        self.assertEqual(self.call("patient", "history", {"peer": self.uid("admin")})["revision"], 1)

    def test_scoped_consent_and_revocation(self):
        p = self.uid("patient")
        self.call("patient", "consent", {"allow": True})
        self.call("patient", "sync", {"profile": {
            "name": "patient", "history": "private log", "status": "private note",
            "medications": [{"drug": "Example", "details": '{"doseAmount":2}'}],
            "clinical": {"Conditions": [], "Allergies": [], "Symptoms": []},
        }})
        self.assertEqual(self.call("admin", "care")["records"], [])
        self.call("admin", "care", {"patient": p}, 403)
        for role in ("physician", "pharmacist", "industry"):
            peer = self.uid(role)
            self.call(role, "care", {"patient": p}, 403)
            self.call(role, "medical_request", {"peer": p, "scope": "medications"}, 403)
            self.call("patient", "request", {"peer": peer})
            self.call(role, "respond", {"peer": p, "accept": True})
            with server.transaction() as db:
                db.execute("INSERT OR IGNORE INTO grants VALUES(?,?)", (p, peer))
                db.execute("INSERT INTO shares VALUES(?,?)", (p, peer))
            self.call(role, "care", {"patient": p}, 403)
            if role == "industry":
                self.call(role, "medical_request", {"peer": p, "scope": "clinical"}, 403)
            self.call(role, "medical_request", {"peer": p, "scope": "medications", "purpose": "medication_review"})
            self.call("patient", "medical_respond", {"peer": peer, "scope": "medications", "accept": False})
            self.call(role, "care", {"patient": p}, 403)
            self.call(role, "medical_request", {"peer": p, "scope": "medications", "purpose": "medication_review"})
            self.call("patient", "medical_respond", {"peer": peer, "scope": "medications", "accept": True})
            view = self.call(role, "care", {"patient": p})
            self.assertEqual(set(view["profile"]), {"medications"})
            if role != "industry":
                self.call(role, "medical_request", {"peer": p, "scope": "clinical"})
                self.call("patient", "medical_respond", {"peer": peer, "scope": "clinical", "accept": True})
                view = self.call(role, "care", {"patient": p})
                self.assertIn("clinical", view["profile"])
                self.call("patient", "medical_revoke", {"peer": peer, "scope": "clinical"})
                self.assertEqual(set(self.call(role, "care", {"patient": p})["profile"]), {"medications"})
            self.call("patient", "medical_revoke", {"peer": peer, "scope": "medications"})
            self.call(role, "care", {"patient": p}, 403)
            self.call(role, "history", {"peer": p})
        actions = {event["action"] for event in self.call("patient", "audit")["events"]}
        self.assertTrue({"medical.denied", "medical.read", "medical.revoked"} <= actions)
        self.call("admin", "audit", expected=403)

    def test_grounded_history_and_privacy(self):
        knowledge.build({"faq": [{
            "questions": ["نوار قلب چیست؟"], "text": "نوار قلب ریتم قلب را ثبت می‌کند.",
            "source": "NHS", "reviewer": "test", "approved": True,
            "expires": "2099-12-31", "published": "2025-01-01",
        }], "pairs": []}, knowledge.path())
        with patch("server.model_completion", return_value='{"ids":[1],"answer":"ثبت ریتم قلب."}') as model:
            reply = self.call("patient", "ask", {"question": "نوار قلب چیست؟"})
            self.assertIn("NHS | 2025-01-01", str(reply["sources"]))
            self.assertEqual(reply["answer"], "ثبت ریتم قلب.")
            self.call("patient", "ask", {"question": "نوار قلب برای علی رضایی چیه؟"})
            self.assertEqual(model.call_count, 1)
        self.assertEqual(len(self.call("patient", "assistant_history")["turns"]), 1)
        self.assertEqual(self.call("physician", "assistant_history")["turns"], [])
        self.call("patient", "assistant_clear")
        self.assertEqual(self.call("patient", "assistant_history")["turns"], [])


if __name__ == "__main__":
    unittest.main()
