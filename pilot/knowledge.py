"""Import only reviewed, public, structured medical material. Never index patient text."""

import sqlite3, json, os, sys, datetime, tempfile
from pathlib import Path


def norm(s):
    return (
        " ".join(
            s.lower().replace("ي", "ی").replace("ك", "ک").replace("\u200c", " ").split()
        )
        .rstrip("؟?")
        .strip()
    )


def path():
    return os.getenv("MED_SOURCE", "/var/lib/medpilot/medical_knowledge.db")


def build(data, target):
    seen = set()
    with tempfile.TemporaryDirectory(dir=Path(target).parent) as tmp:
        dest = Path(tmp) / "new.db"
        with sqlite3.connect(dest) as c:
            c.execute("CREATE VIRTUAL TABLE faq USING fts5(q, item UNINDEXED)")
            c.execute("CREATE TABLE pairs(item TEXT)")
            for group in ("faq", "pairs"):
                for item in data[group]:
                    if (
                        item.get("approved") is not True
                        or not item["source"].strip()
                        or not item["reviewer"].strip()
                        or datetime.date.fromisoformat(item["expires"])
                        <= datetime.date.today()
                    ):
                        raise ValueError("Review required")
                    raw = json.dumps(item, ensure_ascii=False)
                    if len(raw.encode()) > 4096 or not item["text"].strip():
                        raise ValueError("Invalid excerpt")
                    if group == "faq":
                        if (
                            not isinstance(item["questions"], list)
                            or not item["questions"]
                        ):
                            raise ValueError("Missing aliases")
                        for alias in item["questions"]:
                            q = norm(alias)
                            if not q or q in seen:
                                raise ValueError("Ambiguous question")
                            seen.add(q)
                            c.execute("INSERT INTO faq VALUES(?,?)", (q, raw))
                    else:
                        a, b = item["drugs"]
                        if (
                            not a.strip()
                            or not b.strip()
                            or a.casefold() == b.casefold()
                            or item["level"] not in ("review", "danger")
                        ):
                            raise ValueError("Invalid rule")
                        c.execute("INSERT INTO pairs VALUES(?)", (raw,))
        c.close()
        dest.chmod(0o600)
        os.replace(dest, target)


def lookup(q=None):
    if not Path(path()).is_file():
        return []
    with sqlite3.connect(Path(path()).absolute().as_uri() + "?mode=ro", uri=True) as c:
        if q is None:
            rows = c.execute("SELECT item FROM pairs")
        elif norm(q):
            rows = c.execute(
                "SELECT item FROM faq WHERE faq MATCH ? AND q=? ORDER BY bm25(faq) LIMIT 1",
                ('"' + norm(q).replace('"', '""') + '"', norm(q)),
            )
        else:
            return []
        return [
            i
            for (raw,) in rows
            if (i := json.loads(raw))["expires"] > datetime.date.today().isoformat()
        ]


if __name__ == "__main__":
    build(json.load(sys.stdin), path())
