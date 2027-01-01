[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/FilmDevelop-1.27.0101-build0955-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/FilmDevelop-1.27.0101-build0955-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/FilmYourPhoto-1.27.0101-build-0955-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1231 build 1707**。

- **改善**：重新計算曝光、亮度、對比、HDR、鮮豔度與磨皮：提亮不再爆白變色，HDR 只拉起暗部，磨皮保留五官與皮膚紋理。只影響新選用的風格，已儲存的照片不變。
- **改善**：修正各款底片的膚色：先前偏黃、彩度不足，現在依皮膚的實測反射率校正，並以亞洲人像檢查。Classic Chrome 與 Classic Neg. 改依相機直出照片校正，更接近 Fujifilm 原本的樣子；Gold 200 的白雲與白牆不再過黃。
- **新增**：新增 4 款風格：Kodachrome 1940s（依國會圖書館 170 張原片的統計重建）、Paget Plate 乾版、Solarization 中途曝光與 Fujifilm・Bleach Bypass。Redscale 依實拍照片重新校正，亮部轉為明亮的黃色。
- **新增**：新增「拍攝曝光」：模擬負片多曝或少曝幾級、沖印時再補回的效果。多曝時暗部打開，少曝時暗部灰濁，顆粒也跟著變化，能承受多少依底片而定。另新增「漏光」，可調強度、位置與範圍。預設皆不啟用。
- **改善**：修復筆刷保留更多細節，大面積與細長筆畫不再糊成一片；橫跨整張照片的長筆畫會比以前慢，約 7～13 秒。同時修正 RAW 檢視原片時，修復處出現灰色圓塊的問題；先前已修復的照片需重新修復一次才會消失。
- **改善**：任意角度轉正、液化與加外框後不再變糊；「自然色彩」改為依照片自動修正過暗與色偏，正常的照片幾乎不動。
- **改善**：匯出 JPEG 時，品質 90～99 會保留完整色彩，紅色文字與細線邊緣更乾淨；檔案大小視品質與照片增減。
- **修正**：白平衡滴管改依套用底片後的結果校正，取樣點更接近中性灰；貼上調整參數時保留目標照片的裁切，要一起帶過去可選「套用調整參數與裁切」；直方圖不再被純黑或純白的尖峰壓扁。
- **修正**：修正模型資料夾放在 exFAT 或 FAT32 外接磁碟時無法安裝模型；磁碟空間不足等錯誤改為說明原因與處理方式，並補齊英、日、韓文。背景虛化不再於髮絲外圍留下暗暈。
- **改善**：請注意：以本版調整過的照片，其調整紀錄無法用舊版程式讀取。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1231-build-1707...v1.27.0101-build-0955) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/release-validation.json)

## English

Compared with: **1.26.1231 build 1707**。

- **Improved**：Exposure, brightness, contrast, HDR, vibrance and skin smoothing are recalculated: brightening no longer blows out or shifts colors, HDR lifts only the shadows, and smoothing keeps facial features and skin texture. Only newly chosen looks change; saved photos do not.
- **Improved**：Skin tones on film looks are corrected: they were too yellow and lacked color, and now follow measured skin reflectance, checked on portraits of Asian people. Classic Chrome and Classic Neg. are matched to in-camera JPEGs and look closer to Fujifilm’s own rendering. Clouds and white walls on Gold 200 are no longer too yellow.
- **Added**：Add 4 looks: Kodachrome 1940s (rebuilt from statistics of 170 original transparencies at the Library of Congress), Paget Plate, Solarization and Fujifilm Bleach Bypass. Redscale is recalibrated against real photos, with bright yellow highlights.
- **Added**：Add Shooting exposure, which simulates negative film that was over- or underexposed and then corrected in printing. Overexposure opens the shadows, underexposure makes them muddy, grain changes too, and how much a film can take depends on the film. Also add Light leak with adjustable strength, position and spread. Both are off by default.
- **Improved**：The repair brush keeps more detail, so large areas and long thin strokes no longer turn blurry. Long strokes across a whole photo take longer than before, about 7 to 13 seconds. Also fix gray discs appearing over repaired areas when viewing the original of a RAW photo; photos repaired earlier need to be repaired again for this to go away.
- **Improved**：Straightening, Liquify and adding a frame no longer soften the photo. Natural Color now automatically corrects photos that are too dark or have a color cast, and leaves normal photos almost untouched.
- **Improved**：JPEG export at quality 90 to 99 keeps full color resolution, so red text and fine colored edges are cleaner. File size may go up or down depending on quality and photo.
- **Fixed**：The white balance eyedropper now corrects against the result after the film look, so the picked point comes out closer to neutral gray. Applying copied adjustments keeps the target photo’s crop; choose Apply adjustments and crop to carry it over. The histogram is no longer flattened by spikes of pure black or white.
- **Fixed**：Fix models failing to install when the model folder is on an exFAT or FAT32 external drive. Errors such as low disk space now explain the cause and what to do, in English, Japanese and Korean as well. Background blur no longer leaves a dark halo around hair.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1231-build-1707...v1.27.0101-build-0955) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/release-validation.json)

## 日本語

比較元：**1.26.1231 build 1707**。

- **改善**：露出、明るさ、コントラスト、HDR、自然な彩度、肌補正の計算を見直しました。明るくしても白飛びや色の変化が起きにくく、HDR は暗部だけを持ち上げ、肌補正は目鼻立ちと肌の質感を残します。新しく選んだスタイルだけに適用され、保存済みの写真は変わりません。
- **改善**：フィルムの肌色を修正しました。これまでは黄色みが強く彩度が不足していましたが、実測した肌の反射率に合わせ、アジア人のポートレートで確認しています。Classic Chrome と Classic Neg. はカメラ内 JPEG に合わせて調整し、富士フイルム本来の仕上がりに近づけました。Gold 200 の雲や白い壁が黄色くなりすぎる問題も直しています。
- **追加**：スタイルを 4 種類追加しました：Kodachrome 1940s（米国議会図書館の原板 170 点の統計から再現）、Paget Plate（乾板）、Solarization（ソラリゼーション）、Fujifilm・ブリーチバイパス。Redscale は実写に合わせて調整し直し、ハイライトが明るい黄色になります。
- **追加**：「撮影時の露出」を追加しました。ネガフィルムを露出オーバーまたはアンダーで撮影し、プリントで補正した仕上がりを再現します。オーバーではシャドウが開き、アンダーではシャドウが濁り、粒状も変わります。許容範囲はフィルムによって異なります。強さ、位置、範囲を調整できる「光線漏れ」も追加しました。いずれも初期設定ではオフです。
- **改善**：修復ブラシが細部をより多く残すようになり、広い範囲や細長いストロークがぼやけなくなりました。写真全体を横切る長いストロークは以前より時間がかかり、約 7～13 秒です。RAW の元画像を表示したとき、修復した部分に灰色の円が現れる問題も修正しました。以前に修復した写真は、もう一度修復すると直ります。
- **改善**：傾き補正、ゆがみ、フレームの追加で写真がぼやけなくなりました。「自然な色彩」は、暗すぎる写真や色かぶりを写真に合わせて自動で補正し、正常な写真はほとんど変えません。
- **改善**：JPEG を品質 90～99 で書き出すと色の解像度をすべて保持し、赤い文字や細い色の境界がきれいになります。ファイルサイズは品質と写真によって増減します。
- **修正**：ホワイトバランスのスポイトは、フィルム適用後の結果をもとに補正するようになり、選んだ点がより中性のグレーに近づきます。調整パラメータの適用では、適用先のトリミングを保持します。トリミングも移すときは「調整パラメータとトリミングを適用」を選んでください。ヒストグラムが純黒や純白の突出で平らになる問題も修正しました。
- **修正**：モデルの保存先が exFAT または FAT32 の外付けドライブにあるとインストールできない問題を修正しました。空き容量不足などのエラーは原因と対処方法を示すようになり、英語、日本語、韓国語にも対応しました。背景ぼかしで髪の周りに暗い縁が残る問題も直しています。
- **改善**：ご注意：このバージョンで調整した写真の記録は、古いバージョンでは読み込めません。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1231-build-1707...v1.27.0101-build-0955) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/release-validation.json)

## 한국어

비교 버전: **1.26.1231 build 1707**。

- **개선**：노출, 밝기, 대비, HDR, 생동감, 피부 보정 계산을 새로 했습니다. 밝게 해도 하얗게 날아가거나 색이 변하지 않고, HDR은 어두운 부분만 끌어올리며, 피부 보정은 이목구비와 피부 질감을 유지합니다. 새로 선택한 스타일에만 적용되며 저장된 사진은 바뀌지 않습니다.
- **개선**：필름의 피부색을 바로잡았습니다. 이전에는 노란 기가 강하고 채도가 부족했지만, 이제 실측한 피부 반사율에 맞추고 아시아인 인물 사진으로 확인했습니다. Classic Chrome과 Classic Neg.는 카메라 JPEG에 맞춰 보정해 후지필름 본래의 모습에 더 가깝습니다. Gold 200의 구름과 흰 벽이 지나치게 노랗던 문제도 고쳤습니다.
- **추가**：스타일 4종을 추가했습니다: Kodachrome 1940s(미국 의회도서관 원판 170점의 통계로 재현), Paget Plate 건판, Solarization(솔라리제이션), Fujifilm · 블리치 바이패스. Redscale은 실제 사진에 맞춰 다시 보정해 하이라이트가 밝은 노란색이 됩니다.
- **추가**：‘촬영 노출’을 추가했습니다. 네거티브 필름을 과다 또는 부족 노출로 촬영한 뒤 인화에서 보정한 결과를 재현합니다. 과다 노출에서는 암부가 열리고, 노출 부족에서는 암부가 탁해지며 입자도 달라집니다. 허용 범위는 필름마다 다릅니다. 강도, 위치, 범위를 조절하는 ‘빛샘’도 추가했습니다. 기본값은 모두 꺼짐입니다.
- **개선**：복구 브러시가 디테일을 더 많이 유지해 넓은 영역과 가늘고 긴 획이 흐려지지 않습니다. 사진 전체를 가로지르는 긴 획은 이전보다 오래 걸려 약 7~13초입니다. RAW 원본을 볼 때 복구한 부분에 회색 원이 나타나던 문제도 수정했습니다. 이전에 복구한 사진은 다시 복구해야 사라집니다.
- **개선**：수평 맞추기, 유동화, 프레임 추가 후에도 사진이 흐려지지 않습니다. ‘자연스러운 색상’은 너무 어둡거나 색이 치우친 사진을 자동으로 보정하고, 정상적인 사진은 거의 바꾸지 않습니다.
- **개선**：JPEG를 품질 90~99로 내보낼 때 색 해상도를 모두 유지해 빨간 글자와 가는 색 경계가 더 깨끗합니다. 파일 크기는 품질과 사진에 따라 늘거나 줄 수 있습니다.
- **수정**：화이트 밸런스 스포이트가 필름을 적용한 결과를 기준으로 보정해, 선택한 지점이 중립 회색에 더 가까워집니다. 조정 매개변수를 적용할 때 대상 사진의 자르기를 유지하며, 함께 옮기려면 ‘조정 매개변수와 자르기 적용’을 선택하세요. 순수한 검정이나 흰색의 뾰족한 값 때문에 히스토그램이 납작해지던 문제도 고쳤습니다.
- **수정**：모델 폴더가 exFAT 또는 FAT32 외장 드라이브에 있을 때 모델을 설치할 수 없던 문제를 수정했습니다. 디스크 공간 부족 같은 오류는 원인과 해결 방법을 알려 주며, 영어·일본어·한국어로도 표시됩니다. 배경 흐림이 머리카락 주변에 어두운 테두리를 남기던 문제도 고쳤습니다.
- **개선**：참고: 이 버전에서 조정한 사진의 기록은 이전 버전에서 읽을 수 없습니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1231-build-1707...v1.27.0101-build-0955) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-0955/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-0955/release-validation.json)
