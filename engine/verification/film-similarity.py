"""量測底片兩兩的平均色差，檢查選單上的底片是否一眼就分得出來。

用法：python3 engine/verification/film-similarity.py <filmdevelop-engine 執行檔> <照片>...
照片至少準備十張不同題材（膚色、綠葉、天空、紅花、鎢絲燈、夜景、雪地），結果會隨題材改變。
每款以風格強度 100、不含顆粒算圖，縮小後逐區塊計算 ΔE2000 的平均。門檻與併入規則見 PhotoStyle.mergedInto。
"""
import copy
import json
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

LIMIT = 4.2
ROOT = pathlib.Path(__file__).resolve().parents[2]
CELL = 8


def lab(image):
    value = image / 255
    linear = np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)
    matrix = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.072175], [0.0193339, 0.119192, 0.9503041]])
    xyz = np.einsum('...j,ij->...i', linear, matrix) / np.array([0.95047, 1, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def difference(first, second):
    """CIEDE2000。"""
    l1, a1, b1 = first.T
    l2, a2, b2 = second.T
    mean = (np.hypot(a1, b1) + np.hypot(a2, b2)) / 2
    g = 1.5 - 0.5 * np.sqrt(mean**7 / (mean**7 + 25.0**7))
    c1, c2 = np.hypot(g * a1, b1), np.hypot(g * a2, b2)
    h1, h2 = np.degrees(np.arctan2(b1, g * a1)) % 360, np.degrees(np.arctan2(b2, g * a2)) % 360
    neutral = c1 * c2 == 0
    turn = np.where(neutral, 0, (h2 - h1 + 180) % 360 - 180)
    dl, dc, dh = l2 - l1, c2 - c1, 2 * np.sqrt(c1 * c2) * np.sin(np.radians(turn) / 2)
    l, c, h = (l1 + l2) / 2, (c1 + c2) / 2, np.where(neutral, h1 + h2, h1 + turn / 2) % 360
    t = (1 - 0.17 * np.cos(np.radians(h - 30)) + 0.24 * np.cos(np.radians(2 * h))
         + 0.32 * np.cos(np.radians(3 * h + 6)) - 0.20 * np.cos(np.radians(4 * h - 63)))
    sl = 1 + 0.015 * (l - 50) ** 2 / np.sqrt(20 + (l - 50) ** 2)
    sc, sh = 1 + 0.045 * c, 1 + 0.015 * c * t
    rotation = -2 * np.sqrt(c**7 / (c**7 + 25.0**7)) * np.sin(np.radians(60 * np.exp(-(((h - 275) / 25) ** 2))))
    return np.sqrt((dl / sl) ** 2 + (dc / sc) ** 2 + (dh / sh) ** 2 + rotation * dc / sc * dh / sh)


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    styles = json.loads((ROOT / 'desktop/internal/recipes/catalog.json').read_text())['styles']
    films = {s['id']: s for s in styles if s['isFilmStock'] and not s.get('isHiddenFromCatalog')}
    engine = subprocess.Popen([sys.argv[1], '--export-session'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    colors = {}
    with tempfile.TemporaryDirectory() as folder:
        output = pathlib.Path(folder) / 'film.png'
        for style, entry in films.items():
            adjustment = copy.deepcopy(entry['adjustment'])
            adjustment.update(intensity=100, grain=0)
            adjustment['filmEffects']['film_grain'] = 0
            cells = []
            for photo in sys.argv[2:]:
                job = {'input': {'path': str(pathlib.Path(photo).resolve()), 'rawDecoder': 'system', 'lensCorrection': True},
                       'output': {'path': str(output), 'format': 'png', 'bitDepth': 8, 'colorSpace': 'sRGB', 'quality': 1, 'maxPixel': 480,
                                  'webPLossless': False, 'tiffCompression': 1},
                       'recipe': {'version': 1, 'style': style, 'adjustment': adjustment, 'repairPatches': [], 'detectSubject': False},
                       'computeBackend': 'system', 'preview': False, 'previewMaxPixel': 2048,
                       'policy': {'highlightProtection': True, 'modernExposure': False, 'hdr': True, 'fullResolution': False}}
                engine.stdin.write(json.dumps({'version': 1, 'id': '1', 'method': 'render', 'payload': job}) + '\n')
                engine.stdin.flush()
                while (reply := json.loads(engine.stdout.readline()))['kind'] == 'progress':
                    pass
                if reply['kind'] != 'result':
                    sys.exit(f'{style} 算圖失敗：{reply}')
                image = lab(np.asarray(Image.open(output).convert('RGB')).astype(float))
                output.unlink()
                h, w = image.shape[0] // CELL, image.shape[1] // CELL
                cells.append(image[:h * CELL, :w * CELL].reshape(h, CELL, w, CELL, 3).mean((1, 3)).reshape(-1, 3))
            colors[style] = np.concatenate(cells)
    engine.stdin.close()
    engine.wait()

    def distance(a, b):
        return float(difference(colors[a], colors[b]).mean())

    visible = [s for s in films if not films[s]['mergedInto']]
    pairs = sorted((distance(a, b), a, b) for i, a in enumerate(visible) for b in visible[:i])
    print(f'選單上 {len(visible)} 款，最接近的十組：')
    for value, a, b in pairs[:10]:
        print(f'  {value:5.2f}  {films[a]["title"]} ↔ {films[b]["title"]}')
    print('已併入的底片與代表款：')
    for style, entry in films.items():
        if entry['mergedInto']:
            print(f'  {distance(style, entry["mergedInto"]):5.2f}  {entry["title"]} → {films[entry["mergedInto"]]["title"]}')
    close = [pair for pair in pairs if pair[0] < LIMIT]
    print(f'低於 {LIMIT} 的組合：{len(close)}')
    sys.exit(1 if close else 0)


if __name__ == '__main__':
    main()
