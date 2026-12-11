"""Package before/after captures and legible, non-pixel-score comparisons.

WebP quality 92 is used for compact sharing; original Godot PNG captures stay
in Godot's user://visual-audit-{before,after} directories on this machine.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps
import os

ROOT = Path(__file__).resolve().parents[3]
EVIDENCE = ROOT / "docs/visual_evidence"
USER = Path(os.environ["APPDATA"]) / "Godot/app_userdata/SYNTAXTILES"
CASES = {
    "splash": ("syntaxtiles_splash.png", "syntaxtiles_splash"),
    "welcome": ("syntaxtiles_welcome.png", "syntaxtiles_welcome"),
    "tutorial": (None, "how_to_play"),
    "lessons": (None, "lesson_level_selection"),
    "map": ("lesson_level_selection.png", "lesson_level_selection"),
    "level_preview": (None, "lesson_level_selection"),
    "stage1": ("Screenshot 2026-12-11 050624.png", "stage_1_identify_the_clauses"),
    "stage2": ("stage_2_identify_the_components.png", "stage_2_identify_the_components"),
    "stage3": ("stage_3_identify_the_sentence_structure.png", "stage_3_identify_the_sentence_structure"),
    "justification_default": ("justification_1_after_correct_answer.png", "justification_1_after_correct_answer"),
    "justification_selected": (None, "justification_4_selected_choice"),
    "justification_retry": (None, "justification_5_incorrect_retry"),
    "final_review": ("final_review.png", "final_review"),
    "results": ("stage_1_identify_the_clauses.png", "results_rewards"),
    "progress": ("progress_achievements.png", "progress_achievements"),
    "settings": ("settings.png", "settings"),
    "pause": ("gameplay_interaction_overlays.png", "gameplay_interaction_overlays"),
    "exit": (None, "overlay-exit"),
    "timeout": (None, "overlay-time"),
}


def convert(source, target):
    with Image.open(source) as image:
        image.convert("RGB").save(target, "WEBP", quality=92, method=5)


def main():
    for phase in ("before", "after"):
        source = USER / ("visual-audit-" + phase)
        target = EVIDENCE / ("godot_" + phase + "_webp")
        target.mkdir(parents=True, exist_ok=True)
        for file in source.glob("*.png"):
            convert(file, target / (file.stem + ".webp"))
    out = EVIDENCE / "comparisons"
    out.mkdir(parents=True, exist_ok=True)
    for name, (supplied, browser) in CASES.items():
        ref = EVIDENCE / "supplied_reference" / supplied if supplied else EVIDENCE / "stitch_browser" / (browser + "-390x884.png")
        before = USER / "visual-audit-before" / (name + "-390x884.png")
        after = USER / "visual-audit-after" / (name + "-390x884.png")
        if not all(p.exists() for p in (ref, before, after)):
            print("Missing comparison:", name)
            continue
        sheet = Image.new("RGB", (1170, 924), "#ece9e1")
        draw = ImageDraw.Draw(sheet)
        label = "SUPPLIED SCREENSHOT" if supplied else "BROWSER REFERENCE: BROKEN HOSTED IMAGES"
        for index, (file, title) in enumerate(((ref, label), (before, "PHASE 06 BEFORE"), (after, "PHASE 06.5 AFTER"))):
            image = Image.open(file).convert("RGB")
            contained = ImageOps.contain(image, (390, 884))
            x = index * 390 + (390 - contained.width) // 2
            y = 40 + (884 - contained.height) // 2
            sheet.paste(contained, (x, y))
            draw.text((index * 390 + 8, 12), title, fill="#231910")
        sheet.save(out / (name + ".webp"), "WEBP", quality=92, method=5)
    print(f"Packaged {len(list(out.glob('*.webp')))} comparison images")


if __name__ == "__main__":
    main()
