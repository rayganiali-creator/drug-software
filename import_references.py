"""Install a reviewed public reference package from a private server file."""
import datetime
import hashlib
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
        if not row.get("license_basis", "").strip() or row.get("storage_permitted") is not True:
            raise ValueError("Document the license and confirm storage rights before publication")
        version = str(row.get("version") or published.isoformat())
        result.append(dict(
            document_id=row.get("document_id") or hashlib.sha256(url.encode()).hexdigest()[:20],
            version=version, section=row.get("section", ""), authors=row.get("authors", []),
            license_basis=row["license_basis"], updated=today.isoformat(), tags=row.get("tags", []),
            specialty=row.get("specialty", "general"),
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
    for entry in entries:
        for old in data["faq"]:
            if old.get("document_id") != entry["document_id"]:
                continue
            if old.get("published", "") > entry["published"]:
                raise ValueError("Cannot replace a newer document")
            if old["text"] == entry["text"] and old.get("version") == entry["version"]:
                raise ValueError("Duplicate passage")
            if old.get("version") != entry["version"]:
                raise ValueError("Retire the previous version before changing document versions")
    incoming = {
        (entry["source"].rsplit(" | ", 1)[-1],
         frozenset(knowledge.norm(q) for q in entry["questions"]))
        for entry in entries
    }
    aliases = {q for _, headings in incoming for q in headings}
    retained = []
    for entry in data["faq"]:
        headings = frozenset(knowledge.norm(q) for q in entry["questions"])
        if (entry["source"].rsplit(" | ", 1)[-1], headings) in incoming:
            continue
        if aliases.intersection(headings):
            raise ValueError("A heading already exists for a different source or set of headings.")
        retained.append(entry)
    data["faq"] = retained
    data["faq"].extend(entries)
    knowledge.build(data, str(target))
    return len(entries)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python import_references.py /data/reviewed-references.json")
    with Path(sys.argv[1]).open(encoding="utf-8") as file:
        print(f"Imported {import_references(file)} reviewed public passages.")
