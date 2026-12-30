[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/FilmDevelop-1.26.1230-build0845-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/FilmDevelop-1.26.1230-build0845-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/FilmYourPhoto-1.26.1230-build-0845-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1228 build 2019**。

- **新增**：新增 23 款底片風格：Kodachrome 64、Velvia 100、Astia 100F、Ektachrome 7239、Pro 400H、Superia 400／1600、Reala 100、ETERNA Vivid 160、VERITA 200D、Agfa Ultra 100、Phoenix 200、Tri-X 400、T-MAX 100／400、ACROS 100、Double-X、Agfa Scala 200x、Aerochrome、Technicolor 三色與雙色、Redscale 與濕版。多數依原廠資料表建立；Technicolor、Redscale 與濕版沒有量測資料，依公開的製程說明設計。
- **改善**：底片模擬改依原廠公布的特性曲線、感光光譜、染料、解析力與顆粒度資料計算，紅色、膚色與綠葉更符合原廠資料。新選用的底片自動套用，可用「感光層校正」「底片清晰度」「底片顆粒特性」調整程度；已存照片的外觀不變。
- **新增**：新增「增感／減感沖洗」（−1 至 +3 級），以及三種依原廠資料的相片材料：Kodak Endura 彩色相紙、ILFORD Multigrade 纖維紙與 Kodak 2383 電影拷貝片。預設皆不啟用。
- **改善**：Nikon 高效率（HE／HE*）NEF 可直接解碼，不再需要 Adobe DNG Converter。內建 LibRaw 解析新增 23 款機型的色彩支援，並修正 Canon EOS R6 Mark III／EOS C50 偏洋紅、單色機型無法開啟、部分電影機 DNG 過暗與 DNG 黑邊。
- **改善**：內建 LibRaw 解析的亮度與色彩更接近 macOS 系統顯影。已編輯過的照片維持原本的顯影，新開啟或重設後的照片使用新版。請注意：以本版調整過的 RAW 照片，其調整紀錄無法用舊版程式讀取。
- **修正**：修正「底片 Provia」風格的暗部被壓成死黑，以及飽和顏色邊緣旁出現的色邊；使用這個風格的已存照片會變亮。
- **修正**：修正裁切後邊緣的半透明暗線、底片畫面四邊的亮線與暗邊、降低彩度後暗部殘留的色點，以及高飽和黃、青色的不連續跳階。
- **改善 · macOS**：底片匯出再快約三分之一，開啟 RAW 約快 0.3 秒。以 2,400 萬像素 NEF 在 M4 上量測：Ektar 100 匯出約 1.06 → 0.71 秒，首次開啟約 0.98 → 0.66 秒。
- **修正 · Windows**：修正局部顯影在明暗交界處多出的偏色細線，以及小範圍柔光與紅暈偏弱。
- **修正**：AI 模型檔案損壞時改為提示重新下載，不再使影像引擎中止。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1228-build-2019...v1.26.1230-build-0845) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/release-validation.json)

## English

Compared with: **1.26.1228 build 2019**。

- **Added**：Add 23 film looks: Kodachrome 64, Velvia 100, Astia 100F, Ektachrome 7239, Pro 400H, Superia 400/1600, Reala 100, ETERNA Vivid 160, VERITA 200D, Agfa Ultra 100, Phoenix 200, Tri-X 400, T-MAX 100/400, ACROS 100, Double-X, Agfa Scala 200x, Aerochrome, three-strip and two-color Technicolor, Redscale and wet plate. Most are built from manufacturer data sheets; Technicolor, Redscale and wet plate have no measured data and follow published process descriptions.
- **Improved**：Film simulation now follows manufacturers' published characteristic curves, spectral sensitivities, dyes, resolving power and granularity, bringing reds, skin and foliage closer to that data. Newly selected films use it automatically, adjustable with Layer sensitivity correction, Film sharpness and Film grain character; saved photos keep their look.
- **Added**：Add Push/pull processing (−1 to +3 stops) and three photo materials based on manufacturer data: Kodak Endura color paper, ILFORD Multigrade fiber paper and Kodak 2383 print film. All are off by default.
- **Improved**：Nikon High Efficiency (HE/HE*) NEF files now decode directly, without Adobe DNG Converter. The built-in LibRaw decoder adds color support for 23 camera models and fixes the magenta cast on Canon EOS R6 Mark III and EOS C50, monochrome cameras that could not be opened, overly dark DNG files from some cinema cameras, and black DNG borders.
- **Improved**：Brightness and color from the built-in LibRaw decoder are now closer to the macOS system rendering. Photos you have already edited keep their original rendering; newly opened or reset photos use the new one. Note: adjustments saved to RAW photos with this version cannot be read by older versions of the app.
- **Fixed**：Fix the Provia Film look crushing shadows to black and producing color fringes beside saturated edges. Saved photos that use this look will appear brighter.
- **Fixed**：Fix a semi-transparent dark line at the edge of cropped photos, bright or dark lines along film borders, leftover color specks in shadows after lowering saturation, and abrupt steps in highly saturated yellows and cyans.
- **Improved · macOS**：Film exports are about one third faster again, and RAW files open about 0.3 seconds sooner. Measured with a 24-megapixel NEF on an M4: an Ektar 100 export drops from about 1.06 to 0.71 seconds, and first opening from about 0.98 to 0.66 seconds.
- **Fixed · Windows**：Fix thin color-tinted lines that local development added along light–dark edges, and small-radius bloom and halation that were too weak.
- **Fixed**：A damaged AI model file now prompts you to download it again instead of stopping the image engine.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1228-build-2019...v1.26.1230-build-0845) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/release-validation.json)

## 日本語

比較元：**1.26.1228 build 2019**。

- **追加**：フィルムスタイルを 23 種類追加：Kodachrome 64、Velvia 100、Astia 100F、Ektachrome 7239、Pro 400H、Superia 400／1600、Reala 100、ETERNA Vivid 160、VERITA 200D、Agfa Ultra 100、Phoenix 200、Tri-X 400、T-MAX 100／400、ACROS 100、Double-X、Agfa Scala 200x、Aerochrome、三色式と二色式の Technicolor、Redscale、湿板。多くはメーカーのデータシートに基づきます。Technicolor、Redscale、湿板には測定データがないため、公開されている工程の説明に沿って設計しました。
- **改善**：フィルムシミュレーションが、メーカー公表の特性曲線、分光感度、色素、解像力、粒状度に基づく計算になり、赤、肌、葉の色がデータにより近くなりました。新しく選んだフィルムに自動で適用され、「感光層の補正」「フィルムの鮮鋭度」「フィルム粒状の特性」で調整できます。保存済みの写真の見た目は変わりません。
- **追加**：「増感・減感現像」（−1～+3 段）と、メーカーのデータに基づく写真素材 3 種（Kodak Endura カラーペーパー、ILFORD Multigrade バライタ紙、Kodak 2383 上映用プリント）を追加しました。初期状態ではすべてオフです。
- **改善**：Nikon の高効率（HE／HE*）NEF を直接デコードできるようになり、Adobe DNG Converter は不要です。内蔵 LibRaw デコーダーに 23 機種の色対応を追加し、Canon EOS R6 Mark III／EOS C50 のマゼンタかぶり、モノクロ機の RAW が開けない問題、一部シネマカメラの DNG が暗すぎる問題、DNG の黒い縁を修正しました。
- **改善**：内蔵 LibRaw デコーダーの明るさと色が macOS のシステム現像に近くなりました。編集済みの写真は以前の現像のまま、新しく開いた写真やリセットした写真は新しい現像になります。注意：このバージョンで調整した RAW 写真の調整内容は、旧バージョンでは読み込めません。
- **修正**：「Provia フィルム」スタイルで暗部が黒くつぶれる問題と、彩度の高い輪郭のそばに色のふちが出る問題を修正しました。このスタイルを使った保存済みの写真は明るくなります。
- **修正**：トリミング後の縁に出る半透明の暗い線、フィルム画像の四辺の明るい線や暗い縁、彩度を下げたあと暗部に残る色の点、高彩度の黄色やシアンの不連続な段差を修正しました。
- **改善 · macOS**：フィルムの書き出しがさらに約 3 分の 1 速くなり、RAW を開く時間も約 0.3 秒短くなりました。M4 で 2,400 万画素の NEF を測定した結果、Ektar 100 の書き出しは約 1.06 秒から 0.71 秒に、最初に開く時間は約 0.98 秒から 0.66 秒になりました。
- **修正 · Windows**：局所現像で明暗の境界に出ていた色付きの細い線と、半径の小さいブルームやハレーションが弱すぎる問題を修正しました。
- **修正**：AI モデルのファイルが破損している場合、画像エンジンが停止せず、再ダウンロードを案内するようになりました。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1228-build-2019...v1.26.1230-build-0845) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/release-validation.json)

## 한국어

비교 버전: **1.26.1228 build 2019**。

- **추가**：필름 스타일 23종을 추가했습니다: Kodachrome 64, Velvia 100, Astia 100F, Ektachrome 7239, Pro 400H, Superia 400/1600, Reala 100, ETERNA Vivid 160, VERITA 200D, Agfa Ultra 100, Phoenix 200, Tri-X 400, T-MAX 100/400, ACROS 100, Double-X, Agfa Scala 200x, Aerochrome, 3색 및 2색 Technicolor, Redscale, 습판. 대부분 제조사 데이터 시트를 바탕으로 만들었으며, Technicolor, Redscale, 습판은 측정 자료가 없어 공개된 공정 설명에 따라 설계했습니다.
- **개선**：필름 시뮬레이션이 제조사가 공개한 특성 곡선, 분광 감도, 염료, 해상력, 입상도 자료를 바탕으로 계산되어 빨강, 피부색, 나뭇잎 색이 자료에 더 가까워졌습니다. 새로 선택한 필름에 자동 적용되며 ‘감광층 보정’, ‘필름 선명도’, ‘필름 그레인 특성’으로 조절할 수 있습니다. 저장된 사진의 모습은 바뀌지 않습니다.
- **추가**：‘증감/감감 현상’(−1~+3스톱)과 제조사 자료를 바탕으로 한 사진 재료 3종(Kodak Endura 컬러 인화지, ILFORD Multigrade 파이버 인화지, Kodak 2383 영화 프린트 필름)을 추가했습니다. 기본값은 모두 꺼짐입니다.
- **개선**：Nikon 고효율(HE/HE*) NEF를 Adobe DNG Converter 없이 직접 디코딩합니다. 내장 LibRaw 디코더에 23개 기종의 색상 지원을 추가하고, Canon EOS R6 Mark III/EOS C50의 마젠타 색조, 흑백 전용 카메라 RAW가 열리지 않던 문제, 일부 시네마 카메라 DNG가 지나치게 어둡던 문제, DNG 검은 테두리를 수정했습니다.
- **개선**：내장 LibRaw 디코더의 밝기와 색상이 macOS 시스템 현상에 더 가까워졌습니다. 이미 편집한 사진은 기존 현상을 유지하고, 새로 열거나 초기화한 사진은 새 현상을 사용합니다. 참고: 이 버전에서 조정한 RAW 사진의 조정 기록은 이전 버전에서 읽을 수 없습니다.
- **수정**：‘Provia 필름’ 스타일에서 어두운 부분이 검게 뭉개지고 채도가 높은 경계 옆에 색 테두리가 생기던 문제를 수정했습니다. 이 스타일을 사용한 저장된 사진은 더 밝아집니다.
- **수정**：자른 사진 가장자리의 반투명한 어두운 선, 필름 이미지 네 변의 밝은 선과 어두운 테두리, 채도를 낮춘 뒤 어두운 부분에 남던 색점, 채도가 높은 노랑과 청록의 끊긴 단차를 수정했습니다.
- **개선 · macOS**：필름 내보내기가 약 3분의 1 더 빨라지고 RAW를 여는 시간도 약 0.3초 줄었습니다. M4에서 2,400만 화소 NEF로 측정한 결과 Ektar 100 내보내기는 약 1.06초에서 0.71초로, 처음 여는 시간은 약 0.98초에서 0.66초로 줄었습니다.
- **수정 · Windows**：국부 현상에서 명암 경계에 생기던 색이 도는 가는 선과, 반경이 작은 블룸과 헐레이션이 너무 약하던 문제를 수정했습니다.
- **수정**：AI 모델 파일이 손상된 경우 이미지 엔진이 중단되지 않고 다시 다운로드하도록 안내합니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1228-build-2019...v1.26.1230-build-0845) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-0845/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-0845/release-validation.json)
