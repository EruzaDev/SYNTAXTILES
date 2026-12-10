"""Verify corpus parity without changing either source or drafts."""
from collections import Counter
from pathlib import Path
from xml.etree import ElementTree
from zipfile import ZipFile
import hashlib
import json
import unittest

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'docs/content/source/sentences.docx'
DRAFTS = ROOT / 'syntaxtiles/data/lessons/source_drafts'
NS = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'


class SourceDraftTests(unittest.TestCase):
    def test_parity_and_review_gate(self):
        files = sorted(DRAFTS.glob('*.json'))
        self.assertEqual(len(files), 4)
        packages = [json.loads(p.read_text(encoding='utf-8')) for p in files]
        records = [ex for package in packages for ex in package['exercises']]
        self.assertEqual([len(p['exercises']) for p in packages], [5] * 4)
        self.assertEqual({x['exercise_id'] for x in records}, {f'ex-{i:02}' for i in range(1, 21)})
        self.assertEqual(Counter(x['source_structure'] for x in records),
                         {'Simple Sentence': 5, 'Compound Sentence': 4,
                          'Complex Sentence': 4, 'Compound-Complex Sentence': 7})
        digest = hashlib.sha256(SOURCE.read_bytes()).hexdigest()
        with ZipFile(SOURCE) as archive:
            root = ElementTree.fromstring(archive.read('word/document.xml'))
        paragraphs = [''.join(t.text or '' for t in p.iter(NS + 't')) for p in root.iter(NS + 'p')]
        paragraphs = [p for p in paragraphs if p.strip()]
        for package in packages:
            self.assertEqual(package['source_sha256'], digest)
            self.assertEqual(package['status'], 'draft')
            for exercise in package['exercises']:
                self.assertIn(exercise['source_sentence_line'], paragraphs)
                previous_end = 0
                token_ids = set()
                for token in exercise['tokens']:
                    self.assertNotIn(token['id'], token_ids)
                    token_ids.add(token['id'])
                    self.assertFalse(exercise['sentence'][previous_end:token['start']].strip())
                    self.assertEqual(exercise['sentence'][token['start']:token['end']], token['text'])
                    previous_end = token['end']
                self.assertFalse(exercise['sentence'][previous_end:].strip())
                start = paragraphs.index(exercise['source_sentence_line']) + 1
                self.assertEqual(exercise['source_analysis_paragraphs'],
                                 paragraphs[start:start + len(exercise['source_analysis_paragraphs'])])
                self.assertEqual(exercise['justifications'], [])


if __name__ == '__main__':
    unittest.main()
