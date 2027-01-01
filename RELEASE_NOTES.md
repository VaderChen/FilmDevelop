[繁體中文](#繁體中文) · [English](#english) · [日本語](#日本語) · [한국어](#한국어)

[macOS Apple Silicon DMG](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/FilmDevelop-1.27.0101-build2157-macos-arm64.dmg) · [Windows x64 Beta](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/FilmDevelop-1.27.0101-build2157-windows-x64-portable.zip) · [Swift Mac upgrade](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/FilmYourPhoto-1.27.0101-build-2157-arm64.dmg) · [SHA-256](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/SHA256SUMS.txt)

## 繁體中文

相較版本：**1.27.0101 build 0955**。

- **新增**：新增「灰塵與刮痕」：在底片表面加上灰塵、細毛與走片刮痕，大小與數量參考 35 mm 底片的實測統計。負片的成品是白點與白線，正片是黑的；裁切時不會移動，也可以換一組排列。在底片的「沖洗」分頁，預設不啟用。
- **新增**：掃描來源的「底片」改稱「底片沖掃」，並新增三項沖印店掃描時的處理：「自動加減光」壓低過亮的天空、提亮暗部；「自動灰平衡」只修正明確的色偏；「掃描銳化」讓邊緣俐落、彩色顆粒平順。預設皆不啟用。
- **新增**：新增 2 款老照片風格：1970s Color Print（在相簿放了約五十年的彩色相片，偏紅泛黃）與 Faded Eastmancolor（褪色約三十年的電影拷貝，幾乎只剩洋紅）。褪色速率依 Kodak 公布的資料；Faded Eastmancolor 的黃與洋紅沒有公布值，依實際拷貝估計。
- **新增**：「染料褪色」新增「保存濕度」與「展示照度」：乾燥偏紅、潮濕泛黃，長期見光則偏青綠；年數上限由 40 年延長到 60 年。
- **新增**：日期印字可選擇拍攝日期或今天，並新增日期背格式 'YY MM DD；外框新增真實比例的 35 mm 底片齒孔。已儲存的照片維持原本的日期設定。
- **改善**：Cross Process（正片負沖）依同場景的實拍對照重新校正：反差與彩度更高，暗部與中間調偏綠、亮部偏黃，白色不再發灰偏紅。只影響新選用的風格，已儲存的照片不變。
- **修正**：修正過期底片切換掃描來源時，預覽顏色停在舊畫面；修正亮部、中調、暗部的「顆粒」與「高光補償」滑桿有一段沒有作用，以及部分滑桿要等預覽算完才能調整。
- **改善**：請注意：以本版調整過的照片，其調整紀錄無法用舊版程式讀取。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-0955...v1.27.0101-build-2157) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/desktop/RESTORATION.md)

[完整更新紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/CHANGELOG.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/README.md) · [驗證紀錄 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/release-validation.json)

## English

Compared with: **1.27.0101 build 0955**。

- **Added**：Add Dust & scratches: dust, fine hairs and film-transport scratches on the film surface, with sizes and counts based on measurements of 35 mm film. They come out white with negatives and black with slides, stay in place when you crop, and can be rearranged. Find it on the Develop tab of a film look; off by default.
- **Added**：The Film scan source is now called Develop & scan, with three steps a photo lab applies while scanning: Auto dodge and burn holds back bright skies and lifts shadows, Auto gray balance corrects only clear color casts, and Scan sharpening makes edges crisper while smoothing color grain. All are off by default.
- **Added**：Add 2 aged looks: 1970s Color Print, a color snapshot kept in an album for about fifty years that has turned reddish and yellow, and Faded Eastmancolor, a movie release print faded for about thirty years with little but magenta left. Fading rates follow data published by Kodak; yellow and magenta in Faded Eastmancolor have no published figures and are estimated from real prints.
- **Added**：Dye fading gains Storage humidity and Display light: dry storage turns prints reddish, damp storage yellows them, and long exposure to light shifts them toward cyan-green. The maximum is extended from 40 to 60 years.
- **Added**：Date stamps can use the date taken or today, with a new camera-back format, 'YY MM DD. Frames add a 35 mm film border with true-to-scale sprocket holes. Saved photos keep their current date setting.
- **Improved**：Cross Process is recalibrated against side-by-side shots of the same scenes: higher contrast and color, green shadows and midtones, yellow highlights, and whites that no longer look gray and reddish. Only newly chosen looks change; saved photos do not.
- **Fixed**：Fix the preview keeping its old colors when switching the scan source on expired film. Also fix dead ranges in the highlight, midtone and shadow Grain sliders and in Highlight compensation, and some sliders staying disabled until the preview finished.
- **Improved**：Please note: adjustments made in this version cannot be read by older versions of the app.

[Source comparison](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-0955...v1.27.0101-build-2157) · [Validation record](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/desktop/RESTORATION.md)

[Full changelog](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/CHANGELOG.en.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/README.en.md) · [Validation record (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/release-validation.json)

## 日本語

比較元：**1.27.0101 build 0955**。

- **追加**：「ほこりと傷」を追加しました。フィルム表面のほこり、細い繊維、フィルム送りによる傷を加えます。大きさと数は 35mm フィルムの実測統計を参考にしています。ネガでは白い点と線、ポジでは黒くなり、トリミングしても位置は動かず、配置も切り替えられます。フィルムの「現像」タブにあり、初期設定ではオフです。
- **追加**：スキャン元の「フィルム」を「現像＋スキャン」に改称し、写真店がスキャン時に行う 3 つの処理を追加しました。「自動覆い焼き」は明るすぎる空を抑えて暗部を持ち上げ、「自動グレーバランス」ははっきりした色かぶりだけを補正し、「スキャンシャープネス」は輪郭をくっきりさせながらカラー粒子を滑らかにします。いずれも初期設定ではオフです。
- **追加**：経年変化したスタイルを 2 種類追加しました：1970s Color Print（アルバムで約 50 年保管され、赤みと黄ばみが出たカラー写真）と Faded Eastmancolor（約 30 年で退色し、ほぼマゼンタだけが残った上映用プリント）。退色の速さは Kodak の公表データに基づきます。Faded Eastmancolor の黄とマゼンタは公表値がないため、実際のプリントから推定しています。
- **追加**：「染料の退色」に「保管時の湿度」と「展示時の照度」を追加しました。乾燥では赤み、湿気では黄ばみ、長く光に当たると青緑に寄ります。年数の上限も 40 年から 60 年に延ばしました。
- **追加**：日付の写し込みで撮影日と今日を選べるようになり、デートバック形式の 'YY MM DD も追加しました。フレームには実寸比の 35mm フィルムのパーフォレーションを追加しています。保存済みの写真の日付設定は変わりません。
- **改善**：Cross Process（クロスプロセス）を、同じ場面を撮り比べた実写に合わせて調整し直しました。コントラストと彩度が高まり、暗部と中間調は緑、ハイライトは黄に寄り、白が灰色や赤みを帯びません。新しく選んだスタイルだけに適用され、保存済みの写真は変わりません。
- **修正**：期限切れフィルムでスキャン元を切り替えたとき、プレビューの色が前のまま残る問題を修正しました。ハイライト・中間調・シャドウの「粒子」と「ハイライト補償」のスライダーに効かない区間があった問題、一部のスライダーがプレビューの計算が終わるまで操作できない問題も修正しています。
- **改善**：ご注意：このバージョンで調整した写真の記録は、古いバージョンでは読み込めません。

[ソースの差分](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-0955...v1.27.0101-build-2157) · [検証記録](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/desktop/RESTORATION.md)

[変更履歴](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/CHANGELOG.ja.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/README.ja.md) · [検証記録 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/release-validation.json)

## 한국어

비교 버전: **1.27.0101 build 0955**。

- **추가**：‘먼지와 긁힘’을 추가했습니다. 필름 표면의 먼지, 가는 보풀, 필름 이송으로 생긴 긁힘을 더합니다. 크기와 개수는 35mm 필름의 실측 통계를 참고했습니다. 네거티브에서는 흰 점과 선, 포지티브에서는 검은색으로 나타나고, 잘라내도 위치가 움직이지 않으며 배치를 바꿀 수도 있습니다. 필름의 ‘현상’ 탭에 있으며 기본값은 꺼짐입니다.
- **추가**：스캔 원본의 ‘필름’을 ‘현상＋스캔’으로 바꾸고, 사진관이 스캔할 때 하는 처리 세 가지를 추가했습니다. ‘자동 닷지·번’은 지나치게 밝은 하늘을 누르고 암부를 밝히며, ‘자동 그레이 밸런스’는 뚜렷한 색 치우침만 바로잡고, ‘스캔 선명화’는 윤곽을 또렷하게 하면서 컬러 입자를 부드럽게 합니다. 기본값은 모두 꺼짐입니다.
- **추가**：오래된 사진 스타일 2종을 추가했습니다: 1970s Color Print(앨범에 약 50년 보관되어 붉고 누렇게 변한 컬러 사진)와 Faded Eastmancolor(약 30년 동안 퇴색해 거의 마젠타만 남은 상영용 프린트). 퇴색 속도는 Kodak이 공개한 자료를 따르며, Faded Eastmancolor의 노랑과 마젠타는 공개된 값이 없어 실제 프린트에서 추정했습니다.
- **추가**：‘염료 퇴색’에 ‘보관 습도’와 ‘전시 조도’를 추가했습니다. 건조하면 붉어지고, 습하면 누렇게 변하며, 오래 빛을 받으면 청록색으로 기웁니다. 최대 기간도 40년에서 60년으로 늘렸습니다.
- **추가**：날짜 찍기에서 촬영 날짜와 오늘을 선택할 수 있고, 카메라 날짜 형식 'YY MM DD도 추가했습니다. 프레임에는 실제 비율의 35mm 필름 구멍을 추가했습니다. 저장된 사진의 날짜 설정은 그대로 유지됩니다.
- **개선**：Cross Process(크로스 프로세스)를 같은 장면을 비교 촬영한 사진에 맞춰 다시 보정했습니다. 대비와 채도가 높아지고, 암부와 중간톤은 녹색, 하이라이트는 노란색으로 기울며, 흰색이 칙칙하거나 붉어지지 않습니다. 새로 선택한 스타일에만 적용되며 저장된 사진은 바뀌지 않습니다.
- **수정**：유통기한 지난 필름에서 스캔 원본을 바꿀 때 미리보기 색이 이전 상태로 남던 문제를 수정했습니다. 하이라이트·중간톤·암부의 ‘입자’와 ‘하이라이트 보정’ 슬라이더에 효과가 없는 구간이 있던 문제와, 일부 슬라이더를 미리보기 계산이 끝날 때까지 조절할 수 없던 문제도 고쳤습니다.
- **개선**：참고: 이 버전에서 조정한 사진의 기록은 이전 버전에서 읽을 수 없습니다.

[소스 변경 비교](https://github.com/VaderChen/FilmDevelop/compare/v1.27.0101-build-0955...v1.27.0101-build-2157) · [검증 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/desktop/RESTORATION.md)

[전체 변경 기록](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/CHANGELOG.ko.md) · [README](https://github.com/VaderChen/FilmDevelop/blob/v1.27.0101-build-2157/README.ko.md) · [검증 기록 (JSON)](https://github.com/VaderChen/FilmDevelop/releases/download/v1.27.0101-build-2157/release-validation.json)
