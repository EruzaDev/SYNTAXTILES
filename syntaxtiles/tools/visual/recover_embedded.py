"""Recover three supplied Stitch-embedded decorative tile blanks by SHA-256."""
from html.parser import HTMLParser
from pathlib import Path
import base64
import hashlib

ROOT = Path(__file__).resolve().parents[3]
HTML = ROOT / "Design/stitch/html/syntaxtiles_splash/code.html"
TARGETS = {"c3a53f5a": "welcome_subject_blank.png", "e07c5050": "welcome_verb_blank.png", "13a00d37": "welcome_object_blank.png"}


class Images(HTMLParser):
    def __init__(self):
        super().__init__()
        self.found = {}

    def handle_starttag(self, tag, attrs):
        src = dict(attrs).get("src") or ""
        if tag != "img" or not src.startswith("data:image/"):
            return
        raw = base64.b64decode(src.split(",", 1)[1], validate=True)
        digest = hashlib.sha256(raw).hexdigest()
        for prefix, filename in TARGETS.items():
            if digest.startswith(prefix):
                self.found[filename] = raw


def main():
    parser = Images()
    parser.feed(HTML.read_text(encoding="utf8"))
    if set(parser.found) != set(TARGETS.values()):
        raise ValueError("The supplied embedded resource set changed")
    for filename, raw in parser.found.items():
        target = ROOT / "syntaxtiles/assets/branding" / filename
        target.write_bytes(raw)
        print(filename, len(raw), hashlib.sha256(raw).hexdigest())


if __name__ == "__main__":
    main()
