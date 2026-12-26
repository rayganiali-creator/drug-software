import io
import json
import os
import tempfile
import unittest
from unittest.mock import patch

import import_references
import knowledge
import library_admin
import semantic_index


class Library(unittest.TestCase):
    def test_publication(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ, {"MED_SOURCE":folder+"/bank.db"}):
            entry = dict(title="Reference", url="https://example.org/ref", version="1", document_id="ref",
                         published="2020-01-01", expires="2099-01-01", text="Educational test passage",
                         reviewer="test", approved=True, headings=["Test heading"])
            def publish():
                return import_references.import_references(io.StringIO(json.dumps([entry])))
            with self.assertRaises(ValueError):
                publish()
            entry.update(storage_permitted=True, license_basis="test fixture")
            self.assertEqual(publish(), 1)
            with self.assertRaises(ValueError):
                publish()
            self.assertEqual(knowledge.lookup("Test heading")[0]["version"], "1")
            self.assertEqual(library_admin.retire("ref", "1"), 1)
            self.assertEqual(knowledge.lookup("Test heading"), [])

    def test_vector_ranking(self):
        with tempfile.TemporaryDirectory() as folder, patch.dict(os.environ, {"MED_EMBED_MODEL":"test"}):
            items = [{"text":"A"}, {"text":"B"}]
            with patch("semantic_index.embed", side_effect=[[1,0],[0,1],[0,1]]):
                semantic_index.build(folder+"/bank", [{"item":item} for item in items])
                ranked = semantic_index.rerank(folder+"/bank", "B", items)
                self.assertEqual(ranked[0], items[1])
