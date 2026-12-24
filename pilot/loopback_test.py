"""Ephemeral test fixture. Only binds to loopback. No provider credentials."""

import json
import os
import tempfile
from wsgiref.simple_server import make_server, WSGIRequestHandler
import server


class Quiet(WSGIRequestHandler):
    def log_message(self, *args):
        pass


if __name__ == "__main__":
    os.environ.pop("AI_KEY", None)
    with tempfile.TemporaryDirectory() as d:
        server.DB = d + "/fixture.db"
        server.init()
        p = server.manage("add", "09000000001", "patient", "بیمار")
        f = server.manage("add", "09000000002", "pharmacist", "کیان")
        server.manage("grant", "09000000001", peer="09000000002")
        with make_server(
            "127.0.0.1", 0, server.application, handler_class=Quiet
        ) as http:
            print(json.dumps([http.server_port, p, f]), flush=True)
            http.serve_forever()
