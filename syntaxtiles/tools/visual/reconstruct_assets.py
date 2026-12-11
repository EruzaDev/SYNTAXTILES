"""Create a separate, alpha-trimmed development derivative of the supplied tile."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SOURCE = ROOT / "syntaxtiles/assets/structures/glossy_compound_puzzle_tile.png"
OUTPUT = ROOT / "syntaxtiles/assets/structures/compound_trimmed.png"


def main():
    image = Image.open(SOURCE).convert("RGBA")
    alpha = image.getchannel("A")
    bounds = alpha.point(lambda value: 255 if value >= 8 else 0).getbbox()
    if not bounds:
        raise ValueError("Source artwork contains no visible pixels")
    padding = 8
    left, top, right, bottom = bounds
    rect = (max(0, left-padding), max(0, top-padding), min(image.width, right+padding), min(image.height, bottom+padding))
    result = image.crop(rect)
    result.save(OUTPUT, optimize=True)
    print(f"{SOURCE.name}: {image.size} -> {OUTPUT.name}: {result.size}, crop={rect}")


if __name__ == "__main__":
    main()
