[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/FilmDevelop-1.26.1230-build1827-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/FilmDevelop-1.26.1230-build1827-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/FilmYourPhoto-1.26.1230-build-1827-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.26.1230 build 0845**。

- **新增**：新增 10 款底片風格：Autochrome、Dufaycolor、Agfacolor、Agfa Vista 200、Technical Pan、Polaroid Spectra、Polaroid 669、Fujifilm Instax、Cyanotype（藍曬）與 Albumen Print（蛋白相紙）。Vista 200、Technical Pan 與即影即有依原廠資料；其他依論文與實測光譜重建，沒有公布的部分（如 Autochrome 的反差、Agfacolor 的層間抑制）為設計值。
- **新增**：新增「底片過期」與「染料褪色」：前者依 NASA 的量測模擬底片存放多年累積的灰霧，後者依實測速率模擬彩色照片老化後的偏色。預設皆不啟用，沒有適用資料的底片會停用。
- **新增**：新增「預先曝光」：讓整張底片均勻多受一點弱光，柔化反差、抬高暗部，並可選擇補光的冷暖。預設不啟用。
- **新增**：黑白風格新增「正片染色」：重現默片時代印在染色片基上的 16 種顏色，依 Kodak 1929 年公布的資料重建，可與相片調色併用。預設不啟用。
- **改善**：長時間曝光可改用各款底片的原廠補償表計算感度下降與偏色；「虛擬曝光秒數」改為快門刻度，每格約 1/3 級。
- **修正**：重新點選目前的底片時，不再多出一步沒有變化的復原，也不再清掉重做紀錄。
- **修正**：修正英、日、韓文介面的單位「級」一直顯示中文，並停用對目前底片沒有作用的滑桿。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/release-validation.json)

## English

Compared with: **1.26.1230 build 0845**。

- **Added**：Add 10 film looks: Autochrome, Dufaycolor, Agfacolor, Agfa Vista 200, Technical Pan, Polaroid Spectra, Polaroid 669, Fujifilm Instax, Cyanotype and Albumen Print. Vista 200, Technical Pan and the instant films follow manufacturer data; the others are rebuilt from papers and measured spectra, with design values where nothing was published, such as Autochrome contrast and Agfacolor interlayer inhibition.
- **Added**：Add Expired film and Dye fading. The first uses NASA measurements to simulate the fog film gathers over years of storage; the second uses measured rates to simulate how color photos shift as they age. Both are off by default and disabled for films without suitable data.
- **Added**：Add Pre-flash: a weak, even extra exposure over the whole film that softens contrast and lifts shadows, with adjustable warm or cool light. Off by default.
- **Added**：Add Base tint for black-and-white looks: 16 silent-era colors from prints made on pre-tinted film, rebuilt from data Kodak published in 1929. It can be combined with photo toning and is off by default.
- **Improved**：Long exposures can now use each film’s published compensation table for speed loss and color shift. Virtual exposure duration now moves in shutter-speed steps of about 1/3 stop.
- **Fixed**：Selecting the current film again no longer adds an empty undo step or clears the redo history.
- **Fixed**：Fix the “stops” unit always appearing in Chinese in the English, Japanese and Korean interface, and disable sliders that have no effect on the current film.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/release-validation.json)

## 日本語

比較元：**1.26.1230 build 0845**。

- **追加**：フィルムスタイルを 10 種類追加：Autochrome、Dufaycolor、Agfacolor、Agfa Vista 200、Technical Pan、Polaroid Spectra、Polaroid 669、Fujifilm Instax、Cyanotype（サイアノタイプ）、Albumen Print（鶏卵紙）。Vista 200、Technical Pan、インスタントはメーカーのデータに基づきます。その他は論文と実測の分光データから再現し、Autochrome のコントラストや Agfacolor の層間抑制など公表のない部分は設計値です。
- **追加**：「期限切れフィルム」と「染料の退色」を追加しました。前者は NASA の測定に基づき、長年の保管でフィルムにたまるカブリを再現します。後者は実測の速度に基づき、カラー写真が古くなったときの色の変化を再現します。初期状態ではオフで、適切なデータがないフィルムでは使えません。
- **追加**：「プレフラッシュ」を追加しました。フィルム全体に弱い均一な光を加えてコントラストを和らげ、暗部を持ち上げます。光の色も暖色から寒色まで選べます。初期状態ではオフです。
- **追加**：白黒スタイルに「ベースの染色」を追加しました。染色済みのフィルムに焼き付けた無声映画時代の 16 色を、Kodak が 1929 年に公表したデータから再現します。調色と併用でき、初期状態ではオフです。
- **改善**：長時間露光で、各フィルムのメーカー補正表に基づく感度低下と色の偏りを計算できるようになりました。「仮想露光秒数」は、約 1/3 段刻みのシャッター目盛りに変わりました。
- **修正**：現在のフィルムをもう一度選んでも、変化のない「元に戻す」の履歴が増えたり、「やり直し」の履歴が消えたりしなくなりました。
- **修正**：英語、日本語、韓国語の画面で単位「段」が中国語のまま表示される問題を修正し、現在のフィルムに効果のないスライダーを無効にしました。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/release-validation.json)

## 한국어

비교 버전: **1.26.1230 build 0845**。

- **추가**：필름 스타일 10종을 추가했습니다: Autochrome, Dufaycolor, Agfacolor, Agfa Vista 200, Technical Pan, Polaroid Spectra, Polaroid 669, Fujifilm Instax, Cyanotype(청사진), Albumen Print(알부민 인화지). Vista 200, Technical Pan과 즉석 필름은 제조사 자료를 따르며, 나머지는 논문과 실측 분광 자료로 재현했습니다. Autochrome의 대비나 Agfacolor의 층간 억제처럼 공개되지 않은 부분은 설계값입니다.
- **추가**：‘유통기한 지난 필름’과 ‘염료 퇴색’을 추가했습니다. 전자는 NASA 측정값을 바탕으로 오래 보관한 필름에 쌓이는 포그를, 후자는 실측 속도를 바탕으로 오래된 컬러 사진의 색 변화를 재현합니다. 기본값은 꺼짐이며, 알맞은 자료가 없는 필름에서는 사용할 수 없습니다.
- **추가**：‘프리플래시’를 추가했습니다. 필름 전체에 약하고 고른 빛을 더해 대비를 부드럽게 하고 암부를 들어 올리며, 빛의 색도 따뜻하거나 차갑게 조절할 수 있습니다. 기본값은 꺼짐입니다.
- **추가**：흑백 스타일에 ‘베이스 염색’을 추가했습니다. 미리 염색한 필름에 인화하던 무성영화 시대의 16가지 색을 Kodak이 1929년에 공개한 자료로 재현했습니다. 사진 조색과 함께 쓸 수 있으며 기본값은 꺼짐입니다.
- **개선**：장시간 노출에서 각 필름의 제조사 보정표로 감도 저하와 색 치우침을 계산할 수 있습니다. ‘가상 노출 시간’은 약 1/3스톱 간격의 셔터 눈금으로 바뀌었습니다.
- **수정**：현재 필름을 다시 선택해도 변화 없는 실행 취소 단계가 생기거나 다시 실행 기록이 지워지지 않습니다.
- **수정**：영어, 일본어, 한국어 화면에서 ‘스톱’ 단위가 계속 중국어로 표시되던 문제를 수정하고, 현재 필름에 효과가 없는 슬라이더를 비활성화했습니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.26.1230-build-1827/release-validation.json)
