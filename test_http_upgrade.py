import concurrent.futures
import json
import os
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from socketserver import ThreadingMixIn
from unittest.mock import patch
from wsgiref.simple_server import WSGIServer, make_server

import server


class ThreadedServer(ThreadingMixIn, WSGIServer):
    daemon_threads = True


class HttpUpgrade(unittest.TestCase):
    def test_browser_and_mobile_message_same_database(self):
        origin = "https://medsmarter.example"
        with tempfile.TemporaryDirectory() as work, patch.dict(os.environ, {"PILOT_WEB_ORIGIN": origin}):
            server.DB = work + "/http.db"
            server.init()
            codes = {
                "patient": server.manage("add", "09000000001", "patient", "Patient"),
                "physician": server.manage("add", "09000000002", "physician", "Physician"),
            }
            with make_server("127.0.0.1", 0, server.application, server_class=ThreadedServer) as httpd:
                runner = threading.Thread(target=httpd.serve_forever)
                runner.start()
                try:
                    def post(path, body, headers=None, status=200):
                        request = urllib.request.Request(
                            f"http://127.0.0.1:{httpd.server_port}/v1/{path}",
                            data=json.dumps(body).encode(),
                            headers={"Content-Type": "application/json", **(headers or {})},
                        )
                        try:
                            result = urllib.request.urlopen(request, timeout=14)
                        except urllib.error.HTTPError as error:
                            result = error
                        with result:
                            self.assertEqual(result.status, status)
                            return json.load(result), result.headers

                    browser, response = post(
                        "login", {"phone": "09000000001", "role": "patient",
                                  "code": codes["patient"], "browser_session": True},
                        {"Origin": origin},
                    )
                    self.assertNotIn("token", browser)
                    cookie = response["Set-Cookie"]
                    self.assertIn("HttpOnly", cookie)
                    self.assertIn("Secure", cookie)
                    web = {"Origin": origin, "Cookie": cookie.split(";")[0]}
                    mob, _ = post("login", {"phone": "09000000002", "role": "physician", "code": codes["physician"]})
                    mobile = {"Authorization": "Bearer " + mob["token"]}
                    self.assertEqual(post("session", {}, web)[0]["user"]["role"], "patient")
                    post("session", {}, dict(web, Origin="https://other.example"), 403)
                    doctor = mob["user"]["id"]
                    patient = browser["user"]["id"]
                    post("request", {"peer": doctor}, web)
                    post("respond", {"peer": patient, "accept": True}, mobile)
                    with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
                        event = pool.submit(post, "events", {"revision": 0}, web)
                        post("send", {"peer": patient, "text": "Stable message", "nonce": "demo-1"}, mobile)
                        self.assertEqual(event.result(timeout=3)[0]["revision"], 1)
                    history, _ = post("history", {"peer": doctor}, web)
                    mid = history["messages"][0]["id"]
                    self.assertEqual(history["messages"][0]["body"], "Stable message")
                    post("receipts", {"peer": doctor, "ids": [mid], "seen": True}, web)
                    post("react", {"message_id": mid, "kind": "like"}, web)
                    row = post("history", {"peer": patient}, mobile)[0]["messages"][0]
                    self.assertIsNotNone(row["seen"])
                    self.assertEqual(row["reactions"], {"like": 1})
                    post("logout", {}, web)
                    post("session", {}, web, 401)
                finally:
                    httpd.shutdown()
                    runner.join()
