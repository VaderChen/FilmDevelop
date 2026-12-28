[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/FilmDevelop-1.26.1228-build2019-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/FilmDevelop-1.26.1228-build2019-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/FilmYourPhoto-1.26.1228-build-2019-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1227 build 1704**。

- **修正 · macOS**：修正主程式的最低系統版本誤標為 macOS 27.0，現在與說明一致，為 macOS 14；封裝時會自動檢查，避免再次發生。
- **改善 · macOS**：大幅加快匯出並降低記憶體用量。以 2,400 萬像素 NEF 在 M4 上量測：底片匯出約 5.5 → 1.3 秒，記憶體峰值減少約 28–41%。原片只有極少數像素值有捨入差異（最多 1/65535）；底片與數位風格的差異肉眼難辨，平均不到 0.02 階（共 255 階）。
- **改善 · macOS**：調整滑桿時預覽更即時。以同一張照片套用 Ektar 100 量測：拖曳中每次更新約 350 → 80 毫秒，放開後約 660 → 170 毫秒。
- **新增**：新增黑白相片調色：硫化轉為棕褐，硒偏紫褐並加深最暗處，金偏藍黑，鐵藍轉為藍色，可調整調色程度。只影響黑白風格，預設不啟用；色調依原廠文件的描述近似，並非量測值。
- **新增**：底片質感新增三項控制，預設皆為 0，既有配方不受影響：「乳劑分層」讓暗部顆粒較粗、亮部較細；「層間效應」提高色彩分離與邊緣反差；「紅暈光環」在強光周圍形成光環。
- **改善**：內建 LibRaw 解析的去馬賽克改為多執行緒，加快 RAW 開啟與匯出，解碼結果不變。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/release-validation.json)

## English

Compared with: **1.26.1227 build 1704**。

- **Fixed · macOS**：Fix the main program being marked as requiring macOS 27.0; it now matches the documented macOS 14. Packaging checks this automatically from now on.
- **Improved · macOS**：Exports are much faster and use less memory. Measured with a 24-megapixel NEF on an M4: film exports drop from about 5.5 to 1.3 seconds and peak memory falls by about 28–41%. Original differs only by rounding in a few pixel values (at most 1/65535); film and digital looks differ imperceptibly, by less than 0.02 of 255 levels on average.
- **Improved · macOS**：Previews respond faster while you adjust sliders. With the same photo and Ektar 100, each update while dragging drops from about 350 to 80 ms, and from about 660 to 170 ms after release.
- **Added**：Add print toning for black-and-white styles: sulfide turns sepia, selenium leans purple-brown with deeper blacks, gold leans blue-black and iron blue turns blue, with an adjustable amount. It is off by default and affects black-and-white styles only. The hues approximate manufacturers’ descriptions and are not measured values.
- **Added**：Add three film-texture controls, all 0 by default so existing recipes are unaffected: Emulsion layering gives coarser grain in shadows and finer grain in highlights, Interimage effect increases color separation and edge contrast, and Halation ring forms a ring around strong highlights.
- **Improved**：The built-in LibRaw decoder now demosaics on multiple threads, so RAW files open and export faster with identical decoded output.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/release-validation.json)

## 日本語

比較元：**1.26.1227 build 1704**。

- **修正 · macOS**：メインプログラムの最低システムバージョンが誤って macOS 27.0 と記録されていた問題を修正し、案内どおり macOS 14 にしました。今後はパッケージ作成時に自動で確認します。
- **改善 · macOS**：書き出しを大幅に高速化し、メモリ使用量を削減しました。M4 で 2,400 万画素の NEF を測定した結果、フィルムの書き出しは約 5.5 秒から 1.3 秒に、メモリのピークは約 28～41% 減少しました。オリジナルは、ごく一部の画素値に丸め誤差（最大 1/65535）があるだけです。フィルムとデジタルスタイルの差は平均 0.02 階調未満（255 階調中）で、肉眼ではほぼ判別できません。
- **改善 · macOS**：スライダー調整中のプレビューがより速く反応します。同じ写真に Ektar 100 を適用した測定では、ドラッグ中の更新が約 350 ミリ秒から 80 ミリ秒に、離した後は約 660 ミリ秒から 170 ミリ秒になりました。
- **追加**：白黒スタイルにプリント調色を追加。硫化はセピア、セレンは紫褐色で最暗部が深まり、金は青黒、鉄青は青になり、調色の度合いを調整できます。初期状態はオフで、白黒スタイルにのみ影響します。色調はメーカー資料の説明に基づく近似で、測定値ではありません。
- **追加**：フィルムの質感に 3 つの調整項目を追加。初期値はすべて 0 で、既存のレシピには影響しません。「乳剤の層構造」は暗部の粒子を粗く、明部を細かくし、「インターイメージ効果」は色の分離とエッジのコントラストを高め、「ハレーションの光輪」は強い光の周囲に光輪を作ります。
- **改善**：内蔵 LibRaw デコーダーのデモザイク処理をマルチスレッド化し、RAW の読み込みと書き出しを高速化しました。デコード結果は変わりません。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/release-validation.json)

## 한국어

비교 버전: **1.26.1227 build 1704**。

- **수정 · macOS**：기본 프로그램의 최소 시스템 버전이 macOS 27.0으로 잘못 표시되던 문제를 수정하여 안내와 같은 macOS 14로 맞췄습니다. 앞으로 패키징할 때 자동으로 확인합니다.
- **개선 · macOS**：내보내기를 크게 앞당기고 메모리 사용량을 줄였습니다. M4에서 2,400만 화소 NEF로 측정한 결과 필름 내보내기는 약 5.5초에서 1.3초로, 최대 메모리는 약 28~41% 줄었습니다. 원본은 극소수 픽셀 값에 반올림 차이(최대 1/65535)만 있으며, 필름과 디지털 스타일의 차이는 평균 0.02단계 미만(255단계 기준)으로 눈으로 구분하기 어렵습니다.
- **개선 · macOS**：슬라이더를 조절할 때 미리보기가 더 빠르게 반응합니다. 같은 사진에 Ektar 100을 적용해 측정한 결과 드래그 중 업데이트는 약 350밀리초에서 80밀리초로, 놓은 뒤에는 약 660밀리초에서 170밀리초로 줄었습니다.
- **추가**：흑백 스타일에 인화 조색을 추가했습니다. 황화는 세피아로, 셀레늄은 자갈색을 띠며 가장 어두운 부분이 깊어지고, 금은 청흑색, 철청은 파란색으로 바뀌며 조색 정도를 조절할 수 있습니다. 기본적으로 꺼져 있고 흑백 스타일에만 적용됩니다. 색조는 제조사 문서의 설명에 따른 근사이며 측정값이 아닙니다.
- **추가**：필름 질감에 세 가지 조절 항목을 추가했습니다. 기본값은 모두 0이며 기존 레시피에는 영향이 없습니다. ‘유제 층 구조’는 어두운 부분의 입자를 거칠게, 밝은 부분을 곱게 하고, ‘층간 효과’는 색 분리와 가장자리 대비를 높이며, ‘할레이션 고리’는 강한 빛 주위에 고리를 만듭니다.
- **개선**：내장 LibRaw 디코더의 디모자이크를 멀티스레드로 처리하여 RAW 열기와 내보내기가 빨라졌습니다. 디코딩 결과는 동일합니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1228-build-2019/release-validation.json)
