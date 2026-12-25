"""Import only reviewed, public, structured medical material. Never index patient text."""

import sqlite3, json, os, sys, datetime, tempfile
import re
from difflib import get_close_matches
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


# Accept only words from public question titles and common question words.
QUESTION_WORDS = frozenset("""
سلام لطفا لطفاً ممنون میشه می شود بشه بگید بگی بگویید توضیح دید بده بدی بدید به را رو برای درباره شه نمی نمیشه
مورد چیه چی چه چیست چطور چگونه چرا آیا دارد داره دارند نیست است هست یعنی کدام کدوم
و یا از در با که این آن اون یک هم چه جوری می کند کنن کنم میده نشان نشون میدهد واسه بفرمایید کاربرد داره استفاده
what why how when is are do does a an the about tell explain please and or in of for
""".split())
PRIVATE_WORDS = frozenset("""
من منم خودم اسمم نامم شماره ام پرونده ام داروهام بیمارم دارم خوردم میخورم مصرفم
پدرم مادرم همسرم فرزندم دکترم پزشکم داروم علائمم فشارم کلسترولم
my mine i me we our name phone address
""".split())


def question_terms(text):
    return re.findall(r"[^\W\d_]+", norm(text))


def public_candidates(question):
    terms = question_terms(question)
    if not terms or len(terms) > 24 or re.search(r"\d|[@:/\\]", question):
        return None, []
    if PRIVATE_WORDS.intersection(terms) or not Path(path()).is_file():
        return None, []
    today = datetime.date.today().isoformat()
    with sqlite3.connect(Path(path()).absolute().as_uri() + "?mode=ro", uri=True) as db:
        rows = [
            (alias, item) for alias, raw in db.execute("SELECT q, item FROM faq")
            if (item := json.loads(raw))["expires"] > today
        ]
    vocabulary = set(QUESTION_WORDS)
    for alias, _ in rows:
        vocabulary.update(question_terms(alias))
    corrected = []
    for term in terms:
        if term in vocabulary:
            corrected.append(term)
            continue
        if len(term) < 5:
            return None, []
        matches = get_close_matches(term, sorted(vocabulary - PRIVATE_WORDS), n=2, cutoff=0.83)
        if len(matches) != 1 or matches[0][:2] != term[:2]:
            return None, []
        corrected.append(matches[0])
    keywords = set(corrected) - QUESTION_WORDS
    if not keywords:
        return None, []
    scores = {}
    normalized = " ".join(corrected)
    for alias, item in rows:
        topic = set(question_terms(alias)) - QUESTION_WORDS
        overlap = len(topic & keywords)
        if overlap < min(2, len(keywords)):
            continue
        score = (alias == normalized, overlap / len(topic | keywords), overlap)
        key = (item["source"], item["text"])
        if key not in scores or score > scores[key][0]:
            scores[key] = (score, item)
    matches = sorted(scores.values(), key=lambda entry: entry[0], reverse=True)
    return normalized, [item for _, item in matches[:3] if len(item["text"]) <= 2500]


if __name__ == "__main__":
    build(json.load(sys.stdin), path())
