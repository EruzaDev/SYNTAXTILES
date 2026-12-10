"""Transcribe the client DOCX into non-playable, source-faithful JSON drafts.

Standard library only. Run from any directory; never edits the source document.
"""
from pathlib import Path
from zipfile import ZipFile
from xml.etree import ElementTree
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'docs/content/source/sentences.docx'
OUTPUT = ROOT / 'syntaxtiles/data/lessons/source_drafts'
NS = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
TOPICS = [('Letter of Request', 'request'), ('Letter of Inquiry', 'inquiry'),
          ('Letter of Complaint', 'complaint'), ('Letter of Application', 'application')]


def main():
    source_bytes = SOURCE.read_bytes()
    with ZipFile(SOURCE) as archive:
        document = ElementTree.fromstring(archive.read('word/document.xml'))
    paragraphs = [''.join(t.text or '' for t in p.iter(NS + 't'))
                  for p in document.iter(NS + 'p')]
    paragraphs = [p for p in paragraphs if p.strip()]
    headings = [next(i for i, p in enumerate(paragraphs) if p.endswith(title))
                for title, _ in TOPICS]
    packages = []
    exercise_number = 0
    for topic_index, (title, slug) in enumerate(TOPICS):
        start = headings[topic_index] + 1
        end = headings[topic_index + 1] if topic_index < 3 else len(paragraphs)
        chunk = paragraphs[start:end]
        records = []
        while chunk:
            sentence_line = chunk.pop(0)
            sentence = re.sub(r'^\d+\.\s*|^\d+\s+', '', sentence_line, count=1)
            try:
                finish = next(i for i, p in enumerate(chunk) if 'Structural Sentence Type:' in p)
            except StopIteration as exc:
                raise ValueError(f'Missing structure after {sentence_line!r}') from exc
            analyses, chunk = chunk[:finish + 1], chunk[finish + 1:]
            exercise_number += 1
            exercise_id = f'ex-{exercise_number:02}'
            tokens = [{'id': f'{exercise_id}-t-{i:03}', 'text': match.group(),
                       'start': match.start(), 'end': match.end()}
                      for i, match in enumerate(re.finditer(r"\w+(?:['’]\w+)*|[^\w\s]", sentence), 1)]
            records.append({'exercise_id': exercise_id, 'source_sentence_line': sentence_line,
                            'sentence': sentence, 'tokens': tokens, 'source_analysis_paragraphs': analyses,
                            'source_structure': analyses[-1].split(':', 1)[1].strip(),
                            'review_status': 'pending', 'justifications': [],
                            'review_issues': ['Source analysis mapping and adviser review required',
                                              'Three approved justifications required']})
        if len(records) != 5:
            raise ValueError(f'{title} has {len(records)} exercises; expected 5')
        packages.append({'schema_version': 1, 'format': 'source_draft', 'lesson_id': f'lesson-{slug}',
                         'lesson_version': 1, 'title': title, 'status': 'draft',
                         'source_sha256': hashlib.sha256(source_bytes).hexdigest(), 'exercises': records})
    if exercise_number != 20:
        raise ValueError(f'Expected 20 exercises; found {exercise_number}')
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for package in packages:
        path = OUTPUT / f"{package['lesson_id']}.json"
        path.write_text(json.dumps(package, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'Imported {exercise_number} source exercises into {len(packages)} non-playable draft packages.')


if __name__ == '__main__':
    main()
