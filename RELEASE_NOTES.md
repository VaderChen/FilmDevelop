[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/FilmDevelop-1.26.1231-build1707-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/FilmDevelop-1.26.1231-build1707-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/FilmYourPhoto-1.26.1231-build-1707-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1230 build 1827**。

- **修正**：修正 RAW 照片套用任何風格後都偏暗約一級：現在中間調的亮度與原片一致。已編輯過的照片維持原樣，新開啟或重設後的照片使用新的亮度。
- **新增**：新增 22 款底片風格。選單上可直接選用 10 款：Kodak HIE 紅外線、Polaroid 600、Polaroid 667、Agfa Ultra 50、Kodalith Ortho、Kodak Commercial Film、LomoChrome Turquoise、LomoChrome Metropolis、HARMAN Switch Azure 125 與鈀金相紙；另外 12 款與既有底片相近，收在「顯示所有底片」。多數依原廠資料表；LomoChrome 與 Switch Azure 參考公開的實拍照片，鈀金相紙參考論文與博物館原作。
- **改善**：底片選單精簡為 38 款，只留一眼就分得出來的風格；較接近的 44 款併入代表款。配方全部保留，已使用這些底片的照片不受影響，可從「顯示所有底片」叫出。
- **改善**：彩色負片的反差與顏色更接近印在相紙上的成品：白雲與天空不再發灰，VISION3、Portra、Gold 200 等重新校準彩度，SX-70 與三款黑白片不再平淡。只影響新選用的底片，已儲存的照片不變。
- **改善**：逐一檢查調整滑桿，修正拉到底也看不出變化或計算有誤的項目，例如白平衡、降噪、顯影時間與溫度、印相反差、紅暈；目前底片不適用的滑桿會停用。已儲存的照片沿用原本的計算。
- **新增**：新增「拍攝光線」，模擬日光片拍鎢絲燈或燈光片拍日光的偏色；相片材料新增 Ilfochrome、Kodak 2393 與 Fujifilm 3513DI。預設皆不啟用。
- **修正**：修正複製貼上會把修復筆刷帶到另一張照片、貼上調整可能取到其他底片的舊紀錄、批次匯出漏掉記住的邊框與日期；「恢復預設值」現在可以復原。
- **修正**：修正匯出照片可能缺少鏡頭名稱、ISO 或相機型號，以及 EXIF 面板把 0.6 秒等快門顯示錯誤；JPEG、PNG 與 HEIC 拉亮暗部後不再出現紫綠色帶。
- **改善**：底片的藥水、沖洗與掃描分頁加上分類小標題。請注意：以本版調整過的照片，其調整紀錄無法用舊版程式讀取。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-1827...v1.26.1231-build-1707) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/release-validation.json)

## English

Compared with: **1.26.1230 build 1827**。

- **Fixed**：Fix RAW photos turning about one stop too dark with every look: midtones now match the original. Photos you have already edited keep their appearance; newly opened or reset photos use the corrected brightness.
- **Added**：Add 22 film looks. Ten are on the menu: Kodak HIE infrared, Polaroid 600, Polaroid 667, Agfa Ultra 50, Kodalith Ortho, Kodak Commercial Film, LomoChrome Turquoise, LomoChrome Metropolis, HARMAN Switch Azure 125 and Palladium Print. The other 12 are close to existing films and are kept under Show all films. Most follow manufacturer data sheets; LomoChrome and Switch Azure use published sample photos, and Palladium Print uses a research paper and museum originals.
- **Improved**：The film menu is trimmed to 38 looks that are easy to tell apart; 44 similar ones are folded into a representative film. Every recipe is kept, photos that already use them are unaffected, and Show all films brings them back.
- **Improved**：Color negative looks are closer to prints on photographic paper: clouds and skies no longer turn gray, color is recalibrated for VISION3, Portra, Gold 200 and others, and SX-70 and three black-and-white films are no longer flat. Only newly chosen films change; saved photos do not.
- **Improved**：Every adjustment slider was checked, and those that did little or were calculated incorrectly are fixed, including white balance, noise reduction, development time and temperature, print contrast and halation. Sliders that do not apply to the current film are disabled. Saved photos keep the previous calculation.
- **Added**：Add Taking light, which simulates the color cast of daylight film under tungsten light or tungsten film in daylight. Add Ilfochrome, Kodak 2393 and Fujifilm 3513DI print materials. All are off by default.
- **Fixed**：Fix copy and paste carrying repair strokes to another photo, pasted adjustments sometimes using an old record from a different film, and batch export missing the remembered frame and date. Reset to Defaults can now be undone.
- **Fixed**：Fix exported photos sometimes missing the lens name, ISO or camera model, and the EXIF panel showing shutter speeds such as 0.6 seconds incorrectly. Brightening shadows in JPEG, PNG and HEIC photos no longer produces purple and green bands.
- **Improved**：The film’s Chemicals, Develop and Scan tabs now have section headings. Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-1827...v1.26.1231-build-1707) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/release-validation.json)

## 日本語

比較元：**1.26.1230 build 1827**。

- **修正**：RAW 写真にスタイルを適用すると約 1 段暗くなる問題を修正しました。中間調の明るさが元の写真と一致します。編集済みの写真はそのままで、新しく開いた写真とリセットした写真に適用されます。
- **追加**：フィルムスタイルを 22 種類追加しました。メニューには 10 種類を表示します：Kodak HIE 赤外線、Polaroid 600、Polaroid 667、Agfa Ultra 50、Kodalith Ortho、Kodak Commercial Film、LomoChrome Turquoise、LomoChrome Metropolis、HARMAN Switch Azure 125、パラジウムプリント。既存のフィルムに近い残り 12 種類は「すべてのフィルムを表示」にあります。多くはメーカーのデータシートに基づき、LomoChrome と Switch Azure は公開されている作例、パラジウムプリントは論文と美術館の所蔵作品を参考にしています。
- **改善**：フィルムメニューを、ひと目で違いがわかる 38 種類に絞りました。似ている 44 種類は代表のフィルムにまとめています。レシピはすべて残っており、使用中の写真に影響はありません。「すべてのフィルムを表示」で呼び出せます。
- **改善**：カラーネガのコントラストと色が、印画紙に焼いた仕上がりに近づきました。雲や空が灰色にくすまなくなり、VISION3、Portra、Gold 200 などの彩度を調整し直しました。SX-70 と白黒 3 種類の平板さも改善しています。新しく選んだフィルムだけに適用され、保存済みの写真は変わりません。
- **改善**：すべての調整スライダーを点検し、動かしても変化が見えないものや計算に誤りがあったものを修正しました（ホワイトバランス、ノイズ低減、現像時間と温度、プリントのコントラスト、ハレーションなど）。現在のフィルムに合わないスライダーは無効になります。保存済みの写真は以前の計算のままです。
- **追加**：デイライトフィルムを電球の下で、またはタングステンフィルムを日光の下で撮ったときの色かぶりを再現する「撮影光」を追加しました。プリント材料には Ilfochrome、Kodak 2393、Fujifilm 3513DI を追加しました。いずれも初期状態ではオフです。
- **修正**：コピーと貼り付けで修復ブラシが別の写真に移る問題、調整の貼り付けで別のフィルムの古い記録が使われることがある問題、一括書き出しで記憶したフレームと日付が反映されない問題を修正しました。「既定値に戻す」も元に戻せるようになりました。
- **修正**：書き出した写真にレンズ名、ISO、カメラの機種名が入らないことがある問題と、EXIF パネルで 0.6 秒などのシャッター速度が正しく表示されない問題を修正しました。JPEG、PNG、HEIC の暗部を明るくしても、紫や緑の縞が出なくなりました。
- **改善**：フィルムの「現像薬品」「現像」「スキャン」の各タブに分類の見出しを追加しました。ご注意：このバージョンで調整した写真の記録は、古いバージョンでは読み込めません。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-1827...v1.26.1231-build-1707) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/release-validation.json)

## 한국어

비교 버전: **1.26.1230 build 1827**。

- **수정**：RAW 사진에 스타일을 적용하면 약 1스톱 어두워지던 문제를 수정했습니다. 이제 중간 톤의 밝기가 원본과 일치합니다. 이미 편집한 사진은 그대로이며, 새로 열거나 초기화한 사진부터 적용됩니다.
- **추가**：필름 스타일 22종을 추가했습니다. 메뉴에는 10종이 표시됩니다: Kodak HIE 적외선, Polaroid 600, Polaroid 667, Agfa Ultra 50, Kodalith Ortho, Kodak Commercial Film, LomoChrome Turquoise, LomoChrome Metropolis, HARMAN Switch Azure 125, 팔라듐 인화. 기존 필름과 비슷한 나머지 12종은 ‘모든 필름 표시’에 있습니다. 대부분 제조사 자료를 따르며, LomoChrome과 Switch Azure는 공개된 예시 사진을, 팔라듐 인화는 논문과 박물관 원작을 참고했습니다.
- **개선**：필름 메뉴를 한눈에 구분되는 38종으로 간추렸습니다. 비슷한 44종은 대표 필름으로 묶었습니다. 레시피는 모두 남아 있고 이미 사용한 사진에는 영향이 없으며, ‘모든 필름 표시’로 다시 볼 수 있습니다.
- **개선**：컬러 네거티브의 대비와 색이 인화지에 뽑은 결과에 더 가까워졌습니다. 구름과 하늘이 회색으로 탁해지지 않고, VISION3, Portra, Gold 200 등의 채도를 다시 보정했으며, SX-70과 흑백 필름 3종의 밋밋함도 개선했습니다. 새로 선택한 필름에만 적용되며 저장된 사진은 바뀌지 않습니다.
- **개선**：모든 조정 슬라이더를 점검해 움직여도 변화가 없거나 계산이 잘못된 항목을 수정했습니다(화이트 밸런스, 노이즈 감소, 현상 시간과 온도, 인화 대비, 할레이션 등). 현재 필름에 맞지 않는 슬라이더는 비활성화됩니다. 저장된 사진은 이전 계산을 유지합니다.
- **추가**：주광용 필름을 텅스텐 조명에서, 또는 텅스텐용 필름을 햇빛에서 촬영했을 때의 색 치우침을 재현하는 ‘촬영 광원’을 추가했습니다. 인화 재료에는 Ilfochrome, Kodak 2393, Fujifilm 3513DI를 추가했습니다. 기본값은 모두 꺼짐입니다.
- **수정**：복사와 붙여넣기에서 복구 브러시가 다른 사진으로 옮겨지는 문제, 조정을 붙여넣을 때 다른 필름의 이전 기록이 쓰일 수 있는 문제, 일괄 내보내기에서 기억된 프레임과 날짜가 빠지는 문제를 수정했습니다. ‘기본값 복원’도 이제 실행 취소할 수 있습니다.
- **수정**：내보낸 사진에 렌즈 이름, ISO 또는 카메라 모델이 빠질 수 있는 문제와 EXIF 패널에서 0.6초 같은 셔터 속도가 잘못 표시되던 문제를 수정했습니다. JPEG, PNG, HEIC의 어두운 부분을 밝게 해도 보라색·녹색 띠가 생기지 않습니다.
- **개선**：필름의 ‘현상 약품’, ‘현상’, ‘스캔’ 탭에 분류 제목을 추가했습니다. 참고: 이 버전에서 조정한 사진의 기록은 이전 버전에서 읽을 수 없습니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-1827...v1.26.1231-build-1707) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1231-build-1707/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1231-build-1707/release-validation.json)
