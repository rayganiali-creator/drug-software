"""Optional SQLite vector index for published passages only."""
import hashlib
import json
import math
import os
from pathlib import Path
import sqlite3
import urllib.request
from urllib.parse import urlsplit


def embed(text):
    endpoint = os.environ["MED_EMBED_URL"]
    model = os.environ["MED_EMBED_MODEL"]
    url = urlsplit(endpoint)
    if url.scheme != "https" or not url.hostname or url.username or url.query:
        raise ValueError("Invalid embedding service URL")
    request = urllib.request.Request(endpoint, data=json.dumps({"model": model, "input": text}).encode(),
        headers={"Authorization": "Bearer " + os.environ["MED_EMBED_KEY"], "Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=6) as response:
        vector = json.loads(response.read(500000))["data"][0]["embedding"]
    length = math.hypot(*vector)
    if not length or not math.isfinite(length):
        raise ValueError("Invalid embedding")
    return [v / length for v in vector]


def key(item):
    return hashlib.sha256(json.dumps(item, sort_keys=True).encode()).hexdigest()


def build(path, cards):
    with sqlite3.connect(str(path) + ".vectors") as db:
        db.execute("CREATE TABLE IF NOT EXISTS embeddings(id TEXT PRIMARY KEY, model TEXT, vector TEXT)")
        db.execute("DELETE FROM embeddings")
        for card in cards:
            item = card["item"]
            db.execute("INSERT INTO embeddings VALUES(?,?,?)",
                       (key(item), os.environ["MED_EMBED_MODEL"], json.dumps(embed(item["text"]))))


def rerank(path, question, candidates, corpus=()):
    if os.getenv("AI_CARDIAC_LOCAL") == "1":
        return candidates
    target = Path(str(path) + ".vectors")
    if not target.is_file() or not os.getenv("MED_EMBED_MODEL"):
        return candidates
    try:
        with sqlite3.connect(target.resolve().as_uri() + "?mode=ro", uri=True) as db:
            vectors = {uid: json.loads(raw) for uid, raw in db.execute(
                "SELECT id,vector FROM embeddings WHERE model=?", (os.environ["MED_EMBED_MODEL"],))}
        if not vectors:
            return candidates
        query = embed(question)
        # Vector neighbors can be absent from lexical hits. Only use still-active items.
        seen = {key(item) for item in candidates}
        scored = []
        for item in corpus:
            uid = key(item)
            vector = vectors.get(uid)
            if not vector or uid in seen or len(vector) != len(query):
                continue
            cosine = sum(a*b for a,b in zip(query,vector))
            if cosine >= 0.74:
                scored.append((cosine,len(candidates)+len(scored),item))
                seen.add(uid)
        for position, item in enumerate(candidates):
            vector = vectors.get(key(item), [])
            similarity = sum(a*b for a,b in zip(query, vector)) if len(vector) == len(query) else 0
            scored.append((similarity + 1/(position+1), position, item))
        return [row[2] for row in sorted(scored, key=lambda row: -row[0])]
    except (OSError, sqlite3.Error, LookupError, TypeError, ValueError):
        return candidates


if __name__ == "__main__":
    import knowledge
    build(knowledge.path(), knowledge.index()["cards"])
