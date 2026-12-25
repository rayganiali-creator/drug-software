"""Install public heart-health FAQs without replacing existing entries."""
import datetime
import json
import sqlite3
from pathlib import Path

import knowledge

FAQS = [
    (
        ["فشار خون بالا چه علائمی دارد؟", "آیا فشار خون بالا علامت دارد؟"],
        "فشار خون بالا معمولاً علامتی ندارد. برای فهمیدن اینکه فشار خون بالاست، باید آن را اندازه‌گیری کرد. فشار خون بالا خطر بعضی مشکلات، از جمله بیماری قلبی و کلیوی، را افزایش می‌دهد.",
        "high-blood-pressure",
    ),
    (
        ["کلسترول بالا چه علائمی دارد؟", "چطور بفهمم کلسترولم بالاست؟"],
        "کلسترول بالا معمولاً علامتی ندارد. بالا بودن کلسترول با آزمایش خون مشخص می‌شود.",
        "high-cholesterol",
    ),
    (
        ["آیا فیبریلاسیون دهلیزی همیشه علامت دارد؟", "فیبریلاسیون دهلیزی ممکن است بی علامت باشد؟"],
        "فیبریلاسیون دهلیزی گاهی هیچ علامتی ندارد. ممکن است هنگام معاینهٔ معمول یا آزمایش برای مشکل دیگری شناسایی شود.",
        "atrial-fibrillation",
    ),
    (
        ["علائم نارسایی قلبی چیست؟", "نارسایی قلبی چه علائمی دارد؟"],
        "تنگی نفس، خستگی یا ضعف زیاد، سرفه در شب و ورم اندام‌های پایین بدن از علائم احتمالی نارسایی قلبی هستند. تشخیص علت این علائم نیاز به ارزیابی پزشکی دارد.",
        "heart-failure",
    ),
]


def install():
    target = Path(knowledge.path()).resolve()
    data = {"faq": [], "pairs": []}
    if target.is_file():
        with sqlite3.connect(target.as_uri() + "?mode=ro", uri=True) as db:
            today = datetime.date.today().isoformat()
            for group, query in (
                ("faq", "SELECT DISTINCT item FROM faq"),
                ("pairs", "SELECT item FROM pairs"),
            ):
                for (raw,) in db.execute(query):
                    item = json.loads(raw)
                    if item["expires"] > today:
                        data[group].append(item)

    aliases = {knowledge.norm(q) for item in data["faq"] for q in item["questions"]}
    added = 0
    for questions, text, slug in FAQS:
        new_questions = [q for q in questions if knowledge.norm(q) not in aliases]
        if not new_questions:
            continue
        data["faq"].append({
            "questions": new_questions,
            "text": text,
            "source": f"NHS | https://www.nhs.uk/conditions/{slug}/",
            "reviewer": "بازبینی منبع NHS برای دمو",
            "expires": "2027-12-31",
            "approved": True,
        })
        added += len(new_questions)

    if added:
        knowledge.build(data, str(target))
    print(f"Added {added} heart-health questions.")


if __name__ == "__main__":
    install()
