import importlib.util
import json
import unittest
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('process_assets', ROOT / 'syntaxtiles/tools/process_assets.py')
assets = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(assets)


class AssetProcessingTests(unittest.TestCase):
    def test_grid_and_crop(self):
        image = Image.new('RGBA', (20, 10), (0, 0, 0, 0))
        image.paste((255, 0, 0, 255), (2, 2, 8, 8))
        cells = list(assets.grid_slices(image, 2, 1))
        self.assertEqual(len(cells), 2)
        self.assertEqual(assets.process(cells[0], True, 2, 100).size, (10, 10))
        with self.assertRaises(ValueError):
            list(assets.grid_slices(image, 3, 1))
        with self.assertRaises(ValueError):
            assets.process(cells[1], True, 2, 100)

    def test_resize_keeps_ratio(self):
        result = assets.process(Image.new('RGBA', (200, 100), 'red'), False, 0, 50)
        self.assertEqual(result.size, (50, 25))

    def test_source_archive_and_manifest(self):
        manifest = json.loads((ROOT / 'docs/asset_audit/processed_manifest.json').read_text(encoding='utf-8'))
        self.assertEqual(manifest['source_count'], 34)
        originals = [x for x in manifest['assets'] if 'raw' in x]
        self.assertEqual(len(originals), 34)
        for entry in originals:
            self.assertEqual(assets.digest(ROOT / entry['source']), assets.digest(ROOT / entry['raw']))
            self.assertTrue((ROOT / entry['output']).is_file())
        for group, count in assets.EXPECTED.items():
            self.assertEqual(sum('/' + group + '/' in x['output'] for x in originals), count)


if __name__ == '__main__':
    unittest.main()
