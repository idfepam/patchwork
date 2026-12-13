"""Cuts the accepted interface art in design/ui-images/ into the pieces the game uses.
Run: python3 tools/cut_ui.py   (needs Pillow and numpy)"""
import json
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'design' / 'ui-images'
OUT = ROOT / 'godot' / 'art' / 'ui'

ROWS = [
    ['blood', 'toxin', 'charge'],
    ['Beast', 'Cold-blood', 'Sea', 'Bug', 'Machine', 'Fungus'],
    ['socket_head', 'socket_core', 'socket_front', 'socket_hind', 'socket_tail', 'socket_back'],
    ['den', 'prey', 'pack', 'elder', 'carcass', 'golden', 'rest', 'rival', 'fog'],
    ['heart', 'heart_empty', 'food', 'move', 'sun', 'moon', 'seed'],
    ['mend', 'nurse', 'splice', 'remains', 'trader', 'creature', 'genome'],
    ['hit', 'crit', 'dodge', 'stun', 'spill', 'cut', 'regrow', 'tired', 'wound', 'levelup'],
    ['event_calm', 'event_storm', 'event_bloodmoon', 'event_bloom', 'event_migration', 'event_clear',
     'event_moult', 'event_trader', 'event_plenty'],
]
SIZE = 96
# Drawn in colour on the sheet, but the game tints them itself (kingdom colours).
FORCE_TINT = {'Beast', 'Cold-blood', 'Sea', 'Bug', 'Machine', 'Fungus', 'heart', 'heart_empty'}


def runs(flags, min_len=1):
    out, start = [], None
    for i, v in enumerate(list(flags) + [False]):
        if v and start is None:
            start = i
        if not v and start is not None:
            if i - start >= min_len:
                out.append((start, i))
            start = None
    return out


def icons():
    im = np.array(Image.open(SRC / '18-icons.png').convert('RGB')).astype(float)
    lum = im.max(axis=2)
    bands = [b for b in runs((lum > 50).sum(axis=1) > 0) if b[1] - b[0] > 60]
    assert len(bands) == len(ROWS), (len(bands), bands)
    manifest = {}
    (OUT / 'icons').mkdir(parents=True, exist_ok=True)
    for (y0, y1), names in zip(bands, ROWS):
        cells = runs((lum[y0:y1] > 50).sum(axis=0) > 0, 60)
        assert len(cells) == len(names), (names, cells)
        for (x0, x1), name in zip(cells, names):
            cell = im[y0 + 7:y1 - 7, x0 + 7:x1 - 7]
            bg = np.median(cell[:4].reshape(-1, 3), axis=0)
            dist = np.abs(cell - bg).max(axis=2)
            alpha = np.clip((dist - 10.0) / 45.0, 0.0, 1.0)
            ys, xs = np.where(alpha > 0.3)
            a = alpha[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            c = cell[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
            # Take the background back out of the half-covered edge pixels.
            safe = np.maximum(a, 0.05)[..., None]
            rgb = np.clip((c - bg * (1.0 - a[..., None])) / safe, 0, 255)
            solid = a > 0.6
            mx, mn = rgb.max(axis=2), rgb.min(axis=2)
            sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1), 0)[solid].mean()
            vivid = (np.where(mx > 0, (mx - mn) / np.maximum(mx, 1), 0)[solid] > 0.4).mean()
            mono = bool(sat < 0.2 and vivid < 0.03)
            if name in FORCE_TINT:
                mono = True
                rgb = np.full_like(rgb, 255.0)
            elif mono:
                # One-colour icons become pure white so the game can tint them.
                a = a * np.clip(rgb.max(axis=2) / 200.0, 0, 1)
                rgb = np.full_like(rgb, 255.0)
            tile = Image.fromarray(np.dstack([rgb, a * 255]).astype(np.uint8), 'RGBA')
            k = (SIZE - 8) / max(tile.size)
            tile = tile.resize((max(1, round(tile.width * k)), max(1, round(tile.height * k))), Image.LANCZOS)
            sheet = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
            sheet.paste(tile, ((SIZE - tile.width) // 2, (SIZE - tile.height) // 2))
            sheet.save(OUT / 'icons' / f'{name}.png')
            manifest[name] = {'mono': mono}
    (OUT / 'icons.json').write_text(json.dumps(manifest, indent=1))
    print(len(manifest), 'icons;', sum(1 for v in manifest.values() if v['mono']), 'tintable')


def habitat_id(words):
    """'tar-pits' or 'the-nest' -> the habitat's id in the rules ('tar', 'nest')."""
    slug = words.lower().replace('_', '-')
    rules = json.loads((ROOT / 'godot' / 'data' / 'rules.json').read_text())
    for h in rules['habitats']:
        name = h['name'].lower().replace(' ', '-')
        if slug in (h['id'], name) or slug.startswith(h['id'] + '-'):
            return h['id']
    if 'nest' in slug:
        return 'nest'
    return slug.split('-')[0]


def grounds():
    for kind, prefix in (('map', '19-map-'), ('arena', '20-arena-')):
        for f in sorted(SRC.glob(prefix + '*.png')):
            name = habitat_id(f.stem[len(prefix):])
            Image.open(f).convert('RGB').save(OUT / f'{kind}_{name}.png')
            print(kind, 'for', name)


if __name__ == '__main__':
    icons()
    grounds()
