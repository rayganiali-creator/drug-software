"""Private operator CLI. Ingestion creates drafts, publication requires review."""
import argparse
import datetime
import json
from pathlib import Path
import sqlite3
import subprocess
import urllib.parse
import urllib.request

import knowledge
import import_references


def draft(source):
    if source.startswith("fda:"):
        name = source[4:]
        if not name or not all(c.isalpha() or c in " -" for c in name):
            raise ValueError("Expected a generic ingredient name")
        query = urllib.parse.urlencode({"search": f'openfda.generic_name:"{name}"', "limit": 3})
        with urllib.request.urlopen("https://api.fda.gov/drug/label.json?" + query, timeout=20) as response:
            payload = json.loads(response.read(8_000_000))
        for label in payload["results"]:
            sections = {k: v for k, v in label.items() if isinstance(v, list)}
            yield {"document_id": label["set_id"], "version": label["version"],
                   "effective_time": label["effective_time"], "product": label.get("openfda", {}),
                   "sections": sections, "approved": False}
    else:
        text = subprocess.run(["pdftotext", "-layout", str(Path(source).resolve()), "-"],
                              check=True, capture_output=True, timeout=60).stdout.decode()
        if not text.strip():
            raise ValueError("No text layer in PDF")
        for page, body in enumerate(text.split("\f"), 1):
            if body.strip():
                yield {"section": f"page {page}", "text": body, "approved": False}


def retire(document_id, version):
    target = Path(knowledge.path()).resolve()
    with sqlite3.connect(target.as_uri() + "?mode=ro", uri=True) as db:
        data = {}
        removed = 0
        for group, query in (("faq", "SELECT DISTINCT item FROM faq"), ("pairs", "SELECT item FROM pairs")):
            data[group] = []
            for (raw,) in db.execute(query):
                item = json.loads(raw)
                if item.get("document_id") == document_id and item.get("version") == version:
                    removed += 1
                elif item["expires"] > datetime.date.today().isoformat():
                    data[group].append(item)
    if not removed:
        raise ValueError("Document version not found")
    knowledge.build(data, str(target))
    return removed


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=["draft", "publish", "retire"])
    parser.add_argument("source")
    parser.add_argument("--version")
    args = parser.parse_args()
    if args.action == "draft":
        print(json.dumps(list(draft(args.source)), ensure_ascii=False, indent=2))
    elif args.action == "publish":
        with open(args.source, encoding="utf-8") as file:
            print(import_references.import_references(file))
    else:
        if not args.version:
            parser.error("--version is required")
        print(retire(args.source, args.version))
