"""Single persistent volume, single instance, TLS terminated at the platform."""

import os, sqlite3, time, threading, json
import mimetypes
from pathlib import Path
import server, knowledge, evidence_store
from heart_faq import install


def purge():
    stamp = server.now()
    with server.transaction() as db:
        for table, column, ttl in [
            ("devices", "expires", 0),
            ("sessions", "expires", 0),
            ("private_events", "created", 604800),
            ("profiles", "updated", 604800),
            ("messages", "created", 2592000),
            ("assistant_turns", "created", 2592000),
            ("limits", "until_ts", 0),
        ]:
            db.execute(f"DELETE FROM {table} WHERE {column}<=?", (stamp - ttl,))


def setup():
    root = Path(server.DB).parent
    if (
        not root.is_absolute()
        or not root.is_dir()
        or root != Path(knowledge.path()).parent
    ):
        raise RuntimeError("Mount a writable persistent volume for both databases")
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE VIRTUAL TABLE sanity USING fts5(title)")
    if not Path(knowledge.path()).is_file():
        install()
    server.init()
    notes = Path(__file__).with_name("cardiac_handbook_notes.md")
    if server.cardiac27.enabled() and notes.is_file():
        with server.transaction() as db:
            exists = db.execute("SELECT 1 FROM sqlite_master WHERE name='cardiac_handbook_source'").fetchone()
            version = db.execute("SELECT version FROM cardiac_handbook_source WHERE id=1").fetchone() if exists else None
            if version is None or version[0] in ("7ad92dd05cc6bd44406882fc2c1d88733572b9aef12e732f29ba80952e4e1abd", "df0a6e65cccc1f7cd3bfc777ec56b5b1cb0b47720b935ba6235008e4fe81bc18", "5b303b5833cbf6fdaf18961c1b824e35fb31bad9fc37f381d433d84aa9e56055", "2256e61c4e6a75ab80b64b864285910aa87ffa30a6d3dc9b07db6aab7316a762", "513a13bb84d52aaa436eee3e3fd496f2846bcb1702cffca5b9232001fbfed633", "f4b57134ad87e6cffc5a3fae12477f48e8c986294ad04eee4b171d9c9bd3c84d", "e39f52300ff62ac308eb4bc1b077507332c5d0790aefb88eea0f8af11438fcf3", "88a4dcbbc1461512554b8ea7e4683edfb35a81aff8f472c2bf01c987b898a166", "6c46a7b45ca944f9cea10faa0102733027d9469a5c6fd2d08435b6cabee77df6"):
                server.cardiac27.handbook17.import_cardiovascular(db, notes.read_text(encoding="utf-8"))
    evidence_store.setup()
    purge()


def scheduler():
    while True:
        try:
            with server.transaction() as db:
                patients=[r[0] for r in db.execute("SELECT uid FROM profiles JOIN users ON id=uid WHERE enabled AND data IS NOT NULL")]
            for uid in patients:
                try:
                    with server.transaction() as db:
                        server.safety.process(db,uid,server.now())
                except (ValueError,TypeError,KeyError,sqlite3.Error):
                    print("Safety evaluation deferred",flush=True)
        except sqlite3.Error:
            print("Scheduler deferred",flush=True)
        time.sleep(60)


def worker():
    while True:
        time.sleep(3600)
        try:
            purge()
            if os.getenv("MED_AUTO_SYNC","1")=="1":
                evidence_store.schedule()
        except sqlite3.Error:
            print("Retention cleanup failed", flush=True)


def application(env, start):
    if env.get("PATH_INFO") == "/healthz" and env.get("REQUEST_METHOD") == "GET":
        with server.transaction() as db:
            db.execute("SELECT id FROM users LIMIT 1")
        start("200 OK", [("Content-Type", "text/plain"), ("Cache-Control", "no-store")])
        return [b"ok"]
    path = env.get("PATH_INFO", "")
    if env.get("REQUEST_METHOD") == "GET" and path == "/version":
        start("200 OK", [("Content-Type", "application/json"), ("Cache-Control", "no-store")])
        return [json.dumps(dict(release="care-cardiac-v40",
                                google_search_configured=not server.cardiac27.enabled() and server.google25.enabled(),
                                deepseek_web_configured=not server.cardiac27.enabled() and server.native24.enabled(),
                                monthly_questions=None if server.cardiac27.enabled() else server.source_manager.monthly_cap())).encode()]
    if env.get("REQUEST_METHOD") in ("GET", "HEAD") and not path.startswith("/v1/"):
        root = Path(__file__).with_name("web").resolve()
        target = (root / (path.lstrip("/") or "index.html")).resolve()
        if target.is_relative_to(root) and target.is_file():
            content_type = mimetypes.guess_type(target.name)[0] or "application/octet-stream"
            if target.suffix == ".wasm":
                content_type = "application/wasm"
            start("200 OK", [
                ("Content-Type", content_type),
                ("Content-Length", str(target.stat().st_size)),
                ("Cache-Control", "no-cache"),
                ("X-Content-Type-Options", "nosniff"),
            ])
            if env["REQUEST_METHOD"] == "HEAD":
                return []
            stream = target.open("rb")
            if "wsgi.file_wrapper" in env:
                return env["wsgi.file_wrapper"](stream, 65536)
            with stream:
                return [stream.read()]
    env.pop("HTTP_X_REAL_IP", None)
    return server.application(env, start)


def create():
    setup()
    threading.Thread(target=server.agents13.run,args=(server,),daemon=True).start()
    threading.Thread(target=scheduler,daemon=True).start()
    threading.Thread(target=worker, daemon=True).start()
    return application


if __name__ == "__main__":
    port = int(os.getenv("PORT", "8080"))
    if not 1024 <= port <= 65535:
        raise ValueError("Invalid port")
    os.execvp(
        "gunicorn",
        [
            "gunicorn",
            "--bind",
            f"0.0.0.0:{port}",
            "--workers",
            "1",
            "--threads",
            "24",
            "--timeout",
            "190",
            "--limit-request-line",
            "1024",
            "--limit-request-fields",
            "32",
            "cloud:create()",
        ],
    )
