[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/FilmDevelop-1.27.0102-build0211-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/FilmDevelop-1.27.0102-build0211-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/FilmYourPhoto-1.27.0102-build-0211-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.27.0101 build 2157**。

- **修正**：修正 macOS 上 RAW 照片的鮮豔亮部變色：強光下的螢光黃綠衣服等物體，套用風格後最亮處不再變成橘色。原因是感光元件的綠色先達到上限，改依旁邊同色的像素補回；使用軟體 RAW 解碼時沒有這個問題。
- **修正**：修正 Gold 200 在風格強度低於 100 時，白色窗戶與天空等亮部偏藍；中間調幾乎不變。
- **新增**：新增「更新計算」：已編輯的照片維持原本的外觀，需要套用上面的修正時，按右側調整區上方的「更新計算」即可；各項數值不變，可以還原。選取多張照片後按右鍵，也能一起更新。
- **新增**：新增「重複曝光」：在底片的「沖洗」分頁選擇第二張照片，兩張的光量在感光之前相加後一起沖洗，可調整比例、大小、位置與左右翻轉。
- **改善**：每張照片使用自己的顆粒、灰塵與刮痕排列，不再所有照片都相同；只影響新選用的風格。
- **改善**：請注意：以本版調整過的照片，其調整紀錄無法用舊版程式讀取。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-2157...v1.27.0102-build-0211) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/release-validation.json)

## English

Compared with: **1.27.0101 build 2157**。

- **Fixed**：Fix vivid highlights changing color in RAW photos on macOS: brightly lit objects such as fluorescent yellow-green clothing no longer turn orange at their brightest once a look is applied. The green sensor channel was clipping first; it is now rebuilt from nearby pixels of the same color. The software RAW decoder was not affected.
- **Fixed**：Fix Gold 200 tinting whites such as windows and bright skies blue when Style Strength is below 100. Midtones are practically unchanged.
- **Added**：Add Update calculation: photos you have already edited keep their look. To apply the fixes above, press Update calculation at the top of the adjustment panel; every setting keeps its value and you can undo it. To update several photos at once, select them and right-click.
- **Added**：Add Double exposure: choose a second photo on the Develop tab of a film look. The light from both photos is added before the film is exposed and developed together, with controls for share, size, position and mirroring.
- **Improved**：Each photo now has its own grain, dust and scratch pattern instead of sharing one. This applies to newly chosen looks only.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-2157...v1.27.0102-build-0211) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/release-validation.json)

## 日本語

比較元：**1.27.0101 build 2157**。

- **修正**：macOS で RAW 写真の鮮やかなハイライトの色が変わる問題を修正しました。強い光が当たった蛍光イエローグリーンの服などが、スタイル適用後に最も明るい部分だけオレンジ色にならなくなります。センサーの緑が先に飽和することが原因で、近くの同じ色の画素から補うようにしました。ソフトウェア RAW デコードではこの問題は起きません。
- **修正**：Gold 200 でスタイル強度が 100 未満のとき、白い窓や明るい空などのハイライトが青く寄る問題を修正しました。中間調はほとんど変わりません。
- **追加**：「計算を更新」を追加しました。編集済みの写真は元の見た目のままです。上の修正を適用するには、右側の調整欄の上にある「計算を更新」を押してください。各設定の数値は変わらず、取り消しもできます。複数の写真を選んで右クリックすると、まとめて更新できます。
- **追加**：「多重露光」を追加しました。フィルムの「現像」タブで 2 枚目の写真を選ぶと、2 枚の光量を感光前に足し合わせて一緒に現像します。比率、大きさ、位置、左右反転を調整できます。
- **改善**：粒子、ほこり、傷の配置が写真ごとに異なるようになりました。以前はすべての写真で同じでした。新しく選んだスタイルだけに適用されます。
- **改善**：ご注意：このバージョンで調整した写真の記録は、古いバージョンでは読み込めません。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-2157...v1.27.0102-build-0211) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/release-validation.json)

## 한국어

비교 버전: **1.27.0101 build 2157**。

- **수정**：macOS에서 RAW 사진의 선명한 하이라이트 색이 바뀌던 문제를 수정했습니다. 강한 빛을 받은 형광 연두색 옷 같은 물체가 스타일을 적용한 뒤 가장 밝은 부분에서 주황색으로 변하지 않습니다. 센서의 녹색이 먼저 한계에 도달한 것이 원인이며, 가까운 같은 색 픽셀을 바탕으로 복원합니다. 소프트웨어 RAW 디코딩에서는 이 문제가 없었습니다.
- **수정**：Gold 200에서 스타일 강도가 100보다 낮을 때 흰 창문이나 밝은 하늘 같은 하이라이트가 파랗게 치우치던 문제를 수정했습니다. 중간톤은 거의 그대로입니다.
- **추가**：‘계산 업데이트’를 추가했습니다. 이미 편집한 사진은 원래 모습을 유지합니다. 위의 수정 사항을 적용하려면 오른쪽 조정 영역 위쪽의 ‘계산 업데이트’를 누르세요. 설정값은 그대로이며 되돌릴 수 있습니다. 여러 사진을 선택하고 마우스 오른쪽 버튼을 누르면 한꺼번에 업데이트할 수 있습니다.
- **추가**：‘다중 노출’을 추가했습니다. 필름의 ‘현상’ 탭에서 두 번째 사진을 고르면 두 사진의 빛을 감광 전에 더한 뒤 함께 현상합니다. 비율, 크기, 위치, 좌우 반전을 조정할 수 있습니다.
- **개선**：입자, 먼지, 긁힘의 배치가 사진마다 달라집니다. 이전에는 모든 사진이 같았습니다. 새로 선택한 스타일에만 적용됩니다.
- **개선**：참고: 이 버전에서 조정한 사진의 기록은 이전 버전에서 읽을 수 없습니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-2157...v1.27.0102-build-0211) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0102-build-0211/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0102-build-0211/release-validation.json)
