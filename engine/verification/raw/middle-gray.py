"""檢查 RAW 套用風格後中灰是否與原片一致。

用法：python3 engine/verification/raw/middle-gray.py <filmdevelop-engine 執行檔> <RAW 檔>...
原片有相機曲線，線性顯影沒有；線性顯影沒對齊中灰時，每一款風格都會偏暗。做法是取原片 L* 45～55 的低彩度
區塊，比較套用底片（強度 100、不含顆粒）後的 L*，兩種解碼器各算一次。全部照片的中位數應落在 47～53；
單張可能因機型曲線不同而差到 10 左右（自帶曲線的 DNG、黑白機身）。至少準備十台不同品牌的相機。
"""
import json
import pathlib
import subprocess
import sys
import tempfile

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[3]
STYLES, RENDERING, BLOCK = ('filmPortra400', 'filmHP5', 'gr3-negative'), 2, 6


def blocks(path):
    """回傳 6×6 區塊的 L* 與彩度。"""
    value = np.asarray(Image.open(path).convert('RGB'), float) / 255
    height, width = (n // BLOCK * BLOCK for n in value.shape[:2])
    linear = np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)[:height, :width]
    linear = linear.reshape(height // BLOCK, BLOCK, width // BLOCK, BLOCK, 3).mean((1, 3))
    xyz = linear @ np.array([[0.4124564, 0.2126729, 0.0193339], [0.3575761, 0.7151522, 0.119192], [0.1804375, 0.072175, 0.9503041]])
    f = np.cbrt(np.maximum(xyz / np.array([0.95047, 1, 1.08883]), 1e-6))
    return 116 * f[..., 1] - 16, np.hypot(500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2]))


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    recipes = {s['id']: s['adjustment'] for s in json.loads((ROOT / 'desktop/internal/recipes/catalog.json').read_text())['styles']}
    failed = False

    def start():
        return subprocess.Popen([sys.argv[1], '--export-session'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)

    with tempfile.TemporaryDirectory() as folder:
        output = str(pathlib.Path(folder) / 'photo.png')

        def render(photo, decoder, style):
            adjustment = json.loads(json.dumps(recipes[style]))
            if style != 'original':
                adjustment.update(intensity=100, grain=0)
                adjustment['filmEffects']['film_grain'] = 0
            job = {'input': {'path': str(pathlib.Path(photo).resolve()), 'rawDecoder': decoder, 'rawRendering': RENDERING, 'lensCorrection': True},
                   'output': {'path': output, 'format': 'png', 'bitDepth': 8, 'colorSpace': 'sRGB', 'quality': 1, 'maxPixel': 600,
                              'webPLossless': False, 'tiffCompression': 1},
                   'recipe': {'version': 1, 'style': style, 'adjustment': adjustment, 'repairPatches': [], 'detectSubject': False},
                   'computeBackend': 'system', 'preview': False, 'previewMaxPixel': 2048,
                   'policy': {'highlightProtection': True, 'modernExposure': False, 'hdr': True, 'fullResolution': False}}
            engine.stdin.write(json.dumps({'version': 1, 'id': '1', 'method': 'render', 'payload': job}) + '\n')
            engine.stdin.flush()
            while (reply := json.loads(engine.stdout.readline()))['kind'] == 'progress':
                pass
            if reply['kind'] != 'result':
                raise ValueError(reply['error']['message'])
            result = blocks(output)
            pathlib.Path(output).unlink()   # 引擎不覆寫既有檔案
            return result

        for decoder in ('system', 'software'):
            engine = start()
            results = {style: [] for style in STYLES}
            for photo in sys.argv[2:]:
                try:
                    lightness, chroma = render(photo, decoder, 'original')
                    middle = (lightness > 45) & (lightness < 55) & (chroma < 12)
                    if middle.sum() < 30:
                        continue
                    for style in STYLES:
                        results[style].append(float(np.median(render(photo, decoder, style)[0][middle])))
                except ValueError as error:
                    print(f'略過 {pathlib.Path(photo).name}（{decoder}）：{error}')
                    # 匯出工作階段在失敗後結束，換一個再繼續。
                    engine.kill()
                    engine.wait()
                    engine = start()
            engine.stdin.close()
            engine.wait()
            for style, values in results.items():
                if not values:
                    sys.exit('沒有可比較的照片')
                median = float(np.median(values))
                failed |= not 47 <= median <= 53
                print(f'{decoder:9}{style:15}{len(values):3} 張，中灰中位數 {median:.1f}（{min(values):.0f}～{max(values):.0f}）')
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
