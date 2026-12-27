[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/FilmDevelop-1.26.1227-build1704-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/FilmDevelop-1.26.1227-build1704-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/FilmYourPhoto-1.26.1227-build-1704-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1004 build 1004**。

- **改善 · macOS**：降低匯出與預覽的記憶體峰值：匯出只解碼該次需要的 RAW 顯影，並提早釋放來源影像。2,400 萬像素 NEF 的匯出峰值約減少 24–47%，輸出維持不變；部分底片匯出時間約增加 1–4%。
- **改善 · Windows**：加快沒有可用 Vulkan 時的底片與數位風格運算，並減少影像處理的暫存記憶體；配方、操作與輸出維持不變。
- **改善 · Windows**：降低大尺寸照片匯出的記憶體用量：RAW 已有相機顯影時不再多複製一份影像，並在編碼前先釋放來源。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/release-validation.json)

## English

Compared with: **1.26.1004 build 1004**。

- **Improved · macOS**：Lower peak memory for exports and previews: exports decode only the RAW rendition they need and release the source image earlier. Peak memory for 24-megapixel NEF exports drops by about 24–47% with unchanged output; some film exports take about 1–4% longer.
- **Improved · Windows**：Speed up film and digital-look processing when Vulkan is unavailable, and reduce temporary memory used for image processing. Recipes, controls and output are unchanged.
- **Improved · Windows**：Use less memory when exporting large photos: skip an extra image copy when a RAW file already has its camera rendition, and release the source before encoding.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/release-validation.json)

## 日本語

比較元：**1.26.1004 build 1004**。

- **改善 · macOS**：書き出しとプレビューのメモリ使用量のピークを削減。書き出しでは必要な RAW 現像だけをデコードし、元画像を早めに解放します。2,400 万画素の NEF 書き出しではピークが約 24～47% 減少し、出力は変わりません。一部のフィルム書き出しは約 1～4% 長くかかります。
- **改善 · Windows**：Vulkan を利用できない場合のフィルム・デジタルスタイル処理を高速化し、画像処理の一時メモリを削減しました。レシピ、操作、出力は変わりません。
- **改善 · Windows**：大きな写真の書き出しに使うメモリを削減。RAW にカメラ現像がある場合は余分な画像コピーを省き、エンコード前に元画像を解放します。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/release-validation.json)

## 한국어

비교 버전: **1.26.1004 build 1004**。

- **개선 · macOS**：내보내기와 미리보기의 최대 메모리 사용량을 줄였습니다. 내보내기는 필요한 RAW 현상만 디코딩하고 원본 이미지를 더 일찍 해제합니다. 2,400만 화소 NEF 내보내기의 최대 메모리가 약 24~47% 감소하며 출력은 동일합니다. 일부 필름 내보내기는 약 1~4% 더 걸립니다.
- **개선 · Windows**：Vulkan을 사용할 수 없을 때의 필름 및 디지털 스타일 처리를 더 빠르게 하고, 이미지 처리에 쓰이는 임시 메모리를 줄였습니다. 레시피, 조작 방법과 출력은 동일합니다.
- **개선 · Windows**：큰 사진을 내보낼 때의 메모리 사용량을 줄였습니다. RAW에 카메라 현상이 이미 있으면 이미지를 추가로 복사하지 않고, 인코딩 전에 원본을 해제합니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1227-build-1704/release-validation.json)
