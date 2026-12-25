"""Install a reviewed public reference package from a private server file."""
import datetime
import json
import sqlite3
import sys
from pathlib import Path

import knowledge


def package(file):
    entries = json.load(file)
    today = datetime.date.today()
    if not isinstance(entries, list) or not entries or len(entries) > 500:
        raise ValueError("Expected 1 to 500 reviewed reference passages")
    result = []
    for row in entries:
        title = row["title"].strip()
        url = row["url"].strip()
        published = datetime.date.fromisoformat(row["published"])
        if not title or not url.startswith("https://") or published > today:
            raise ValueError("Invalid public reference metadata")
        result.append(dict(
            questions=row["headings"], text=row["text"], source=f"{title} | {url}",
            reviewer=row["reviewer"], expires=row["expires"], approved=row["approved"],
            published=published.isoformat(),
        ))
    return result


def import_references(file):
    entries = package(file)
    target = Path(knowledge.path()).resolve()
    data = {"faq": [], "pairs": []}
    if target.is_file():
        with sqlite3.connect(target.as_uri() + "?mode=ro", uri=True) as db:
            today = datetime.date.today().isoformat()
            for group in data:
                query = "SELECT DISTINCT item FROM faq" if group == "faq" else "SELECT item FROM pairs"
                data[group] = [item for (raw,) in db.execute(query)
                               if (item := json.loads(raw))["expires"] > today]
    aliases = {knowledge.norm(q) for entry in entries for q in entry["questions"]}
    for entry in data["faq"]:
        if aliases.intersection(knowledge.norm(q) for q in entry["questions"]):
            raise ValueError("A heading already exists in the bank. Use a unique heading.")
    data["faq"].extend(entries)
    knowledge.build(data, str(target))
    return len(entries)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python import_references.py /data/reviewed-references.json")
    with Path(sys.argv[1]).open(encoding="utf-8") as file:
        print(f"Imported {import_references(file)} reviewed public passages.")
