"""Non-destructive, reproducible asset audit and derivative builder (Pillow)."""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import re
import shutil
import unicodedata
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'Assets'
RAW = ROOT / 'assets_raw'
OUTPUT = ROOT / 'syntaxtiles/assets'
REPORT = ROOT / 'docs/asset_audit'

GROUPS = {'backgrounds': 'backgrounds', 'logo': 'branding', 'clauses': 'clauses',
          'components': 'components', 'structures': 'structures', 'level_map': 'level_map',
          'icons': 'rewards', 'boards, button': 'boards', 'audio': 'audio'}
EXPECTED = {'clauses': 3, 'components': 5, 'structures': 4}


def slug(value: str) -> str:
    value = unicodedata.normalize('NFKD', value).encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+', '_', value).strip('_')


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def grid_slices(image: Image.Image, columns: int, rows: int):
    if columns < 1 or rows < 1 or image.width % columns or image.height % rows:
        raise ValueError('grid must divide sheet dimensions exactly')
    width, height = image.width // columns, image.height // rows
    for y in range(rows):
        for x in range(columns):
            yield image.crop((x * width, y * height, (x + 1) * width, (y + 1) * height))


def process(image: Image.Image, crop: bool, padding: int, max_size: int) -> Image.Image:
    image = image.convert('RGBA')
    if crop:
        bounds = image.getchannel('A').getbbox()
        if bounds is None:
            raise ValueError('image is fully transparent')
        image = image.crop(bounds)
        image = ImageOps.expand(image, border=padding, fill=(0, 0, 0, 0))
    if max(image.size) > max_size:
        image.thumbnail((max_size, max_size), Image.Resampling.LANCZOS)
    return image


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--max-size', type=int, default=1024)
    parser.add_argument('--padding', type=int, default=8)
    parser.add_argument('--grid-sheet', type=Path, help='Optional sheet under Assets/ to slice using --grid')
    parser.add_argument('--grid', help='Grid dimensions, for example 4x3')
    args = parser.parse_args()
    if args.max_size < 32 or args.padding < 0:
        parser.error('max-size must be >=32 and padding >=0')
    REPORT.mkdir(parents=True, exist_ok=True)
    entries, warnings, thumbs, used = [], [], [], set()
    files = sorted(SOURCE.rglob('*.png'))
    for path in files:
        relative = path.relative_to(SOURCE)
        raw = RAW / relative
        raw.parent.mkdir(parents=True, exist_ok=True)
        if raw.exists() and digest(raw) != digest(path):
            raise RuntimeError(f'Raw master differs, refusing overwrite: {raw}')
        if not raw.exists():
            shutil.copy2(path, raw)
        group = next((GROUPS[x] for x in relative.parts if x in GROUPS), 'icons')
        name = slug(path.stem) + '.png'
        target = OUTPUT / group / name
        if target in used:
            raise RuntimeError(f'Output filename collision: {target}')
        used.add(target)
        target.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(path) as source:
            original = source.convert('RGBA')
            alpha = original.getchannel('A')
            opaque = alpha.getextrema() == (255, 255)
            edge = [alpha.crop(box).getextrema()[0] for box in [(0, 0, original.width, 1), (0, original.height-1, original.width, original.height), (0, 0, 1, original.height), (original.width-1, 0, original.width, original.height)]]
            border_boxes = [(0, 0, original.width, 1), (0, original.height-1, original.width, original.height),
                            (0, 0, 1, original.height), (original.width-1, 0, original.width, original.height)]
            opaque_count = sum(sum(alpha.crop(box).histogram()[1:]) for box in border_boxes)
            opaque_edge_fraction = opaque_count / (2 * (original.width + original.height))
            background = group in {'backgrounds', 'level_map'}
            if not background and opaque:
                warnings.append(f'{relative.as_posix()}: no transparent pixels; inspect background')
            if not background and not opaque and opaque_edge_fraction > 0.1:
                warnings.append(f'{relative.as_posix()}: {opaque_edge_fraction:.0%} of border is non-transparent; inspect background and crop')
            image = process(original, not background and not opaque, args.padding, args.max_size)
            image.save(target, format='PNG', optimize=True)
            thumbs.append((relative.as_posix(), original.copy()))
            entries.append({'source': path.relative_to(ROOT).as_posix(), 'raw': raw.relative_to(ROOT).as_posix(),
                            'output': target.relative_to(ROOT).as_posix(), 'source_sha256': digest(path),
                            'source_size': list(original.size), 'output_size': list(image.size),
                            'alpha_extrema': list(alpha.getextrema()), 'transparent_border_minima': edge,
                            'nontransparent_border_fraction': round(opaque_edge_fraction, 4)})
    for group, required in EXPECTED.items():
        found = sum(1 for e in entries if e['output'].startswith(f'syntaxtiles/assets/{group}/'))
        if found != required:
            warnings.append(f'{group}: expected {required}, found {found}')
    # Explicit pixel regions from the supplied non-grid UI sheet; preserve the sheet itself.
    sheet_source = SOURCE / 'boards, button/Glossy Puzzle Game UI Asset Sheet.png'
    regions = {'board': (30, 0, 1414, 375), 'ribbon': (95, 380, 1355, 542),
               'reason_neutral': (42, 553, 710, 700), 'reason_selected': (735, 553, 1407, 700),
               'icon_button': (25, 875, 240, 1085), 'green_button': (240, 880, 740, 1085)}
    with Image.open(sheet_source) as sheet_image:
        for name, box in regions.items():
            target = OUTPUT / ('justification' if name.startswith('reason_') else 'boards') / (name + '.png')
            target.parent.mkdir(parents=True, exist_ok=True)
            image = process(sheet_image.crop(box), True, args.padding, args.max_size)
            image.save(target, format='PNG', optimize=True)
            entries.append({'source': sheet_source.relative_to(ROOT).as_posix(), 'output': target.relative_to(ROOT).as_posix(),
                            'source_sha256': digest(sheet_source), 'region': list(box), 'output_size': list(image.size)})
    node_source = SOURCE / 'boards, button/level-button2.png'
    with Image.open(node_source) as node_sheet:
        node = process(node_sheet.crop((512, 216, 768, 432)), True, args.padding, args.max_size)
        target = OUTPUT / 'level_map/node_current.png'
        node.save(target, format='PNG', optimize=True)
        entries.append({'source': node_source.relative_to(ROOT).as_posix(), 'output': target.relative_to(ROOT).as_posix(),
                        'source_sha256': digest(node_source), 'region': [512, 216, 768, 432], 'output_size': list(node.size)})
    if bool(args.grid_sheet) != bool(args.grid):
        parser.error('--grid-sheet and --grid must be supplied together')
    if args.grid_sheet:
        path = args.grid_sheet.resolve()
        if not path.is_relative_to(SOURCE.resolve()):
            parser.error('grid sheet must be within Assets/')
        try:
            columns, rows = (int(value) for value in args.grid.lower().split('x'))
            with Image.open(path) as grid_image:
                for index, cell in enumerate(grid_slices(grid_image, columns, rows)):
                    target = OUTPUT / 'slices' / f'{slug(path.stem)}_{index:02}.png'
                    target.parent.mkdir(parents=True, exist_ok=True)
                    result = process(cell, True, args.padding, args.max_size)
                    result.save(target, format='PNG', optimize=True)
                    entries.append({'source': path.relative_to(ROOT).as_posix(), 'output': target.relative_to(ROOT).as_posix(),
                                    'source_sha256': digest(path), 'grid': [columns, rows], 'cell': index,
                                    'output_size': list(result.size)})
        except (ValueError, OSError) as exc:
            parser.error(str(exc))
    for group, extensions in {'justification': {'.png'}, 'icons': {'.png'}, 'fonts': {'.ttf', '.otf', '.woff2'}, 'audio': {'.ogg', '.wav', '.mp3'}}.items():
        if not any(p.is_file() and p.suffix.lower() in extensions for p in (OUTPUT / group).rglob('*')):
            warnings.append(f'{group}: source absent or not yet separated')
    cell_w, cell_h, columns = 240, 210, 4
    sheet = Image.new('RGB', (cell_w * columns, cell_h * math.ceil(len(thumbs) / columns)), '#d9d9d9')
    draw = ImageDraw.Draw(sheet)
    for i, (name, image) in enumerate(thumbs):
        image.thumbnail((cell_w - 16, 168), Image.Resampling.LANCZOS)
        x, y = (i % columns) * cell_w, (i // columns) * cell_h
        sheet.paste(image, (x + (cell_w-image.width)//2, y + (168-image.height)//2), image)
        draw.text((x + 4, y + 170), name[:34], fill='black')
        draw.text((x + 4, y + 185), name[34:68], fill='black')
    sheet.save(REPORT / 'source_contact_sheet.jpg', quality=88, optimize=True)
    manifest = {'version': 1, 'source_count': len(files), 'settings': {**vars(args), 'grid_sheet': str(args.grid_sheet) if args.grid_sheet else None}, 'assets': entries, 'warnings': warnings}
    (REPORT / 'processed_manifest.json').write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')
    print(f'Processed {len(files)} original images and {len(regions)} UI regions; {len(warnings)} warnings. See docs/asset_audit/.')


if __name__ == '__main__':
    main()
