"""Inventory supplied images and embedded Stitch image resources without extracting artwork."""
from html.parser import HTMLParser
from pathlib import Path
from PIL import Image
from io import BytesIO
import base64
import hashlib
import json

ROOT = Path(__file__).resolve().parents[3]


class Images(HTMLParser):
    def __init__(self):
        super().__init__()
        self.rows = []

    def handle_starttag(self, tag, attrs):
        if tag != "img":
            return
        values = dict(attrs)
        src = values.get("src") or ""
        if not src.startswith("data:image/"):
            return
        try:
            raw = base64.b64decode(src.split(",", 1)[1], validate=True)
            image = Image.open(BytesIO(raw))
            self.rows.append({"alt": values.get("alt") or "", "size": image.size,
                              "format": image.format, "sha256": hashlib.sha256(raw).hexdigest()})
        except (ValueError, OSError) as exc:
            self.rows.append({"error": str(exc)})


def main():
    files = []
    for tree in ["Assets", "assets_raw", "syntaxtiles/assets"]:
        for path in sorted((ROOT / tree).rglob("*")):
            if path.suffix.lower() not in {".png", ".webp", ".jpg", ".jpeg"}:
                continue
            try:
                with Image.open(path) as image:
                    files.append({"path": str(path.relative_to(ROOT)), "size": image.size,
                                  "mode": image.mode, "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
            except OSError as exc:
                files.append({"path": str(path.relative_to(ROOT)), "error": str(exc)})
    refs = {}
    for path in sorted((ROOT / "Design/stitch/html").rglob("*.html")):
        parser = Images()
        parser.feed(path.read_text(encoding="utf8"))
        refs[path.parent.name] = parser.rows
    out = ROOT / "docs/visual_evidence/asset_inventory.json"
    out.write_text(json.dumps({"images": files, "embedded": refs}, indent=2), encoding="utf8")
    print(f"Inventoried {len(files)} project images and {sum(len(v) for v in refs.values())} embedded images")


if __name__ == "__main__":
    main()
