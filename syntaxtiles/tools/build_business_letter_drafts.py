"""Build four review-only lesson packages without changing the client source."""
from copy import deepcopy
from pathlib import Path
import json

PROJECT = Path(__file__).resolve().parents[1]
LESSONS = PROJECT / "data" / "lessons"
OUTPUT = LESSONS / "business_letters"
TOPICS = [
    ("request", "Letter of Request"),
    ("inquiry", "Letter of Inquiry"),
    ("complaint", "Letter of Complaint"),
    ("application", "Letter of Application"),
]
ISSUES = {
    "ex-02": ["Source labels the infinitive O/Complement; Object is only a draft candidate.", "The source also analyzes components inside the infinitive phrase."],
    "ex-04": ["The source also analyzes components inside both infinitive phrases."],
    "ex-05": ["The source also analyzes components inside the noun clause."],
    "ex-06": ["The source records a complement of the adjective that needs scope and scoring review."],
    "ex-07": ["Review the source's modifier of information and the restored discontinuous verb."],
    "ex-08": ["The source also analyzes an adjective complement and components inside a non-finite phrase."],
    "ex-10": ["Review the source's modifier of questions and discontinuous verb boundaries."],
    "ex-11": ["The source also analyzes components and a modifier inside the infinitive phrase."],
    "ex-13": ["The source also analyzes the complement of unable and components inside the infinitive phrase."],
    "ex-15": ["Source labels the non-finite clause O/Complement; Object is only a draft candidate.", "The source also analyzes components inside the non-finite clause."],
    "ex-17": ["The source also analyzes components inside the noun clause."],
    "ex-18": ["The source also analyzes an adjective complement and components inside the infinitive phrase."],
    "ex-19": ["The source also analyzes the relative-clause subject and components inside the noun clause."],
}


def build() -> None:
    combined = json.loads((LESSONS / "sentences_draft.json").read_text(encoding="utf-8"))
    levels = combined["levels"]
    if len(levels) != 20 or any(len(level["exercises"]) != 1 for level in levels):
        raise ValueError("Expected 20 levels with one source sentence each")
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for topic_index, (slug, title) in enumerate(TOPICS):
        source = json.loads((LESSONS / "source_drafts" / f"lesson-{slug}.json").read_text(encoding="utf-8"))
        selected = deepcopy(levels[topic_index * 5:topic_index * 5 + 5])
        for level, reference in zip(selected, source["exercises"], strict=True):
            ex = level["exercises"][0]
            if ex["exercise_id"] != reference["exercise_id"] or ex["sentence"] != reference["sentence"]:
                raise ValueError(f"Source mismatch for {reference['exercise_id']}")
            ex["source_sentence_line"] = reference["source_sentence_line"]
            ex["source_analysis_paragraphs"] = reference["source_analysis_paragraphs"]
            ex["source_structure"] = reference["source_structure"]
            ex["review_issues"] = ["Adviser review of source analysis and all justification content is required."] + ISSUES.get(ex["exercise_id"], [])
            if ex["exercise_id"] in {"ex-02", "ex-15"}:
                for component in ex["components"]:
                    start = component["ranges"][0][0]
                    if component["role"] == "O" and ex["tokens"][start]["text"].lower() in {"to", "your"}:
                        component["source_label"] = "O/Complement"
                        component["candidate_only"] = True
            if ex["exercise_id"] == "ex-07":
                if any(component["role"] == "V" for component in ex["components"]):
                    raise ValueError("ex-07 verb already exists; review before rebuilding")
                ex["components"].insert(1, {"id": "ex-07-c4", "scope_id": "ex-07-s1", "role": "V", "ranges": [[0, 1], [3, 4]]})
        package = {
            "schema_version": 1,
            "lesson_id": f"lesson-{slug}",
            "lesson_version": 1,
            "title": f"{title} (Draft)",
            "status": "draft",
            "source_sha256": source["source_sha256"],
            "settings": deepcopy(combined["settings"]),
            "levels": selected,
        }
        output = OUTPUT / f"lesson-{slug}.json"
        rendered = json.dumps(package, ensure_ascii=False, indent=2) + "\n"
        if output.exists() and output.read_text(encoding="utf-8") != rendered:
            raise ValueError(f"Refusing to overwrite modified draft: {output}")
        if not output.exists():
            output.write_text(rendered, encoding="utf-8")
        print(f"lesson-{slug}: {len(selected)} draft exercises")


if __name__ == "__main__":
    build()
