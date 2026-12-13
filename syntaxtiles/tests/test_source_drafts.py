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

    def test_business_lesson_packages_keep_source_and_flag_review(self):
        topic_names = ['request', 'inquiry', 'complaint', 'application']
        total_questions = 0
        for topic in topic_names:
            source = json.loads((DRAFTS / f'lesson-{topic}.json').read_text(encoding='utf-8'))
            package = json.loads((ROOT / f'syntaxtiles/data/lessons/business_letters/lesson-{topic}.json').read_text(encoding='utf-8'))
            self.assertEqual(package['lesson_id'], source['lesson_id'])
            self.assertEqual(package['status'], 'draft')
            self.assertEqual(package['source_sha256'], source['source_sha256'])
            self.assertEqual(len(package['levels']), 5)
            for level, reference in zip(package['levels'], source['exercises'], strict=True):
                exercise = level['exercises'][0]
                self.assertEqual(exercise['exercise_id'], reference['exercise_id'])
                self.assertEqual(exercise['sentence'], reference['sentence'])
                self.assertEqual(exercise['source_analysis_paragraphs'], reference['source_analysis_paragraphs'])
                self.assertTrue(exercise['review_issues'])
                self.assertEqual({q['stage'] for q in exercise['justifications']}, {1, 2, 3})
                self.assertTrue(all(q.get('approved') is not True for q in exercise['justifications']))
                total_questions += len(exercise['justifications'])
                if exercise['exercise_id'] == 'ex-07':
                    verbs = [c for c in exercise['components'] if c['role'] == 'V']
                    self.assertEqual(len(verbs), 1)
                    self.assertEqual(verbs[0]['ranges'], [[0, 1], [3, 4]])
                if exercise['exercise_id'] in {'ex-02', 'ex-15'}:
                    self.assertTrue(any(c.get('source_label') == 'O/Complement' and c.get('candidate_only') for c in exercise['components']))
        self.assertEqual(total_questions, 60)


if __name__ == '__main__':
    unittest.main()
