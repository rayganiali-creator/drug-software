"""Exact ingredient matching for reviewed medication and food pairs."""
import itertools
import re
import cv_evidence as cv
import unicodedata

ALIASES = {
    "warfarin": ["وارفارین", "coumadin"],
    "aspirin": ["آسپرین", "اسپرین", "acetylsalicylic acid"],
    "ibuprofen": ["ایبوپروفن", "ژلوفن"],
    "naproxen": ["ناپروکسن"],
    "diclofenac": ["دیکلوفناک"],
    "clopidogrel": ["کلوپیدوگرل", "plavix", "پلاویکس"],
    "grapefruit juice": ["آب گریپ فروت", "آب گریپ‌فروت"],
}


def normalize(value):
    text = unicodedata.normalize("NFKC", value).casefold().replace("ي", "ی").replace("ك", "ک")
    return " ".join(text.replace("\u200c", " ").split())


for name, data in cv.LABELS.items():
    ALIASES.setdefault(name, []).extend([data["fa"], *cv.EXTRA.get(name, [])])
INDEX = {normalize(label): drug for drug, names in ALIASES.items() for label in [drug, *names]}


def ingredient(value):
    name = normalize(value)
    if name in INDEX:
        return INDEX[name]
    bare = re.sub(r"^(?:قرص|کپسول|tablet|capsule) +", "", name)
    bare = re.sub(r"\s*\d+(?:[.,]\d+)?\s*(?:mg|mcg|میلی گرم|میلیگرم)?$", "", bare).strip()
    return INDEX.get(bare, name)


def starter_rules():
    if cv.active():
        yield from cv.rules()
    for drug in ("aspirin", "ibuprofen", "naproxen", "diclofenac"):
        aspirin = drug == "aspirin"
        yield dict(drugs=["warfarin", drug], level="danger",
                   mechanism="اثر ضدانعقادی همراه با اختلال عملکرد پلاکت یا آسیب گوارشی",
                   outcome="افزایش خطر خونریزی، از جمله خونریزی گوارشی",
                   management="پیش از مصرف همزمان با پزشک یا داروساز هماهنگ کنید. درمان تجویزشده را خودسرانه قطع نکنید.",
                   source="NHS | https://www.nhs.uk/medicines/warfarin/ | https://www.nhs.uk/medicines/" +
                          ("low-dose-aspirin/" if aspirin else "nsaids/"))
    yield dict(drugs=["clopidogrel", "grapefruit juice"], level="review",
               mechanism="احتمال کاهش تبدیل دارو به شکل فعال",
               outcome="احتمال کاهش اثر ضدپلاکتی",
               management="هنگام مصرف کلوپیدوگرل از آب گریپ‌فروت پرهیز کنید و با داروساز مشورت کنید.",
               source="NHS | https://www.nhs.uk/medicines/clopidogrel/common-questions-about-clopidogrel/")


def check(values, rules):
    names = {ingredient(value) for value in values}
    found = []
    covered = set()
    for rule in rules:
        pair = frozenset(map(ingredient, rule["drugs"]))
        if len(pair) != 2 or not pair <= names:
            continue
        covered.add(pair)
        found.append({key: rule[key] for key in (
            "drugs", "level", "mechanism", "outcome", "management", "source", "text", "published"
        ) if key in rule})
    unknown = [list(pair) for pair in itertools.combinations(sorted(names), 2)
               if frozenset(pair) not in covered]
    return {"matches": found, "unknown": unknown}


def describe(rule):
    return "\n".join([" + ".join(rule["drugs"]),
                      "نیازمند توجه فوری" if rule["level"] == "danger" else "نیازمند بررسی",
                      *(rule[key] for key in ("text", "mechanism", "outcome", "management", "source") if rule.get(key))])


_NAMES = re.compile(r"(?<!\w)(?:" + "|".join(re.escape(x) for x in sorted(INDEX,key=len,reverse=True)) + r")(?!\w)")


def mentioned(question):
    text = re.sub(r"[^\w]+", " ", normalize(question))
    return sorted({INDEX[m.group()] for m in _NAMES.finditer(text)})
