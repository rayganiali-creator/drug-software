"""Import only reviewed, public, structured medical material. Never index patient text."""

import sqlite3, json, os, sys, datetime, tempfile
import math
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


def fold(text):
    return (
        text.replace("آ", "ا").replace("أ", "ا").replace("إ", "ا")
        .replace("ة", "ه").replace("ؤ", "و").replace("ئ", "ی")
    )


STOP_WORDS = frozenset(fold(word) for word in QUESTION_WORDS)
WEAK_WORDS = frozenset(fold(word) for word in (
    "قرص قرصی دارو دارویی داروها بیماری علامت علائم علایم علائمی علائمش"
    " مشکل مشکلات حالت وضعیت بدن").split())
WEAK_FACTOR = 0.35
SYNONYMS = {
    "تند": ("سریع", "تپش"),
    "تپش": ("ضربان",),
    "ضربان": ("تپش",),
    "میزنه": ("ضربان",),
    "میزند": ("ضربان",),
    "زدن": ("ضربان",),
}
CANDIDATE_LIMIT = 5
_INDEX = {}


def search_terms(text):
    return [fold(term) for term in question_terms(text)]


def index():
    """Load the public bank once and cache it until the database file changes."""
    target = Path(path())
    try:
        stat = target.stat()
        stamp = (str(target), stat.st_ino, stat.st_mtime_ns, datetime.date.today())
    except OSError:
        return None
    if _INDEX.get("stamp") == stamp:
        return _INDEX
    today = datetime.date.today().isoformat()
    with sqlite3.connect(target.absolute().as_uri() + "?mode=ro", uri=True) as db:
        rows = [
            (alias, item) for alias, raw in db.execute("SELECT q, item FROM faq")
            if (item := json.loads(raw))["expires"] > today
        ]
    cards = {}
    for alias, item in rows:
        key = (item["source"], item["text"])
        card = cards.setdefault(key, {"item": item, "alias": set(), "text": set()})
        card["alias"].update(t for t in search_terms(alias) if t not in STOP_WORDS)
    for card in cards.values():
        card["text"] = {
            t for t in search_terms(card["item"]["text"]) if t not in STOP_WORDS
        } - card["alias"]
    vocabulary = {}
    for card in cards.values():
        for token in card["alias"] | card["text"]:
            vocabulary[token] = vocabulary.get(token, 0) + 1
    _INDEX.clear()
    _INDEX.update(
        stamp=stamp,
        cards=list(cards.values()),
        vocabulary=vocabulary,
        tokens=sorted(vocabulary),
    )
    return _INDEX


def related_tokens(term, vocabulary, tokens):
    """Find bank words that match a question word, even with a typo or suffix."""
    if term in vocabulary:
        return [(term, 1.0)]
    found = []
    for known in tokens:
        if len(term) >= 4 and len(known) >= 3 and known in term:
            found.append((known, 0.75))
        elif len(term) >= 3 and len(known) >= 4 and term in known:
            found.append((known, 0.70))
    if found:
        found.sort(key=lambda pair: (abs(len(pair[0]) - len(term)), pair[0]))
        return found[:3]
    close = get_close_matches(term, tokens, n=3, cutoff=0.82)
    return [(match, 0.85) for match in close if match[:2] == term[:2]]


def public_candidates(question, *, local_only=False):
    terms = question_terms(question)
    if not terms or len(terms) > 24 or re.search(r"\d|[@:/\\]", question):
        return None, []
    if PRIVATE_WORDS.intersection(terms):
        return None, []
    state = index()
    if not state:
        return None, []
    vocabulary, tokens, cards = state["vocabulary"], state["tokens"], state["cards"]
    public_terms = []
    keywords = []
    for term in (fold(word) for word in terms):
        if term in STOP_WORDS:
            public_terms.append(term)
            continue
        matches = related_tokens(term, vocabulary, tokens)
        if term in vocabulary:
            public_terms.append(term)
        elif matches:
            public_terms.append(max(matches, key=lambda match: match[1])[0])
        elif local_only:
            continue
        else:
            return None, []
        for extra in SYNONYMS.get(term, ()):
            matches += [(known, 0.9 * weight) for known, weight in related_tokens(extra, vocabulary, tokens)]
        if matches:
            keywords.append((
                term,
                matches,
                max(
                    weight * math.log(1 + len(cards) / (1 + vocabulary[known]))
                    for known, weight in matches
                ),
            ))
    if not keywords:
        return None, []
    total = sum(value for _, _, value in keywords)
    ranked = []
    for card in cards:
        score = 0.0
        matched = 0
        exact = False
        for term, matches, _ in keywords:
            best = 0.0
            for known, weight in matches:
                rarity = weight * math.log(1 + len(cards) / (1 + vocabulary[known]))
                if known in WEAK_WORDS or term in WEAK_WORDS:
                    rarity *= WEAK_FACTOR
                if known in card["alias"]:
                    if known == term:
                        exact = True
                    best = max(best, 1.25 * rarity)
                elif known in card["text"]:
                    best = max(best, 0.8 * rarity)
            if best > 0:
                matched += 1
                score += best
        if not matched:
            continue
        coverage = score / total
        if local_only and matched < 2:
            continue
        if not (exact or matched >= 2 or (matched == 1 and coverage >= 0.25)):
            continue
        ranked.append((score, matched, card["item"]))
    ranked.sort(key=lambda row: (row[0], row[1]), reverse=True)
    candidates = []
    seen = set()
    for _, _, item in ranked:
        key = (item["source"], item["text"])
        if key in seen or len(item["text"]) > 2500:
            continue
        seen.add(key)
        candidates.append(item)
        if len(candidates) == CANDIDATE_LIMIT:
            break
    if not candidates:
        return None, []
    return " ".join(public_terms), candidates


def is_followup(question):
    terms = set(question_terms(question))
    return len(terms) <= 8 and bool(terms & {"اون", "آن", "همون", "همان", "این", "it", "that", "عارضه", "علائمش", "عوارضش", "درمانش", "تداخلاتش", "تداخلش", "پایشش", "کاربردش"})


def sensitive_question(question):
    return bool(re.search(
        r"دوز|مقدار مصرف|منع مصرف|تداخل|چند میلی|چند عدد|\bdose\b|dosage|interaction|contraindication",
        norm(question),
    ))


if __name__ == "__main__":
    build(json.load(sys.stdin), path())
