window.PhotoLocalizationData = {
  "按住 Shift＋滾輪調整筆刷大小。": ["Hold Shift and scroll to change brush size.", "Shift を押しながらスクロールしてブラシサイズを調整します。", "Shift를 누른 채 스크롤하여 브러시 크기를 조절하세요."],
  "液化筆刷": ["Liquify brush", "ゆがみブラシ", "유동화 브러시"],
  "液化筆刷：拖曳照片，局部推移或還原畫面。": ["Liquify brush: drag to locally warp or restore the image.", "ゆがみブラシ：ドラッグして画像の一部を変形・復元します。", "유동화 브러시: 드래그하여 이미지 일부를 변형하거나 복원합니다."],
  "筆刷模式": ["Brush mode", "ブラシモード", "브러시 모드"],
  "推移": ["Push", "押し出し", "밀기"],
  "局部還原": ["Restore locally", "部分的に復元", "부분 복원"],
  "半徑": ["Radius", "半径", "반경"],
  "正在套用液化…": ["Applying liquify…", "ゆがみを適用中…", "유동화 적용 중…"],
  "正在準備液化預覽…": ["Preparing liquify preview…", "ゆがみプレビューを準備中…", "유동화 미리보기 준비 중…"],
  "拖曳以局部變形": ["Drag to warp locally", "ドラッグして部分変形", "드래그하여 부분 변형"],
  "無法準備液化預覽，請重新開啟液化工具。": ["Cannot prepare the liquify preview. Reopen the liquify tool.", "ゆがみプレビューを準備できません。ツールを開き直してください。", "유동화 미리보기를 준비할 수 없습니다. 도구를 다시 여세요."],
  "無法載入液化預覽，請重新開啟液化工具。": ["Cannot load the liquify preview. Reopen the liquify tool.", "ゆがみプレビューを読み込めません。ツールを開き直してください。", "유동화 미리보기를 불러올 수 없습니다. 도구를 다시 여세요."],
  "液化未完成，已保留上一筆編輯。": ["Liquify was not applied. Your previous edit is retained.", "ゆがみを適用できませんでした。直前の編集は保持されています。", "유동화가 적용되지 않았습니다. 이전 편집은 유지됩니다."],
  "MLX 需要 Apple Silicon；此平台請下載 GGUF 主模型與對應的 mmproj。": ["MLX requires Apple Silicon. On this platform, download a GGUF model and its matching mmproj.", "MLX には Apple Silicon が必要です。このプラットフォームでは GGUF モデルと対応する mmproj をダウンロードしてください。", "MLX에는 Apple Silicon이 필요합니다. 이 플랫폼에서는 GGUF 모델과 호환되는 mmproj를 다운로드하세요."],
  "檔案": ["File", "ファイル", "파일"],
  "結束": ["Quit", "終了", "종료"],
  "顯示": ["View", "表示", "보기"],
  "加速設定請使用「系統原生解析」與「系統原生加速」；內建軟體解析與 Vulkan 模式是為 Windows 平台做準備，目前供測試使用。": ["For acceleration settings, use System native decoding and System native acceleration. Built-in software decoding and Vulkan are testing modes in preparation for Windows.", "高速化設定では「システム標準の解析」と「システム標準の高速化」を使用してください。内蔵ソフトウェア解析と Vulkan は Windows 対応の準備用で、現在はテスト向けです。", "가속 설정은 시스템 기본 디코딩과 시스템 기본 가속을 사용하세요. 내장 소프트웨어 디코딩과 Vulkan은 Windows 지원을 준비하는 테스트 모드입니다."],
  "新增獨立的 RAW 解析與計算加速選項，透過共用後端套用於預覽及單張、批次匯出。": ["Added separate RAW decoding and compute acceleration settings, shared by previews and single or batch exports.", "RAW 解析と演算の高速化を個別に選択でき、プレビューと一枚・一括書き出しで共用します。", "RAW 디코딩과 연산 가속을 각각 선택할 수 있으며 미리보기와 단일·일괄 내보내기에 공통으로 적용합니다."],
  "新增 RAW「啟用鏡頭修正」，預設開啟，使用系統提供的校正並同步套用於預覽與匯出。": ["Added Enable lens correction for RAW, on by default, using system-supplied corrections in previews and exports.", "RAW の「レンズ補正を有効にする」を追加。初期値はオンで、システムの補正をプレビューと書き出しに適用します。", "RAW 렌즈 보정 옵션을 추가했습니다. 기본값은 켜짐이며 시스템 보정을 미리보기와 내보내기에 적용합니다."],
  "Vulkan 的連續底片、顯影與強度混合保留在 GPU，減少階段間重複傳輸；掃描依原有處理順序執行。": ["Consecutive Vulkan film, development and strength-blending stages now keep images on the GPU, reducing transfers. Scanning retains its original processing order.", "連続する Vulkan のフィルム・現像・強度合成を GPU 上に保持し、転送を削減しました。スキャンの処理順序は維持します。", "연속된 Vulkan 필름·현상·강도 혼합 단계에서 이미지를 GPU에 유지하여 전송을 줄였습니다. 스캔은 기존 처리 순서를 유지합니다."],
  "修正 C++／Vulkan 在大尺寸影像的顯影取樣差異，改善與系統原生成品的一致性。": ["Corrected C++/Vulkan development sampling on large images to improve agreement with native output.", "大きな画像での C++／Vulkan 現像サンプリングを修正し、システム標準の出力との一致を改善しました。", "대형 이미지의 C++/Vulkan 현상 샘플링을 수정하여 시스템 기본 결과와의 일치도를 높였습니다."],
  "改善切換後端、結束處理與錯誤時的資源釋放，並修正內建 RAW 建置的附加檔案判斷。": ["Improved resource cleanup when switching backends, finishing processing and handling errors; fixed auxiliary-file handling in the built-in RAW build.", "方式切り替え、処理終了、エラー時のリソース解放を改善し、内蔵 RAW ビルドの付随ファイル判定を修正しました。", "백엔드 전환, 처리 종료 및 오류 시 리소스 해제를 개선하고 내장 RAW 빌드의 보조 파일 처리를 수정했습니다."],

  "啟用鏡頭修正": ["Enable lens correction", "レンズ補正を有効にする", "렌즈 보정 활성화"],
  "預設開啟，使用系統 RAW 解析器提供的鏡頭校正，預覽與匯出同步套用。僅適用支援校正的 RAW；內建軟體解析、內嵌 JPEG 與一般圖片不套用。": ["On by default. Uses lens correction supplied by the system RAW decoder for previews and exports. Only supported RAW files are corrected; software decoding, embedded JPEGs and regular images are unaffected.", "初期値はオン。対応する RAW にシステムのレンズ補正を適用し、プレビューと書き出しに反映します。内蔵ソフトウェア解析、埋め込み JPEG、通常の画像には適用しません。", "기본값은 켜짐입니다. 지원되는 RAW에 시스템 렌즈 보정을 적용하며 미리보기와 내보내기에 반영합니다. 내장 소프트웨어 디코딩, 내장 JPEG 및 일반 이미지에는 적용하지 않습니다."],

  "內建軟體解析 (測試中)": ["Built-in software decoding (testing)", "内蔵ソフトウェア解析（テスト中）", "내장 소프트웨어 디코딩 (테스트 중)"],

  "內建解析器無法解析這張 RAW，已改用系統原生解析；其他照片仍優先使用內建軟體解析。": ["The built-in decoder could not decode this RAW. System decoding is used for this photo; other photos still prefer the built-in decoder.", "内蔵デコーダーでこの RAW を解析できないため、この写真はシステム標準で解析します。他の写真は引き続き内蔵解析を優先します。", "내장 디코더가 이 RAW를 처리할 수 없어 이 사진은 시스템 디코더를 사용합니다. 다른 사진은 계속 내장 디코더를 우선 사용합니다."],
  "目前照片使用系統原生解析，內建解析器無法解析此檔案。": ["This photo uses system decoding because the built-in decoder cannot decode this file.", "このファイルを内蔵デコーダーで解析できないため、現在の写真はシステム標準で解析しています。", "내장 디코더가 이 파일을 처리할 수 없어 현재 사진은 시스템 디코더를 사용합니다."],

  "加速": ["Acceleration", "高速化", "가속"],
  "計算加速": ["Compute acceleration", "演算の高速化", "연산 가속"],
  "正在切換計算加速": ["Switching compute acceleration", "演算の高速化を切り替え中", "연산 가속 전환 중"],
  "系統原生加速": ["System native acceleration", "システム標準の高速化", "시스템 기본 가속"],
  "Vulkan 加速": ["Vulkan acceleration", "Vulkan 高速化", "Vulkan 가속"],
  "選擇影像計算後端，套用於預覽與匯出。Vulkan 處理底片、顯影與掃描，其他效果保留系統原生處理。": ["Choose the image compute backend for previews and exports. Vulkan processes film, development and scanning; other effects use native processing.", "プレビューと書き出しに使う演算方式を選択します。Vulkan はフィルム・現像・スキャンを処理し、その他の効果は標準処理を使用します。", "미리보기와 내보내기에 사용할 연산 방식을 선택합니다. Vulkan은 필름, 현상, 스캔을 처리하고 다른 효과는 기본 처리를 사용합니다."],
  "RAW 加速": ["RAW acceleration", "RAW 高速化", "RAW 가속"],
  "系統原生解析": ["System native decoder", "システム標準デコーダー", "시스템 기본 디코더"],
  "內建軟體解析": ["Built-in software decoder", "内蔵ソフトウェアデコーダー", "내장 소프트웨어 디코더"],
  "切換後重新解析目前的 RAW，並保留調整。內建軟體解析使用 CPU；編輯採半尺寸，匯出採全尺寸。高光範圍與細節可能不同，建議先使用系統原生解析。": ["Switching decodes the current RAW again and retains edits. The built-in decoder uses the CPU, half-size editing and full-size export. Highlight range and detail may differ; the system decoder is recommended initially.", "切り替えると現在の RAW を再デコードし、編集を保持します。内蔵デコーダーは CPU を使用し、編集は半分のサイズ、書き出しはフルサイズです。ハイライト範囲や細部が異なるため、最初はシステム標準を推奨します。", "전환하면 현재 RAW를 다시 디코딩하고 편집을 유지합니다. 내장 디코더는 CPU를 사용하며 편집은 절반 크기, 내보내기는 전체 크기입니다. 하이라이트 범위와 디테일이 다를 수 있어 우선 시스템 디코더를 권장합니다."],
  "預設關閉；內建軟體解析的 RAW 使用半尺寸處理，其他圖片使用最長邊 2048 px。開啟後使用原檔，匯出皆使用全尺寸。": ["Off by default. Software-decoded RAW uses half-size processing; other images use a 2048 px longest edge. Enable to edit at original size. Exports always use full size.", "初期値はオフ。内蔵デコーダーの RAW は半分のサイズ、他の画像は長辺 2048 px で処理します。オンで原寸編集。書き出しは常にフルサイズです。", "기본값은 꺼짐입니다. 소프트웨어 디코딩 RAW는 절반 크기, 다른 이미지는 긴 변 2048 px로 처리합니다. 켜면 원래 크기로 편집합니다. 내보내기는 항상 전체 크기입니다."],
  "無法重新讀取目前的 RAW，請重新開啟照片後再切換。": ["Cannot reread the current RAW. Reopen the photo before switching.", "現在の RAW を再読み込みできません。写真を開き直してから切り替えてください。", "현재 RAW를 다시 읽을 수 없습니다. 사진을 다시 연 후 전환하세요."],
  "RAW 解析失敗，已保留原本的解析方式與照片。": ["RAW decoding failed. The previous decoder and photo have been retained.", "RAW のデコードに失敗しました。元のデコーダーと写真を保持しました。", "RAW 디코딩에 실패했습니다. 이전 디코더와 사진을 유지했습니다."],

  "GR III・晴空暖橙": ["GR III · Blue Sky, Warm Orange", "GR III・青空と暖橙", "GR III · 푸른 하늘과 따뜻한 주황"],
  "青藍天空、暖橙色與柔白，保留深黑與中調反差": ["Cyan-blue skies, warm oranges and soft whites, with deep blacks and midtone contrast", "シアンブルーの空、暖かなオレンジ、柔らかな白。深い黒と中間調のコントラストを維持", "청록빛 하늘, 따뜻한 주황과 부드러운 흰색. 깊은 검정과 중간톤 대비 유지"],

  "底片強度 0 現在與原片一致；0～50 平順混合至既有底片效果。": ["Film strength 0 now matches Original; values from 0 to 50 smoothly blend into the existing film look.", "フィルム強度 0 はオリジナルと一致し、0～50 で従来のフィルム効果へ滑らかに変化します。", "필름 강도 0은 원본과 일치하며 0~50에서 기존 필름 효과로 부드럽게 전환됩니다."],
  "底片預設強度 50、50 以上的成像與所有預設參數維持不變。": ["The default film strength of 50, rendering above 50 and all preset parameters remain unchanged.", "初期強度 50 とそれ以上の描画、およびすべてのプリセット値は変更しません。", "기본 필름 강도 50, 50 이상의 렌더링 및 모든 기본 매개변수는 유지됩니다."],
  "強度調整保留裁切、旋轉與修復；外框和日期保持完整，預覽與匯出使用相同流程。": ["Strength adjustments retain cropping, rotation and repairs. Frames and dates remain fully visible, with the same pipeline for previews and exports.", "強度を変更しても切り抜き・回転・修復を保持し、フレームと日付は薄くなりません。プレビューと書き出しは同じ処理を使います。", "강도를 변경해도 자르기, 회전 및 복구를 유지합니다. 프레임과 날짜는 흐려지지 않으며 미리보기와 내보내기에 같은 처리를 사용합니다."],

  "修正 RAW 套用底片普遍偏暗：保留解碼器提供的基準曝光補償，預覽與匯出共用；原片顯影與白平衡不變。": ["Fixed RAW film presets appearing too dark by preserving the decoder’s baseline exposure compensation in previews and exports. Original rendering and white balance are unchanged.", "RAW にフィルムを適用すると暗くなる問題を修正しました。プレビューと書き出しでデコーダーの基準露出補正を保持します。オリジナルの現像とホワイトバランスは変更しません。", "RAW에 필름을 적용할 때 어두워지는 문제를 수정했습니다. 미리보기와 내보내기에서 디코더의 기준 노출 보정을 유지하며 원본 현상과 화이트 밸런스는 변경하지 않습니다."],

  "新增複製照片並套用目前調整，完成後立即選取複本；統一選單名稱為「匯出照片」。": ["Duplicate photos with their current adjustments and select the copy immediately; export menus now use “Export Photo”.", "現在の調整を保った写真の複製に対応し、完了後は複製を選択します。書き出しメニュー名を統一しました。", "현재 조정을 유지한 사진 복제를 지원하며 완료 후 복사본을 선택합니다. 내보내기 메뉴 이름을 통일했습니다."],
  "新增複製與批次套用調整參數；套用選項固定顯示，處理進度視窗避免少量照片時一閃而過。": ["Copy adjustment parameters and apply them to selected photos in a batch. Apply remains visible, and the progress dialog avoids flashing for small batches.", "調整パラメータのコピーと選択写真への一括適用に対応しました。適用項目を常に表示し、少数枚でも進捗画面が瞬時に消えないようにしました。", "조정 매개변수를 복사하여 선택한 사진에 일괄 적용할 수 있습니다. 적용 메뉴는 항상 표시되며 적은 사진 처리 시에도 진행 창이 잠깐 깜박이지 않습니다."],
  "複選照片時，恢復預設值會將所有選取照片恢復為原片。": ["Resetting defaults with multiple photos selected restores every selected photo to Original.", "複数選択時の初期値への復元は、選択したすべての写真をオリジナルに戻します。", "사진을 여러 장 선택한 상태에서 기본값을 복원하면 선택한 모든 사진이 원본 상태로 돌아갑니다."],
  "RAW 原片保留系統解碼器的預設曝光與白平衡；切換照片時直接從縮圖顯示完成顯影或已調整的影像，減少畫面跳變。": ["RAW Original uses the system decoder’s default exposure and white balance. Loading proceeds from the thumbnail to the developed or edited image, reducing visual jumps.", "RAW のオリジナル表示にシステムデコーダーの標準露出とホワイトバランスを使用します。サムネイルから現像済みまたは調整済み画像へ切り替え、表示の変動を抑えます。", "RAW 원본에 시스템 디코더의 기본 노출과 화이트 밸런스를 사용합니다. 썸네일에서 현상 또는 조정된 이미지로 전환하여 화면 변화를 줄였습니다."],
  "自訂底片右鍵提供修改名稱、拷貝副本與刪除；拷貝後立即選取使用。": ["Custom film context menus offer Rename, Duplicate and Delete; duplicates are selected and applied immediately.", "カスタムフィルムの右クリックで名前変更、複製、削除ができます。複製後はすぐに選択して適用します。", "사용자 지정 필름의 오른쪽 클릭 메뉴에서 이름 변경, 복제, 삭제를 지원하며 복제 후 즉시 선택하여 적용합니다."],
  "「選取目錄」右鍵可開啟最近使用的十個目錄。": ["Right-click Choose Folder to open one of the ten most recent folders.", "フォルダー選択を右クリックすると、最近使用した最大10個のフォルダーを開けます。", "폴더 선택을 오른쪽 클릭하면 최근 사용한 폴더를 최대 10개까지 열 수 있습니다."],
  "合併重複 EXIF 欄位，停用網頁預設右鍵選單，並修正篩選下複本聚焦與右鍵操作前調整值提交。": ["Deduplicated EXIF fields, disabled the default browser context menu, and fixed copy focus under filters and pending edits before context-menu actions.", "重複する EXIF 項目を整理し、ブラウザー標準の右クリックメニューを無効化しました。絞り込み中の複製へのフォーカスと、右クリック操作前の調整確定を修正しました。", "중복 EXIF 항목을 정리하고 브라우저 기본 오른쪽 클릭 메뉴를 비활성화했습니다. 필터 적용 중 복사본 포커스와 메뉴 작업 전 조정값 반영을 수정했습니다."],

  "裁切與修復筆刷改用目前調色後的影像供操作；座標與修復仍作用於原圖，完成後重新套用完整處理流程。": ["Crop and repair tools now display the current edited look. Coordinates and repairs still apply to the original image, followed by the full processing pipeline.", "切り抜きと修復ブラシでは現在の色調整後の画像を表示します。座標と修復は元画像に適用し、その後に全処理を再適用します。", "자르기와 복구 브러시에 현재 색 보정된 이미지를 표시합니다. 좌표와 복구는 원본에 적용한 뒤 전체 처리 과정을 다시 적용합니다."],

  "新增「設定 → 輸出」，集中設定輸出目錄、格式、尺寸與各格式參數。": ["Added Settings → Export for the output folder, format, size and format-specific options.", "「設定 → 書き出し」を追加し、保存先・形式・サイズ・形式別の設定をまとめました。", "설정 → 내보내기를 추가해 폴더, 형식, 크기와 형식별 옵션을 한곳에 모았습니다."],
  "輸出預設使用 sRGB，支援 Adobe RGB (1998) 與 Display P3，並轉換色彩及嵌入 ICC 描述檔。": ["Export defaults to sRGB, with Adobe RGB (1998) and Display P3 options, color conversion and embedded ICC profiles.", "出力は sRGB が初期値。Adobe RGB (1998) と Display P3 にも対応し、色変換と ICC プロファイルの埋め込みを行います。", "기본 출력 색 공간은 sRGB이며 Adobe RGB (1998), Display P3, 색 변환 및 ICC 프로파일 포함을 지원합니다."],
  "最大輸出尺寸修改後自動取最接近的 8 倍數；0 表示原始尺寸，只縮小、不放大。": ["The maximum output size rounds to the nearest multiple of 8 when edited; 0 keeps the original size, with downscaling only.", "最大出力サイズは編集後に最も近い 8 の倍数に調整します。0 は元のサイズで、拡大はしません。", "최대 출력 크기는 수정 시 가장 가까운 8의 배수로 조정됩니다. 0은 원래 크기이며 확대하지 않습니다."],
  "只顯示所選格式的參數，統一選項外觀並以說明泡泡呈現提示；單張與批次輸出共用設定。": ["Only the selected format’s options are shown, with consistent controls and help bubbles; single and batch exports share the settings.", "選択した形式の設定だけを表示し、操作部の外観と説明ポップアップを統一。一枚・一括の書き出しで設定を共有します。", "선택한 형식의 옵션만 표시하고 컨트롤과 도움말 말풍선을 통일했습니다. 단일 및 일괄 내보내기에 같은 설정을 적용합니다."],
  "修正切換照片時載入預覽的黑邊與尺寸跳動，減少載入完成後突然放大的感覺。": ["Fixed letterboxing and size jumps in loading previews when switching photos.", "写真切り替え時の読み込みプレビューの黒帯とサイズの跳ねを修正しました。", "사진 전환 시 로딩 미리 보기의 검은 여백과 크기 변화를 수정했습니다."],
  "記錄照片的手動曝光與印相反差調整來源；本版維持原有配方套用流程。": ["Record manual exposure and print-contrast adjustments per photo; recipe application behavior remains unchanged in this release.", "写真ごとの露出・印相コントラストの手動調整を記録します。本版ではレシピ適用手順は変わりません。", "사진별 수동 노출 및 인화 대비 조정을 기록합니다. 이번 버전의 레시피 적용 방식은 유지됩니다."],
  "修正反差、HDR 與局部明暗處理的階調銜接及透明度計算，改善極端調整的穩定性。": ["Corrected tonal transitions and alpha handling in contrast, HDR and local tone processing for more stable extreme adjustments.", "コントラスト・HDR・局部明暗処理の階調接続と透明度計算を修正し、極端な調整時の安定性を改善しました。", "대비, HDR 및 부분 명암 처리의 계조 연결과 투명도 계산을 수정해 극단적인 조정의 안정성을 개선했습니다."],

  "預設輸出格式": ["Default export format", "書き出し形式の初期値", "기본 내보내기 형식"],
  "輸出色彩空間": ["Output color space", "出力色空間", "출력 색 공간"],
  "轉換至所選色彩空間並嵌入 ICC 色彩描述檔。": ["Convert to the selected color space and embed its ICC profile.", "選択した色空間に変換し、ICC プロファイルを埋め込みます。", "선택한 색 공간으로 변환하고 ICC 프로파일을 포함합니다."],
  "最大輸出尺寸（最長邊）": ["Maximum output size (longest edge)", "最大出力サイズ（長辺）", "최대 출력 크기 (긴 변)"],
  "0 表示原始尺寸；只縮小、不放大，包含裁切與外框，套用於單張及批次輸出。": ["0 keeps the original size. Downscale only, including crop and frame; applies to single and batch export.", "0 は元のサイズ。切り抜きとフレームを含む完成画像を縮小のみ。一枚・一括の書き出しに適用します。", "0은 원래 크기입니다. 자르기와 프레임을 포함한 결과를 축소만 하며 단일 및 일괄 내보내기에 적용합니다."],
  "影像品質": ["Image quality", "画質", "이미지 품질"],
  "品質越高，檔案通常越大。JPEG 與 WebP 為 8 bit。": ["Higher quality usually produces larger files. JPEG and WebP use 8 bit.", "高画質ほど通常はファイルが大きくなります。JPEG と WebP は 8 bit です。", "품질이 높을수록 일반적으로 파일이 커집니다. JPEG와 WebP는 8 bit입니다."],
  "位元深度": ["Bit depth", "ビット深度", "비트 심도"],
  "PNG 使用無損壓縮，不提供有損品質設定。": ["PNG uses lossless compression and has no lossy quality setting.", "PNG は可逆圧縮のため、非可逆圧縮の画質設定はありません。", "PNG는 무손실 압축을 사용하며 손실 품질 설정이 없습니다."],
  "壓縮模式": ["Compression mode", "圧縮方式", "압축 모드"],
  "有損壓縮": ["Lossy compression", "非可逆圧縮", "손실 압축"],
  "無損壓縮": ["Lossless compression", "可逆圧縮", "무손실 압축"],
  "無壓縮": ["Uncompressed", "無圧縮", "압축 없음"],
  "LZW（無損）": ["LZW (lossless)", "LZW（可逆）", "LZW (무손실)"],

  "縮圖支援 Command／Shift 複選，可批次輸出、刪除、分級與分類。": ["Thumbnails support Command/Shift multi-selection for batch export, deletion, ratings and categories.", "サムネイルの Command／Shift 複数選択に対応し、一括書き出し・削除・評価・分類ができます。", "썸네일에서 Command/Shift로 여러 사진을 선택해 일괄 내보내기, 삭제, 평점 및 분류를 적용할 수 있습니다."],
  "新增 0～5 星評分與自訂分類標籤；移除分類前會確認並檢查沒有照片使用。": ["Added 0–5 star ratings and custom category tags; deleting a category requires confirmation and a check that no photos use it.", "0～5 星の評価とカスタム分類タグを追加。分類の削除時は、使用中の写真がないことを確認してから承認を求めます。", "0~5점 별점과 사용자 지정 분류 태그를 추가했습니다. 분류 삭제 시 사용 중인 사진이 없는지 확인하고 삭제 확인을 받습니다."],
  "新增名稱、時間、分級排序與分類篩選；縮圖尺寸增加「超大」。": ["Added name, time and rating sorting, category filtering, and an extra-large thumbnail size.", "名前・日時・評価での並べ替え、分類フィルター、サムネイルの「特大」サイズを追加しました。", "이름, 시간, 평점 정렬과 분류 필터, 특대 썸네일 크기를 추가했습니다."],
  "批次輸出顯示進度視窗，依每張照片的設定輸出並統計成功與失敗。": ["Batch export shows a progress dialog, uses each photo’s settings, and reports successful and failed exports.", "一括書き出しの進行状況を表示し、写真ごとの設定で処理して成功・失敗件数を集計します。", "일괄 내보내기 진행 창을 표시하며 사진별 설정을 적용하고 성공 및 실패 건수를 집계합니다."],
  "更新完成改用自建對話框，縮小並統一內容上下間距。": ["The update-complete notice now uses a custom dialog with tighter, symmetric vertical spacing.", "更新完了のお知らせを独自ダイアログに変更し、上下の余白を狭く均等にしました。", "업데이트 완료 알림을 자체 대화상자로 변경하고 위아래 여백을 줄여 대칭으로 맞췄습니다."],
  "修正曝光與分區明暗運算，改善提亮後灰平及極端調整的階調銜接。": ["Corrected exposure and tonal-zone processing to reduce washed-out tones after brightening and improve transitions at extreme settings.", "露出と階調領域の処理を修正し、明るくした際の階調の平坦化や極端な設定での境界を改善しました。", "노출과 영역별 명암 처리를 수정해 밝게 조정한 뒤의 밋밋한 계조와 극단적인 설정의 경계를 개선했습니다."],
  "改善 RAW 浮點解碼與高光映射，修正部分 Fujifilm RAF 被誤判為不支援的問題。": ["Improved floating-point RAW decoding and highlight mapping, and fixed incorrect rejection of some Fujifilm RAF files.", "RAW の浮動小数点デコードとハイライト処理を改善し、一部の Fujifilm RAF が非対応と誤判定される問題を修正しました。", "RAW 부동소수점 디코딩과 하이라이트 처리를 개선하고 일부 Fujifilm RAF가 지원되지 않는 파일로 잘못 판정되는 문제를 수정했습니다."],
  "極暗曝光補償已隱藏並停用；舊配方中的設定也不會套用。": ["Deep shadow exposure compensation is hidden and disabled, including values saved in older recipes.", "最暗部の露出補正を非表示・無効にしました。以前のレシピに保存された値も適用されません。", "극암부 노출 보정을 숨기고 비활성화했습니다. 이전 레시피에 저장된 값도 적용하지 않습니다."],

  "移除": ["Remove", "削除", "제거"],
  "確定": ["OK", "OK", "확인"],
  "移除分類": ["Remove Category", "分類を削除", "분류 삭제"],
  "無法移除分類「{0}」": ["Cannot remove category “{0}”", "分類「{0}」を削除できません", "분류 “{0}” 삭제 불가"],
  "移除分類「{0}」？": ["Remove category “{0}”?", "分類「{0}」を削除しますか？", "분류 “{0}” 삭제?"],
  "此分類仍有 {0} 張照片（包含其他目錄）。請先移除這些照片的分類標記。": ["This category is used by {0} photos, including other folders. Remove their category tags first.", "他のフォルダを含め、{0}枚の写真がこの分類を使用しています。先に写真の分類タグを解除してください。", "다른 폴더를 포함하여 사진 {0}장이 이 분류를 사용합니다. 먼저 사진의 분류 태그를 제거하세요."],
  "已確認沒有照片使用此分類。移除後，分類名稱將從選單中刪除。": ["No photos use this category. Removing it deletes the category name from the menus.", "この分類を使用する写真はありません。削除するとメニューから分類名が消えます。", "이 분류를 사용하는 사진이 없습니다. 삭제하면 메뉴에서 분류 이름이 제거됩니다."],
  "此分類仍有照片，請先移除照片的分類標記。": ["This category still contains photos. Remove their category tags first.", "この分類には写真があります。先に写真の分類タグを解除してください。", "이 분류에 사진이 있습니다. 먼저 사진의 분류 태그를 제거하세요."],

  "超大": ["XL", "特大", "특대"],
  "按照時間": ["By Time", "日時順", "시간순"],
  "顯示方式": ["Display", "表示方法", "표시 방식"],
  "標準排序": ["Standard Order", "標準順", "기본 정렬"],
  "按照分級": ["By Rating", "評価順", "평점순"],
  "此分類沒有照片。": ["No photos in this category.", "この分類には写真がありません。", "이 분류에 사진이 없습니다."],

  "正在批次輸出照片": ["Exporting Photos", "写真を一括書き出し中", "사진 일괄 내보내기 중"],
  "批次輸出進度": ["Batch export progress", "一括書き出しの進捗", "일괄 내보내기 진행률"],
  "正在處理照片": ["Processing photo", "写真を処理中", "사진 처리 중"],
  "正在編碼照片": ["Encoding photo", "写真をエンコード中", "사진 인코딩 중"],
  "成功：{0} 張／失敗：{1} 張": ["Succeeded: {0} / Failed: {1}", "成功：{0}枚／失敗：{1}枚", "성공: {0}장 / 실패: {1}장"],

  "加入": ["Add", "追加", "추가"],
  "無法儲存照片分級與分類：{0}": ["Unable to save photo ratings and categories: {0}", "写真の評価と分類を保存できません：{0}", "사진 평점과 분류를 저장할 수 없습니다: {0}"],

  "分級": ["Rating", "評価", "평점"],
  "分類": ["Categories", "分類", "분류"],
  "未分級": ["Unrated", "未評価", "미평가"],
  "新增分類…": ["New Category…", "分類を追加…", "새 분류…"],
  "新增分類": ["New Category", "分類を追加", "새 분류"],
  "清除分類": ["Clear Categories", "分類を解除", "분류 지우기"],
  "分類名稱": ["Category Name", "分類名", "분류 이름"],
  "分類名稱（1～40 個字）": ["Category name (1–40 characters)", "分類名（1～40文字）", "분류 이름(1~40자)"],
  "為選取的照片加入分類，可同時保留多個分類標籤。": ["Add a category to the selected photos. Photos can have multiple category tags.", "選択した写真に分類を追加します。複数の分類タグを付けられます。", "선택한 사진에 분류를 추가합니다. 여러 분류 태그를 함께 사용할 수 있습니다."],
  "請輸入 1～40 個字的分類名稱。": ["Enter a category name of 1–40 characters.", "1～40文字の分類名を入力してください。", "1~40자의 분류 이름을 입력하세요."],
  "無法讀取照片分級與分類資料。": ["Unable to read photo ratings and categories.", "写真の評価と分類を読み込めません。", "사진 평점과 분류를 읽을 수 없습니다."],

  "新增「極暗曝光補償」，可提亮暗處並保留色彩，預設 0%。": ["Added Deep shadow exposure compensation to brighten dark areas while preserving color; defaults to 0%.", "「最暗部の露出補正」を追加。色を保ちながら暗部を明るくします。初期値は 0% です。", "색을 유지하며 어두운 부분을 밝히는 극암부 노출 보정을 추가했습니다. 기본값은 0%입니다."],
  "修正部分 RAW 編輯預覽全黑，必要時改用相機內嵌 JPEG 並顯示提示。": ["Fixed black editing previews for some RAW files by using the embedded camera JPEG when needed, with an on-screen notice.", "一部の RAW の編集プレビューが真っ黒になる問題を修正。必要に応じてカメラ内蔵 JPEG に切り替え、その旨を表示します。", "일부 RAW 편집 미리 보기가 검게 나오는 문제를 수정했습니다. 필요한 경우 카메라 내장 JPEG를 사용하고 안내를 표시합니다."],
  "RAW 解碼異常，已改用相機內嵌 JPEG 編輯與匯出；曝光調整空間較小，原始檔案未變更。": ["RAW decoding failed. Editing and export now use the camera's embedded JPEG, with less exposure latitude. The original file is unchanged.", "RAW のデコードに異常があるため、編集と書き出しにはカメラ内蔵 JPEG を使用します。露出調整の幅は狭くなりますが、元のファイルは変更されません。", "RAW 디코딩 오류로 편집과 내보내기에 카메라 내장 JPEG를 사용합니다. 노출 조정 범위가 줄어들며 원본 파일은 변경되지 않습니다."],
  "極暗曝光補償": ["Deep shadow exposure compensation", "最暗部の露出補正", "극암부 노출 보정"],
  "提亮極暗區域，同時保留色彩濃度並減少色彩雜訊；0% 保留原圖，100% 套用完整增強。": ["Brighten deep shadows while preserving color richness and reducing color noise. 0% keeps the original; 100% applies the full enhancement.", "最暗部を明るくし、色の濃さを保ちながら色ノイズを抑えます。0% は元の画像、100% は補正を最大限に適用します。", "극암부를 밝히면서 색의 진함을 유지하고 색 노이즈를 줄입니다. 0%는 원본, 100%는 전체 보정입니다."],
  "新增藥水頁面，可調整顯影反差、感度、顆粒與色層反差。": ["Added a Chemicals tab to adjust development contrast, sensitivity, grain and color-layer contrast.", "現像薬品タブを追加し、現像コントラスト・感度・粒状感・色層のコントラストを調整できるようになりました。", "현상 약품 탭에서 현상 대비, 감도, 입자와 색층 대비를 조정할 수 있습니다."],
  "各款底片有專屬藥水預設值，舊配方會自動補齊新增設定。": ["Each film has its own presets for processing chemicals; older recipes automatically receive the new settings.", "各フィルムに現像薬品の初期値を用意しました。以前のレシピには新しい設定が自動で補われます。", "필름별 현상 약품 기본값을 제공하며 이전 레시피에는 새 설정을 자동으로 보완합니다."],
  "新增新式底片曝光選項，可加強高光抑制與色彩保留，預設關閉。": ["Added an optional film exposure mode with stronger highlight protection and color preservation, off by default.", "ハイライト抑制と色の保持を強化する新しいフィルム露出の選択肢を追加しました。初期設定ではオフです。", "하이라이트 억제와 색상 보존을 강화하는 새 필름 노출 옵션을 추가했습니다. 기본값은 꺼짐입니다."],
  "加快 RAW 縮圖讀取，載入縮圖時暫緩編輯預覽運算。": ["Faster RAW thumbnails, with editing preview processing deferred while thumbnails load.", "RAW サムネイルの読み込みを高速化しました。読み込み中は編集プレビューの処理を待機します。", "RAW 썸네일을 더 빠르게 읽으며 썸네일을 불러오는 동안 편집 미리 보기 처리를 잠시 미룹니다."],
  "修正部分調整造成的亮度異常與影像顯示問題。": ["Fixed brightness and image display issues caused by some adjustments.", "一部の調整で生じる明るさの異常や画像表示の問題を修正しました。", "일부 조정으로 발생하던 밝기 이상과 이미지 표시 문제를 수정했습니다."],
  "匯出檔名改為「來源目錄名稱＋空格＋原檔名」。": ["Export filenames now use the source folder name, a space and the original filename.", "書き出すファイル名を「元のフォルダ名＋空白＋元のファイル名」に変更しました。", "내보내는 파일명을 원본 폴더 이름, 공백, 원래 파일명 순으로 변경했습니다."],
  "藥水": ["Chemicals", "現像薬品", "현상 약품"],
  "顯影反差": ["Development contrast", "現像コントラスト", "현상 대비"],
  "感度補償": ["Speed compensation", "感度補正", "감도 보정"],
  "高光補償": ["Highlight compensation", "ハイライト補償", "하이라이트 보정"],
  "顯影顆粒": ["Development grain", "現像粒状感", "현상 입자"],
  "邊緣清晰度": ["Edge definition", "エッジ鮮鋭度", "경계 선명도"],
  "紅色層反差": ["Red layer contrast", "赤感色層コントラスト", "빨강 감색층 대비"],
  "綠色層反差": ["Green layer contrast", "緑感色層コントラスト", "초록 감색층 대비"],
  "藍色層反差": ["Blue layer contrast", "青感色層コントラスト", "파랑 감색층 대비"],
  "調整顯影後的整體階調；1 保留原本反差。": ["Adjust overall tone after development; 1 keeps the original contrast.", "現像後の全体的な階調を調整します。1 は元のコントラストを保持します。", "현상 후 전체 계조를 조정합니다. 1은 원래 대비를 유지합니다."],
  "微調感度位置；正值提亮，負值壓暗，與全區曝光分開保存。": ["Fine-tune sensitivity: positive brightens, negative darkens. Saved separately from global exposure.", "感度を微調整します。正値で明るく、負値で暗くなり、全体露出とは別に保存します。", "감도를 미세 조정합니다. 양수는 밝게, 음수는 어둡게 하며 전체 노출과 별도로 저장됩니다."],
  "逐漸壓縮高光，保留較亮區域的層次；0 關閉。": ["Gradually compress highlights to retain bright detail; 0 disables it.", "ハイライトを緩やかに圧縮し、明部の階調を保ちます。0 で無効です。", "하이라이트를 점진적으로 압축해 밝은 영역의 계조를 보존합니다. 0은 끄기입니다."],
  "調整顯影造成的細微密度起伏，與底片顆粒量分開控制。": ["Adjust fine density variation from development, separately from film grain amount.", "現像による微細な濃度の揺らぎを、フィルム粒状感とは別に調整します。", "현상의 미세한 농도 변화를 필름 입자량과 별도로 조정합니다."],
  "強化明暗交界；過高可能產生邊緣光暈。": ["Strengthen light-dark boundaries; high values may create edge halos.", "明暗の境界を強調します。高すぎると輪郭にハローが出ることがあります。", "명암 경계를 강화합니다. 값이 높으면 경계에 후광이 생길 수 있습니다."],
  "調整此色層在亮部與暗部的反應差異；0 保留原有色彩。": ["Adjust this color layer’s response between highlights and shadows; 0 keeps existing color.", "この感色層の明部と暗部の応答差を調整します。0 は元の色を保持します。", "이 감색층의 밝은 영역과 어두운 영역 사이 반응 차이를 조정합니다. 0은 기존 색을 유지합니다."],

  "相機與鏡頭": ["Camera and lens", "カメラとレンズ", "카메라와 렌즈"],
  "複製照片": ["Duplicate photo", "写真を複製", "사진 복제"],
  "修改名稱": ["Rename", "名前を変更", "이름 변경"],
  "尚無最近開啟的目錄": ["No recent folders", "最近開いたフォルダはありません", "최근 폴더 없음"],
  "無法開啟目錄": ["Unable to open folder", "フォルダを開けません", "폴더를 열 수 없습니다"],
  "拷貝副本": ["Duplicate", "複製", "복제"],
  "複製調整參數": ["Copy adjustments", "調整パラメータをコピー", "조정 매개변수 복사"],
  "套用調整參數與裁切": ["Apply adjustments and crop", "調整パラメータとトリミングを適用", "조정 매개변수와 자르기 적용"],
  "套用調整參數": ["Apply adjustments", "調整パラメータを適用", "조정 매개변수 적용"],
  "拍攝設定": ["Capture settings", "撮影設定", "촬영 설정"],
  "日期與時間": ["Date and time", "日時", "날짜와 시간"],
  "影像資訊": ["Image information", "画像情報", "이미지 정보"],
  "其他資訊": ["Other information", "その他の情報", "기타 정보"],
  "修改時間": ["Modified", "更新日時", "수정 시간"],
  "數位化時間": ["Digitized", "デジタル化日時", "디지털화 시간"],
  "軟體版本": ["Software", "ソフトウェア", "소프트웨어"],
  "機身序號": ["Camera serial number", "カメラ製造番号", "카메라 일련번호"],
  "鏡頭序號": ["Lens serial number", "レンズ製造番号", "렌즈 일련번호"],
  "鏡頭廠牌": ["Lens make", "レンズメーカー", "렌즈 제조사"],
  "影像方向": ["Orientation", "画像の向き", "이미지 방향"],
  "壓縮格式": ["Compression", "圧縮形式", "압축 형식"],
  "色彩空間": ["Color space", "色空間", "색 공간"],
  "閃光燈": ["Flash", "フラッシュ", "플래시"],
  "測光模式": ["Metering mode", "測光モード", "측광 모드"],
  "曝光模式": ["Exposure mode", "露出モード", "노출 모드"],
  "白平衡": ["White balance", "ホワイトバランス", "화이트 밸런스"],
  "快門值（APEX）": ["Shutter value (APEX)", "シャッター値（APEX）", "셔터 값 (APEX)"],
  "光圈值（APEX）": ["Aperture value (APEX)", "絞り値（APEX）", "조리개 값 (APEX)"],
  "亮度值": ["Brightness value", "輝度値", "밝기 값"],
  "35mm 等效焦距": ["35mm equivalent focal length", "35mm換算焦点距離", "35mm 환산 초점 거리"],
  "鏡頭規格": ["Lens specification", "レンズ仕様", "렌즈 사양"],
  "曝光方式": ["Exposure mode", "露出方式", "노출 방식"],
  "光源": ["Light source", "光源", "광원"],
  "場景類型": ["Scene type", "シーンの種類", "장면 유형"],
  "對焦距離": ["Focus distance", "撮影距離", "촬영 거리"],
  "最大光圈值（APEX）": ["Maximum aperture value (APEX)", "開放絞り値（APEX）", "최대 조리개 값(APEX)"],
  "數位變焦": ["Digital zoom", "デジタルズーム", "디지털 줌"],
  "手動": ["Manual", "マニュアル", "수동"],
  "程式自動": ["Program auto", "プログラムAE", "프로그램 자동"],
  "光圈先決": ["Aperture priority", "絞り優先", "조리개 우선"],
  "快門先決": ["Shutter priority", "シャッター優先", "셔터 우선"],
  "創意程式": ["Creative program", "クリエイティブプログラム", "크리에이티브 프로그램"],
  "動態程式": ["Action program", "アクションプログラム", "액션 프로그램"],
  "人像模式": ["Portrait mode", "ポートレートモード", "인물 모드"],
  "風景模式": ["Landscape mode", "風景モード", "풍경 모드"],
  "平均測光": ["Average metering", "平均測光", "평균 측광"],
  "中央重點測光": ["Center-weighted metering", "中央重点測光", "중앙부 중점 측광"],
  "點測光": ["Spot metering", "スポット測光", "스팟 측광"],
  "多點測光": ["Multi-spot metering", "マルチスポット測光", "멀티 스팟 측광"],
  "多區測光": ["Multi-zone metering", "分割測光", "다분할 측광"],
  "局部測光": ["Partial metering", "部分測光", "부분 측광"],
  "自動": ["Auto", "オート", "자동"],
  "自動曝光": ["Auto exposure", "自動露出", "자동 노출"],
  "手動曝光": ["Manual exposure", "マニュアル露出", "수동 노출"],
  "包圍曝光": ["Exposure bracketing", "オートブラケット", "노출 브라케팅"],
  "標準": ["Standard", "標準", "표준"],
  "風景": ["Landscape", "風景", "풍경"],
  "人像": ["Portrait", "人物", "인물"],
  "夜景": ["Night scene", "夜景", "야경"],
  "未知": ["Unknown", "不明", "알 수 없음"],
  "日光": ["Daylight", "昼光", "주광"],
  "螢光燈": ["Fluorescent", "蛍光灯", "형광등"],
  "鎢絲燈": ["Tungsten", "タングステン", "텅스텐"],
  "晴天": ["Clear sky", "晴天", "맑음"],
  "陰天": ["Cloudy", "曇天", "흐림"],
  "陰影": ["Shade", "日陰", "그늘"],
  "未校正": ["Uncalibrated", "未調整", "보정 안 됨"],
  "正常": ["Normal", "標準", "정상"],
  "水平翻轉": ["Mirrored horizontally", "左右反転", "좌우 반전"],
  "旋轉 180°": ["Rotated 180°", "180°回転", "180° 회전"],
  "垂直翻轉": ["Mirrored vertically", "上下反転", "상하 반전"],
  "水平翻轉並逆時針 90°": ["Mirrored, then 90° counterclockwise", "左右反転と反時計回り90°", "좌우 반전 및 반시계 방향 90°"],
  "順時針 90°": ["90° clockwise", "時計回り90°", "시계 방향 90°"],
  "水平翻轉並順時針 90°": ["Mirrored, then 90° clockwise", "左右反転と時計回り90°", "좌우 반전 및 시계 방향 90°"],
  "逆時針 90°": ["90° counterclockwise", "反時計回り90°", "반시계 방향 90°"],
  "有閃光": ["Fired", "発光", "발광"],
  "未閃光": ["Did not fire", "非発光", "발광 안 함"],

  "顯示 EXIF": ["Show EXIF", "EXIFを表示", "EXIF 표시"],
  "無法讀取此檔案的影像資訊。": ["Unable to read image information from this file.", "このファイルの画像情報を読み取れません。", "이 파일의 이미지 정보를 읽을 수 없습니다."],
  "此檔案沒有可顯示的 EXIF 資訊。": ["This file has no EXIF information to display.", "表示できるEXIF情報がありません。", "표시할 EXIF 정보가 없습니다."],
  "影像尺寸": ["Image dimensions", "画像サイズ", "이미지 크기"],
  "相機廠牌": ["Camera make", "カメラメーカー", "카메라 제조사"],
  "相機型號": ["Camera model", "カメラ機種", "카메라 모델"],
  "鏡頭型號": ["Lens model", "レンズ機種", "렌즈 모델"],
  "拍攝時間": ["Date taken", "撮影日時", "촬영 시간"],
  "曝光時間": ["Exposure time", "露光時間", "노출 시간"],
  "光圈": ["Aperture", "絞り", "조리개"],
  "焦距": ["Focal length", "焦点距離", "초점 거리"],
  "曝光補償": ["Exposure compensation", "露出補正", "노출 보정"],

  "右鍵選單新增顯示 EXIF，可分類查看照片的拍攝資訊。": ["Choose Show EXIF from the context menu to view photo information by category.", "右クリックメニューの EXIF 表示で、写真の撮影情報を分類して確認できます。", "오른쪽 클릭 메뉴의 EXIF 보기에서 사진의 촬영 정보를 분류별로 확인할 수 있습니다."],
  "EXIF 數值最多顯示兩位小數，並可選取與複製。": ["EXIF numbers show up to two decimal places, and text can be selected and copied.", "EXIF の数値は小数点以下最大2桁で表示し、選択とコピーができます。", "EXIF 숫자는 소수점 이하 최대 두 자리로 표시되며 선택 및 복사할 수 있습니다."],
  "數位曝光下方新增鮮豔度與飽和度，可分別調整色彩。": ["Vibrance and Saturation are now below digital Exposure, for separate color adjustments.", "デジタル露出の下に自然な彩度と彩度を追加し、色を個別に調整できます。", "디지털 노출 아래에 생동감과 채도를 추가하여 색을 따로 조정할 수 있습니다."],
  "調整明暗時更能保留原有色彩，減少偏色與色彩過度放大。": ["Brightness adjustments better preserve existing colors, reducing color shifts and excessive color boosts.", "明暗の調整で元の色を保ちやすくなり、色ずれや過度な発色を抑えます。", "밝기를 조정할 때 원래 색을 더 잘 유지하여 색 틀어짐과 과도한 발색을 줄입니다."],

  "鮮豔度": ["Vibrance", "自然な彩度", "생동감"],
  "飽和度": ["Saturation", "彩度", "채도"],
  "優先調整較淡的色彩，減少已濃郁色彩的變化；0 保留原色。黑白風格不適用。": ["Prioritize muted colors while changing vivid colors less. Zero preserves existing color. Not used by black-and-white styles.", "淡い色を優先し、鮮やかな色の変化を抑えます。0 は元の色を保持します。白黒スタイルでは使いません。", "옅은 색을 우선 조정하고 이미 진한 색의 변화는 줄입니다. 0은 기존 색을 유지합니다. 흑백 스타일에는 적용되지 않습니다."],
  "調整整體色彩濃度；負值降低、正值提高，−100 移除此步驟的色彩。黑白風格不適用。": ["Adjust overall color intensity. Negative values reduce it, positive values increase it; −100 removes color at this stage. Not used by black-and-white styles.", "全体の色の濃さを調整します。負は低下、正は増加、−100 でこの工程の色を除きます。白黒スタイルでは使いません。", "전체 색의 농도를 조정합니다. 음수는 낮추고 양수는 높이며, −100은 이 단계의 색을 제거합니다. 흑백 스타일에는 적용되지 않습니다."],

  "更新完成": ["Update complete", "更新完了", "업데이트 완료"],
  "裁切第一次拖曳就能調整，不必再拖第二次。": ["Adjust the crop on the first drag, without having to drag twice.", "切り抜きは最初のドラッグから調整でき、二度ドラッグする必要がなくなりました。", "이제 두 번 드래그할 필요 없이 첫 드래그로 자르기를 조정할 수 있습니다."],
  "切換底片不會清除裁切與修復；切到未編輯照片時會顯示原片。": ["Changing films keeps your crop and repairs. Unedited photos open as Original.", "フィルムを切り替えても切り抜きと修復を保持し、未編集の写真はオリジナルで開きます。", "필름을 바꿔도 자르기와 복구를 유지하며, 편집하지 않은 사진은 원본으로 열립니다."],
  "各款底片與掃描風格更容易分辨，新增五款掃描設備模擬。": ["Film and scan styles are more distinct, with five new scanner simulations.", "フィルムとスキャンの違いがわかりやすくなり、5種類のスキャナーシミュレーションが加わりました。", "필름과 스캔 스타일의 차이가 더 뚜렷해지고 스캐너 시뮬레이션 5종이 추가되었습니다."],
  "可選擇顯示更多同系列底片，底片清單也能收合。": ["Choose to show more films from the same family, and collapse film lists.", "同系列のフィルムをさらに表示でき、フィルム一覧も折りたためます。", "같은 계열의 필름을 더 표시할 수 있고 필름 목록을 접을 수도 있습니다."],
  "更新後顯示版本與更新內容；關閉後同一版本不再顯示。": ["Show the version and changes after updating. Dismissing this dialog hides it until the next update.", "更新後にバージョンと変更内容を表示。閉じると次回の更新まで再表示しません。", "업데이트 후 버전과 변경 내용을 표시합니다. 닫으면 다음 업데이트까지 다시 표시하지 않습니다."],

  "複選喜歡的底片加入工作台，隨時切換並調整各自的效果。": ["Select films for your workspace, then switch and adjust their effects.", "好きなフィルムをワークスペースに追加し、切り替えて効果を調整できます。", "원하는 필름을 작업 공간에 추가하고 전환하여 효과를 조정하세요."],
  "模擬片種與色層的光學細節衰減；0 保留原始解析力。": ["Controls optical detail attenuation; 0 preserves original resolution.", "光学的な細部の減衰を調整。0は元の解像力を維持します。", "광학적 세부 감쇠를 조절합니다. 0은 원래 해상력을 유지합니다."],
  "顯影劑相對活性；100 為參考，用於反應速率。": ["Relative developer activity; 100 is the reference reaction rate.", "現像液の相対活性。100が反応速度の基準です。", "현상액의 상대 활성도입니다. 100이 반응 속도의 기준입니다."],
  "各感色層使用獨立暗部、斜率與高光曲線；0 保留原曲線。": ["Each color layer has independent shadow, slope and highlight curves; 0 preserves the original curves.", "各感色層の暗部・勾配・ハイライト曲線を個別に調整。0は元の曲線を維持します。", "각 감색층의 암부, 기울기, 명부 곡선을 개별 조정합니다. 0은 원래 곡선을 유지합니다."],
  "抑制劑影響鄰近區域的範圍，以畫面長邊百分比表示；需啟用色層抑制或層間效應。": ["Inhibitor spread as a percentage of the long image edge; requires layer inhibition or interimage effect.", "抑制剤が周囲に及ぶ範囲を画像長辺の割合で指定。色層抑制またはインターイメージ効果が必要です。", "억제제가 주변에 미치는 범위를 이미지 긴 변의 백분율로 지정합니다. 색층 억제 또는 층간 효과가 필요합니다."],
  "依虛擬曝光時間調整感度與色層響應；0 關閉。": ["Adjusts sensitivity and color-layer response using virtual exposure time; 0 disables it.", "仮想露光時間に応じて感度と色層応答を調整。0でオフ。", "가상 노출 시간에 따라 감도와 색층 반응을 조정합니다. 0은 끄기입니다."],
  "即影即有的暖色、較低印相密度與柔光。": ["Warm instant-film colors, lower print density and soft glow.", "インスタントフィルムの暖色、低めのプリント濃度と柔らかな光。", "즉석 필름의 따뜻한 색감, 낮은 인화 농도와 부드러운 빛."],
  "加重紅色感光的黑白雙曲線，讓紅色物體呈現較亮階調。": ["Red-sensitive black-and-white curves render red subjects lighter.", "赤への感度を高めた白黒曲線で、赤い被写体を明るく描写します。", "적색 감도를 높인 흑백 곡선으로 붉은 피사체를 밝게 표현합니다."],
  "提亮綠葉、壓暗藍天，強調明暗分離。": ["Lightens foliage and darkens blue skies for stronger tonal separation.", "緑の葉を明るく、青空を暗くして明暗を分離します。", "나뭇잎을 밝게, 푸른 하늘을 어둡게 하여 명암을 분리합니다."],
  "延伸紅感・明亮紅色": ["Extended red sensitivity · lighter reds", "赤感度拡張・明るい赤", "적색 감도 확장 · 밝은 적색"],
  "紅外線意象・亮葉深空": ["Infrared look · bright foliage, dark skies", "赤外線調・明るい葉と暗い空", "적외선 스타일 · 밝은 잎과 어두운 하늘"],
  "中性保留原色；暖調帶暖中調與冷亮部；柔和人像降低彩度與反差；鮮明增加色彩與反差；冷色清透偏冷；復古褪色提亮黑位。": ["Neutral retains color; warm adds warm midtones and cool highlights; soft portrait lowers saturation and contrast; vivid boosts both; cool clean adds cool tones; faded vintage lifts blacks.", "ニュートラルは原色を維持。暖色は暖かな中間調と涼しいハイライト。人像は低彩度・低コントラスト、鮮やかは両方を強調。寒色は涼しく、褪色は黒を持ち上げます。創作スタイルです。", "중성은 원색 유지, 따뜻한 스타일은 따뜻한 중간톤과 차가운 밝은 영역, 인물은 낮은 채도와 대비, 선명은 높은 채도와 대비, 쿨톤은 차가운 색감, 빈티지는 블랙을 밝힙니다. "],

  "Frontier SP500 模擬": ["Frontier SP500 simulation", "Frontier SP500 シミュレーション", "Frontier SP500 시뮬레이션"],
  "Noritsu HS-1800 模擬": ["Noritsu HS-1800 simulation", "Noritsu HS-1800 シミュレーション", "Noritsu HS-1800 시뮬레이션"],
  "Kodak Endura 相紙模擬": ["Kodak Endura paper simulation", "Kodak Endura ペーパー シミュレーション", "Kodak Endura 인화지 시뮬레이션"],
  "ILFORD Multigrade 纖維紙模擬": ["ILFORD Multigrade fiber paper simulation", "ILFORD Multigrade バライタ紙 シミュレーション", "ILFORD Multigrade 섬유 인화지 시뮬레이션"],
  "Kodak 2393 Premier 電影拷貝模擬": ["Kodak 2393 Premier print film simulation", "Kodak 2393 Premier 上映用プリント シミュレーション", "Kodak 2393 Premier 영화 프린트 필름 시뮬레이션"],
  "Fujifilm 3513DI 電影拷貝模擬": ["Fujifilm 3513DI print film simulation", "Fujifilm 3513DI 上映用プリント シミュレーション", "Fujifilm 3513DI 영화 프린트 필름 시뮬레이션"],
  "Kodak 2383 電影拷貝模擬": ["Kodak 2383 print film simulation", "Kodak 2383 上映用プリント シミュレーション", "Kodak 2383 영화 프린트 필름 시뮬레이션"],
  "紙材可用於光學印相及相片掃描；直接掃描底片與正片不套用。標示廠牌的材料依原廠曲線、感光層與染料模擬。2393 的亮部略偏黃綠；3513DI 彩度較低，暗部偏青、亮部偏黃綠。": ["Paper applies to optical printing and photo scanning, not direct film scanning. Materials with a brand name are simulated from the manufacturer's curves, sensitivities and dyes. 2393 has slightly yellow-green highlights; 3513DI has muted color, cyan shadows and yellow-green highlights.", "印画紙は光学プリントと写真スキャンに適用。フィルムの直接スキャンには適用しません。メーカー名付きの素材は、公表された特性曲線・感色層・色素に基づくシミュレーションです。2393 はハイライトがわずかに黄緑寄り、3513DI は彩度が低く、シャドウはシアン寄り、ハイライトは黄緑寄りです。", "인화지는 광학 인화와 사진 스캔에 적용됩니다. 필름 직접 스캔에는 적용되지 않습니다. 제조사 이름이 붙은 재료는 공개된 특성 곡선, 감색층, 염료를 바탕으로 시뮬레이션합니다. 2393은 밝은 부분이 약간 황록색을 띠고, 3513DI는 채도가 낮으며 어두운 부분은 청록색, 밝은 부분은 황록색을 띱니다."],
  "Flextight X5 模擬": ["Flextight X5 simulation", "Flextight X5 シミュレーション", "Flextight X5 시뮬레이션"],
  "Coolscan 9000 ED 模擬": ["Coolscan 9000 ED simulation", "Coolscan 9000 ED シミュレーション", "Coolscan 9000 ED 시뮬레이션"],
  "Epson V850 Pro 模擬": ["Epson V850 Pro simulation", "Epson V850 Pro シミュレーション", "Epson V850 Pro 시뮬레이션"],

  "全區曝光補償": ["Global exposure compensation", "全域露出補正", "전체 노출 보정"],
  "同時增加或減少三區相同的 EV，保留原有明暗差距。關閉高光抑制時，+1 EV 將線性 RGB 加倍；開啟時另保護高光。任一區達到範圍界限時，整組停止。": ["Shift all three zones by the same EV while preserving tonal differences. With highlight protection off, +1 EV doubles linear RGB; when on, highlights are protected separately. The group stops when any zone reaches its limit.", "3領域を同じEVだけ動かし、明暗差を保ちます。ハイライト保護がオフなら+1 EVで線形RGBが2倍になります。オンでは明部を別途保護します。いずれかが限界に達すると全体が停止します。", "세 영역을 같은 EV만큼 이동하며 명암 차이를 유지합니다. 하이라이트 보호를 끄면 +1 EV에서 선형 RGB가 두 배가 됩니다. 켜면 밝은 영역을 별도로 보호합니다. 한 영역이 한계에 도달하면 전체가 멈춥니다."],
  "亮部曝光補償": ["Highlight exposure", "ハイライト露出補正", "밝은 영역 노출 보정"],
  "中調曝光補償": ["Midtone exposure", "中間調露出補正", "중간톤 노출 보정"],
  "暗部曝光補償": ["Shadow exposure", "シャドウ露出補正", "어두운 영역 노출 보정"],
  "預設輸出目錄": ["Default export folder", "既定の書き出しフォルダ", "기본 내보내기 폴더"],
  "選擇目錄": ["Choose folder", "フォルダを選択", "폴더 선택"],
  "未設定": ["Not set", "未設定", "설정되지 않음"],
  "無法記住輸出目錄：": ["Unable to remember the export folder: ", "書き出しフォルダを保存できません：", "내보내기 폴더를 저장할 수 없습니다: "],
  "預設開啟，提高曝光時柔和壓縮高光。關閉後不再壓縮高光；降低曝光皆依 2^EV 計算，不自動補亮暗部。": ["On by default. Softly compresses highlights when raising exposure. Turning it off removes highlight compression. Negative EV always uses 2^EV, without lifting shadows.", "初期設定ではオンです。露出を上げるとハイライトを穏やかに圧縮します。オフでは圧縮しません。負のEVは常に2^EVで計算し、暗部を自動で持ち上げません。", "기본적으로 켜져 있으며 노출을 높일 때 하이라이트를 부드럽게 압축합니다. 끄면 압축하지 않습니다. 음수 EV는 항상 2^EV로 계산하며 암부를 자동으로 밝히지 않습니다."],
  "柔和調整此區域，並適度影響相鄰明暗區域，以保留反差、避免提亮後灰平或出現明暗斷層。數值是區域調整目標，實際增益隨亮度平滑變化；三區同值時等於全域曝光。": ["Adjust this region smoothly, allowing gentle changes in neighboring tones to preserve contrast and avoid flatness or abrupt transitions. The value is a regional target; actual gain varies smoothly with luminance. Equal zone values produce global exposure.", "周辺の明暗にも穏やかに作用させ、コントラストを保ちながら平坦さや急な階調変化を抑えます。数値は領域ごとの目標で、実際の倍率は輝度に応じて滑らかに変わります。3領域が同じ値なら全域露出になります。", "인접한 명암에도 부드럽게 작용하여 대비를 유지하고 평탄함이나 급격한 계조 변화를 줄입니다. 수치는 영역별 목표이며 실제 배율은 밝기에 따라 부드럽게 달라집니다. 세 영역이 같은 값이면 전체 노출로 동작합니다."],
  "高光抑制開啟時，提高 EV 會柔和壓縮高光；降低 EV 依曝光倍率計算。0 EV 保留原有外觀。": ["Highlight protection softly compresses positive EV. Negative EV uses the exposure multiplier. Zero EV preserves the original appearance.", "ハイライト保護をオンにすると正のEVを穏やかに圧縮します。負のEVは露出倍率で計算します。0 EVは元の見た目を保ちます。", "하이라이트 보호를 켜면 양수 EV를 부드럽게 압축합니다. 음수 EV는 노출 배율로 계산합니다. 0 EV는 원래 모습을 유지합니다."],
  "銀鹽密度": ["Silver density", "銀濃度", "은 농도"],
  "額外銀密度": ["Additional silver density", "追加の銀濃度", "추가 은 농도"],
  "底片預設保留片種原有的銀密度；提高數值會額外加入中性銀密度，影響印相及掃描。回到預設只清除額外調整，不會移除底片本身的保留銀。": ["Film default retains the stock’s original silver density. Increasing this adds neutral silver density to printing and scanning. Reset clears only the extra adjustment, preserving the stock’s retained silver.", "フィルムの初期設定は銘柄本来の銀濃度を維持します。値を上げると中性の銀濃度を追加し、プリントとスキャンに反映します。リセットは追加分だけを戻し、元の残留銀は維持します。", "필름 기본값은 필름 고유의 은 농도를 유지합니다. 값을 높이면 중성 은 농도를 추가하여 인화와 스캔에 반영합니다. 초기화는 추가 조정만 지우며 필름 자체의 잔류 은은 유지합니다."],

  "掃描來源": ["Scan source", "スキャン元", "스캔 원본"],
  "底片沖掃": ["Develop & scan", "現像＋スキャン", "현상＋스캔"],
  "自動加減光": ["Auto dodge and burn", "自動覆い焼き", "자동 닷지·번"],
  "沖印店掃描時逐張做的加減光：壓低過亮的天空、提亮暗部，細節的反差與顏色不變，全白的地方維持白。份量由每張照片的明暗差距決定，反差小的照片幾乎不變。50 自然，100 最強，0 關閉。掃描來源須為「底片沖掃」。": ["Dodging and burning that a photo lab applies to each frame while scanning: bright skies are held back and shadows lifted, while fine contrast and color stay the same and pure white stays white. The amount depends on the brightness range of each photo; low-contrast photos barely change. 50 looks natural, 100 is strongest, 0 is off. Requires Develop & scan as the scan source.", "写真店がスキャン時に1枚ずつ行う覆い焼きと焼き込みです。明るすぎる空を抑え、暗部を持ち上げます。細部のコントラストと色は変わらず、真っ白な部分は白のままです。効果の量は写真ごとの明暗差で決まり、コントラストの低い写真はほとんど変わりません。50 で自然、100 で最大、0 でオフ。スキャン元を「現像＋スキャン」にしてください。", "사진관이 스캔할 때 한 장씩 적용하는 닷지와 번입니다. 너무 밝은 하늘은 누르고 어두운 부분은 밝히며, 세부 대비와 색은 그대로이고 완전한 흰색은 흰색으로 유지됩니다. 적용량은 사진마다의 명암 차이로 정해지며 대비가 낮은 사진은 거의 변하지 않습니다. 50은 자연스럽고 100이 가장 강하며 0은 끄기입니다. 스캔 원본은 “현상＋스캔”이어야 합니다."],
  "自動灰平衡": ["Auto gray balance", "自動グレーバランス", "자동 그레이 밸런스"],
  "沖印店掃描時逐張校正色偏，例如日光底片拍鎢絲燈的橘色。確定是偏色才修正，並保留一部分；綠地、花田與顏色正常的照片不變。0 關閉。掃描來源須為「底片沖掃」，黑白底片不適用。": ["Color-cast correction that a photo lab applies to each frame while scanning, such as the orange of daylight film under tungsten light. Only a clear cast is corrected, and part of it is kept; lawns, flower fields and photos with normal color do not change. 0 is off. Requires Develop & scan as the scan source; not available for black-and-white film.", "写真店がスキャン時に1枚ずつ行う色かぶり補正です。デイライトフィルムで電球の光を撮ったときのオレンジ色などに効きます。明らかな色かぶりだけを補正し、一部は残します。芝生、花畑、色が正常な写真は変わりません。0 でオフ。スキャン元を「現像＋スキャン」にしてください。白黒フィルムには使えません。", "사진관이 스캔할 때 한 장씩 적용하는 색 치우침 보정입니다. 주광용 필름으로 텅스텐 조명을 찍었을 때의 주황색 등에 작용합니다. 확실한 색 치우침만 보정하고 일부는 남깁니다. 잔디밭, 꽃밭, 색이 정상인 사진은 변하지 않습니다. 0은 끄기입니다. 스캔 원본은 “현상＋스캔”이어야 하며 흑백 필름에는 사용할 수 없습니다."],
  "掃描銳化": ["Scan sharpening", "スキャンシャープネス", "스캔 선명화"],
  "沖印店掃描時的銳化：三色同時變化的邊緣與紋理變俐落，各色獨立的彩色顆粒變平順；黑白底片的顆粒會跟著變銳利。放大檢視時最明顯。50 適中，100 最強，0 關閉。掃描來源須為「底片沖掃」。": ["Sharpening that a photo lab applies while scanning: edges and texture, where all three colors change together, become crisper, while the independent color grain becomes smoother. Grain of black-and-white film gets sharper too. Most visible when zoomed in. 50 is moderate, 100 is strongest, 0 is off. Requires Develop & scan as the scan source.", "写真店がスキャン時に行うシャープ処理です。3色が同時に変わる輪郭と質感はくっきりし、色ごとにばらつくカラー粒子は滑らかになります。白黒フィルムでは粒子もシャープになります。拡大表示で最もよく分かります。50 で中程度、100 で最大、0 でオフ。スキャン元を「現像＋スキャン」にしてください。", "사진관이 스캔할 때 적용하는 선명화입니다. 세 가지 색이 함께 변하는 윤곽과 질감은 또렷해지고, 색마다 따로 나타나는 컬러 입자는 매끄러워집니다. 흑백 필름에서는 입자도 함께 선명해집니다. 확대해서 볼 때 가장 잘 보입니다. 50은 중간, 100이 가장 강하며 0은 끄기입니다. 스캔 원본은 “현상＋스캔”이어야 합니다."],
  "相片": ["Photo", "写真", "사진"],
  "直接掃描底片，或先完成印相再掃描相片。選用印相配方會切換為相片，保留掃描風格。": ["Scan film directly, or print first and scan the photo. A print recipe selects the photo source and preserves the scan style.", "フィルムを直接スキャンするか、プリントした写真をスキャンします。プリントレシピは写真に切り替え、スキャンスタイルを維持します。", "필름을 직접 스캔하거나 인화한 사진을 스캔합니다. 인화 레시피는 사진으로 전환하고 스캔 스타일을 유지합니다."],
  "底片沖掃：照片先成像在底片上，沖洗後掃描底片，負片再扣除片基並反轉成正像。相片：沖洗後先印成相片，再掃描相片。選用相片配方會切換為相片，保留掃描風格。": ["Develop & scan: the picture is exposed on film, developed and scanned; negatives then have the film base removed and are inverted to a positive. Photo: the film is printed first and the print is scanned. Choosing a photo recipe switches to Photo and keeps the scan style.", "現像＋スキャン：写真をフィルムに写し、現像してからスキャンします。ネガはベースの色を差し引き、反転してポジにします。写真：現像後にプリントし、そのプリントをスキャンします。写真レシピを選ぶと「写真」に切り替わり、スキャンスタイルは保持されます。", "현상＋스캔: 사진을 필름에 담아 현상한 뒤 스캔하며, 네거티브는 베이스 색을 빼고 반전해 포지티브로 만듭니다. 사진: 현상 후 먼저 인화하고 그 사진을 스캔합니다. 사진 레시피를 선택하면 사진으로 바뀌고 스캔 스타일은 유지됩니다."],
  "目前直接掃描底片，不經過印相紙，因此紙白反射率與紙黑密度偏移不會生效。請將「掃描來源」改為「相片」後調整。": ["Direct film scanning bypasses photographic paper, so paper white reflectance and black density offset have no effect. Set Scan source to Photo to use these controls.", "現在はフィルムを直接スキャンしているため、印画紙の白反射率と黒濃度補正は適用されません。スキャン元を写真に変更してください。", "필름 직접 스캔은 인화지를 거치지 않으므로 용지 흰색 반사율과 검정 농도 오프셋이 적용되지 않습니다. 스캔 소스를 사진으로 변경하세요."],
  "配方只套用散射、紙白與紙黑密度，保留目前印相材料，可自由搭配。掃描來源設為相片，保留底掃開關與風格；反轉片不適用。": ["Applies only scatter, paper white and black density. Keeps the selected paper material for independent combinations. Selects photo scanning while preserving scan on/off and style. Unavailable for reversal film.", "配方は散乱、紙白、黒濃度のみを適用し、選択した印画紙を保持して自由に組み合わせられます。写真スキャンに切り替え、オン／オフとスタイルは保持します。リバーサルは対象外です。", "레시피는 산란, 용지 흰색과 검정 농도만 적용하며 선택한 인화지는 유지하여 자유롭게 조합할 수 있습니다. 사진 스캔으로 전환하고 스캔 켜기/끄기와 스타일은 유지합니다. 리버설 필름은 제외됩니다."],
  "配方只套用散射、紙白與紙黑密度，保留目前相片材料，可自由搭配。掃描來源設為相片，保留底掃開關與風格；反轉片不適用。": ["Applies only scatter, paper white and black density. Keeps the selected paper material for independent combinations. Selects photo scanning while preserving scan on/off and style. Unavailable for reversal film.", "配方は散乱、紙白、黒濃度のみを適用し、選択した印画紙を保持して自由に組み合わせられます。写真スキャンに切り替え、オン／オフとスタイルは保持します。リバーサルは対象外です。", "레시피는 산란, 용지 흰색과 검정 농도만 적용하며 선택한 인화지는 유지하여 자유롭게 조합할 수 있습니다. 사진 스캔으로 전환하고 스캔 켜기/끄기와 스타일은 유지합니다. 리버설 필름은 제외됩니다."],
  "選用配方會套用紙材並將掃描來源設為相片，保留底掃開關與風格。底片先印相，再掃描相片；可微調並存為自訂底片。反轉片不適用。": ["Applies paper settings and selects the photo scan source while preserving scan on/off and style. Print the film, then scan the photo. Fine-tune and save as a custom film. Unavailable for reversal film.", "印画紙設定を適用し、スキャンのオン／オフとスタイルを保って写真スキャンに切り替えます。フィルムをプリントしてから写真をスキャンします。調整して保存可能。リバーサルは対象外です。", "인화지 설정을 적용하고 스캔 켜기/끄기와 스타일을 유지하며 사진 스캔으로 전환합니다. 필름을 인화한 뒤 사진을 스캔합니다. 조정 후 저장할 수 있습니다. 리버설 필름은 제외됩니다."],
  "紙材可用於光學印相及相片掃描；直接掃描底片與正片不套用。不代表原廠紙材量測。": ["Paper applies to optical prints and photo scans, not direct film or reversal scans. Not measured manufacturer paper data.", "印画紙は光学プリントと写真スキャンに適用します。フィルムの直接スキャンとリバーサルには適用しません。メーカーの実測値ではありません。", "인화지는 광학 인화와 사진 스캔에 적용되며 필름 직접 스캔과 리버설에는 적용되지 않습니다. 제조사 실측값이 아닙니다."],
  "印相後的紙基散射會保留於相片掃描；直接掃描底片與正片不套用。": ["Paper scatter is retained in photo scans, but not applied to direct film or reversal scans.", "紙の散乱は写真スキャンにも残ります。フィルムの直接スキャンとリバーサルには適用しません。", "인화지 산란은 사진 스캔에도 유지됩니다. 필름 직접 스캔과 리버설에는 적용되지 않습니다."],
  "調整印相材料最大密度；正值使紙黑更深，相片掃描也會保留此效果。": ["Adjusts maximum paper density. Positive values deepen paper blacks, also retained in photo scans.", "印画紙の最大濃度を調整します。正の値で黒が深くなり、写真スキャンにも残ります。", "인화지 최대 농도를 조정합니다. 양수는 검정을 깊게 하며 사진 스캔에도 유지됩니다."],
  "調整相片材料最大密度；正值使紙黑更深，相片掃描也會保留此效果。": ["Adjusts maximum paper density. Positive values deepen paper blacks, also retained in photo scans.", "印画紙の最大濃度を調整します。正の値で黒が深くなり、写真スキャンにも残ります。", "인화지 최대 농도를 조정합니다. 양수는 검정을 깊게 하며 사진 스캔에도 유지됩니다."],

  "底片預設": ["Film default", "フィルムの初期設定", "필름 기본값"],
  "印相配方": ["Print recipe", "プリントレシピ", "인화 레시피"],
  "相片配方": ["Photo recipe", "写真レシピ", "사진 레시피"],
  "霧面柔階": ["Soft matte", "マット・柔らかな階調", "부드러운 무광"],
  "暖調纖維": ["Warm fiber", "温黒調ファイバー", "웜톤 파이버"],
  "未套用（底掃中）": ["Not applied (scanning)", "未適用（スキャン中）", "미적용 (스캔 중)"],
  "自訂印相": ["Custom print", "カスタムプリント", "사용자 지정 인화"],
  "選用配方會關閉底掃，一次套用紙材、紙白、紙黑與散射；保留曝光、反差及底片特性。可繼續微調並存為自訂底片。反轉片不適用。": ["Selecting a recipe turns off scanning and applies paper, white, black density and scatter settings. Exposure, contrast and film characteristics are preserved. Fine-tune and save as a custom film. Not available for reversal film.", "レシピを選ぶとスキャンがオフになり、印画紙・紙白・黒濃度・散乱を適用します。露出・コントラスト・フィルム特性は維持されます。微調整してカスタムフィルムとして保存できます。リバーサルには使えません。", "레시피를 선택하면 스캔을 끄고 인화지, 백색, 검정 농도, 산란을 적용합니다. 노출, 대비, 필름 특성은 유지됩니다. 미세 조정 후 사용자 지정 필름으로 저장할 수 있습니다. 리버설 필름에는 사용할 수 없습니다."],

  "色層感光差異": ["Color-layer response", "感色層の応答差", "감색층 응답 차이"],
  "各感色層使用獨立暗部、斜率與高光曲線；0 保留原曲線。片種數據為藝術近似。": ["Independent shadow, slope and highlight curves for each color layer. Zero retains the original curve. Stock values are artistic approximations.", "感色層ごとに暗部・傾き・ハイライト曲線を変えます。0 は元の曲線を維持。銘柄値は芸術的な近似です。", "감색층별 암부·기울기·하이라이트 곡선을 조정합니다. 0은 기존 곡선을 유지합니다. 필름별 값은 예술적 근사입니다."],
  "色層抑制": ["Interlayer inhibition", "色層間の抑制", "색층 간 억제"],
  "模擬色層間的密度依賴顯影抑制；0 關閉，並非一般彩度。": ["Density-dependent development inhibition between layers, rather than ordinary saturation. Zero disables it.", "濃度に応じた色層間の現像抑制を模擬します。通常の彩度とは異なり、0 で無効です。", "농도에 따른 색층 간 현상 억제를 모사합니다. 일반 채도 조정과 다르며 0이면 꺼집니다."],
  "抑制擴散範圍": ["Inhibitor diffusion radius", "抑制剤の拡散範囲", "억제제 확산 범위"],
  "抑制劑影響鄰近區域的近似範圍，以畫面長邊百分比表示；需啟用色層抑制或層間效應。": ["Approximate neighboring influence as a percentage of the image long edge. Requires interlayer inhibition or interimage effect.", "画像長辺に対する割合で抑制剤の近傍への影響範囲を指定。色層間の抑制またはインターイメージ効果が必要です。", "이미지 긴 변의 백분율로 주변 억제 범위를 지정합니다. 색층 간 억제 또는 층간 효과가 필요합니다."],
  "層間效應": ["Interimage effect", "インターイメージ効果", "층간 효과"],
  "已顯影的色層抑制相鄰色層，提高色彩分離與邊緣反差；均勻灰階維持不變，0 關閉。": ["Developed layers inhibit their neighbors, increasing color separation and edge contrast. Uniform grays stay unchanged. Zero disables it.", "現像された層が隣の層を抑制し、色の分離とエッジのコントラストを高めます。均一なグレーは変わりません。0 で無効です。", "현상된 층이 이웃 층을 억제하여 색 분리와 경계 대비를 높입니다. 균일한 회색은 변하지 않으며 0이면 꺼집니다."],
  "感光層校正": ["Layer sensitivity correction", "感光層の補正", "감광층 보정"],
  "依 24 色卡的實測反射率修正各感光層的曝光，讓紅色不偏橘、膚色更準；有原廠特性曲線的底片，亮部與暗部的層次也依曲線呈現。中灰不變，0 為校正前的樣貌。": ["Corrects each layer's exposure using measured reflectances of a 24-patch chart, so reds stop leaning orange and skin is more accurate. Films with a published characteristic curve also follow it in the highlights and shadows. Mid-gray stays unchanged; 0 keeps the uncorrected look.", "24 色チャートの実測反射率で各感光層の露光を補正し、赤の橙寄りを抑えて肌色を正確にします。メーカー公表の特性曲線があるフィルムは、明部と暗部の階調もその曲線に従います。中間グレーは変わらず、0 で補正前の見た目になります。", "24색 차트의 실측 반사율로 각 감광층의 노출을 보정하여 빨강이 주황으로 치우치지 않고 피부색이 더 정확해집니다. 제조사가 특성 곡선을 공개한 필름은 밝은 부분과 어두운 부분의 계조도 그 곡선을 따릅니다. 중간 회색은 변하지 않으며 0이면 보정 전 모습입니다."],
  "飽滿紅黃・沉穩綠色": ["Rich reds and yellows · Restrained greens", "豊かな赤と黄・落ち着いた緑", "풍부한 빨강과 노랑 · 차분한 초록"],
  "清透粉彩・柔和膚色": ["Airy pastels · Soft skin tones", "透明感のあるパステル・柔らかな肌色", "맑은 파스텔 · 부드러운 피부색"],
  "鮮明日常・偏綠暗部": ["Vivid everyday color · Greenish shadows", "鮮やかな日常・緑がかった暗部", "선명한 일상 · 초록빛 암부"],
  "經典紀實・粗顆粒": ["Classic documentary · Coarse grain", "王道ドキュメンタリー・粗い粒子", "클래식 다큐멘터리 · 거친 입자"],
  "極細黑白・紅色沉穩": ["Ultra-fine B&W · Subdued reds", "超微粒子の白黒・落ち着いた赤", "초미립자 흑백 · 차분한 빨강"],
  "高反差・亮部紅暈": ["High contrast · Highlight halation", "高コントラスト・光のハレーション", "고대비 · 밝은 영역 할레이션"],
  "紅外假色・洋紅綠葉": ["Infrared false color · Magenta foliage", "赤外フォールスカラー・マゼンタの葉", "적외선 가색상 · 마젠타빛 잎"],
  "依原廠光譜感度圖重建三層感光，搭配反轉片深黑與較陡的階調，紅與黃飽滿、綠色沉穩。": ["Rebuilds the three layers from the published spectral sensitivity, with the deep blacks and steeper tones of a slide film: rich reds and yellows, restrained greens.", "メーカー公表の分光感度から三層を再現。リバーサルらしい深い黒と急な階調で、赤と黄は豊かに、緑は落ち着いて描写します。", "제조사가 공개한 분광 감도로 세 감광층을 재현하고 슬라이드 필름의 깊은 검정과 가파른 계조를 더해 빨강과 노랑은 풍부하게, 초록은 차분하게 표현합니다."],
  "依原廠光譜感度圖重建三層感光，並以第四感色層抑制紅感層，讓青綠更乾淨；低反差、寬容層次。": ["Rebuilds the three layers from the published spectral sensitivity and adds a fourth layer that inhibits the red layer for cleaner cyans and greens. Low contrast with wide latitude.", "メーカー公表の分光感度から三層を再現し、第四の感色層で赤感層を抑制して青緑をより澄んだ色にします。低コントラストで広いラティチュード。", "제조사가 공개한 분광 감도로 세 감광층을 재현하고 네 번째 감색층으로 적감층을 억제해 청록이 더 깨끗합니다. 낮은 대비와 넓은 관용도."],
  "依原廠光譜感度圖重建三層感光與第四感色層，並提高層間效應，呈現鮮明的日常色彩與偏綠暗部。": ["Rebuilds the three layers and the fourth layer from the published spectral sensitivity, with stronger interimage effect for vivid everyday color and greenish shadows.", "メーカー公表の分光感度から三層と第四の感色層を再現し、インターイメージ効果を強めて、鮮やかな日常の色と緑がかった暗部を表現します。", "제조사가 공개한 분광 감도로 세 감광층과 네 번째 감색층을 재현하고 층간 효과를 높여 선명한 일상 색과 초록빛 암부를 표현합니다."],
  "依原廠光譜感度圖決定各色明暗，對藍光較敏感，再經長直線銀鹽曲線與粗顆粒。": ["The published spectral sensitivity sets how each color renders, with extra response to blue, followed by a long, straight silver curve and coarse grain.", "メーカー公表の分光感度で各色の明暗を決め、青に敏感な特性を再現。長い直線部をもつ銀塩カーブと粗い粒子で仕上げます。", "제조사가 공개한 분광 감도로 각 색의 명암을 정하고 파랑에 민감한 특성을 재현한 뒤, 직선부가 긴 은염 곡선과 거친 입자를 더합니다."],
  "依原廠光譜圖決定各色明暗，640 nm 以上的深紅幾乎不感光，紅色沉穩、顆粒極細。": ["The published spectral curve sets how each color renders. Deep reds beyond 640 nm barely register, so reds stay subdued; grain is extremely fine.", "メーカー公表の分光曲線で各色の明暗を決めます。640 nm を超える深い赤にはほとんど感光せず、赤は落ち着き、粒子は極めて微細です。", "제조사가 공개한 분광 곡선으로 각 색의 명암을 정합니다. 640 nm 이상의 짙은 빨강에는 거의 감광하지 않아 빨강이 차분하며 입자가 매우 곱습니다."],
  "三層感光取自原廠光譜圖的峰值與肩部；反差高、寬容度窄，抗暈層有限而帶有紅暈。": ["Layer sensitivities follow the peaks and shoulders of the published wedge spectrogram. High contrast, narrow latitude, and limited anti-halation that leaves a red glow.", "メーカー公表の分光図のピークと肩から三層の感度を設定。高コントラストで狭いラティチュード、ハレーション防止層が弱く赤い光がにじみます。", "제조사 분광도의 피크와 어깨 위치로 세 층의 감도를 설정합니다. 대비가 높고 관용도가 좁으며, 할레이션 방지층이 약해 붉은 빛 번짐이 나타납니다."],
  "紅外、紅、綠三層依序成為紅、綠、藍，葉片轉為洋紅。相片沒有紅外資訊，由綠葉的顏色推估。": ["Infrared, red and green layers become red, green and blue, turning foliage magenta. Photos carry no infrared data, so it is estimated from the color of green leaves.", "赤外・赤・緑の三層がそれぞれ赤・緑・青になり、葉はマゼンタに変わります。写真には赤外情報がないため、緑の葉の色から推定します。", "적외선·빨강·초록 층이 각각 빨강·초록·파랑이 되어 잎이 마젠타로 바뀝니다. 사진에는 적외선 정보가 없어 초록 잎의 색으로 추정합니다."],
  "柔調反轉・自然膚色": ["Soft slide film · Natural skin tones", "軟調リバーサル・自然な肌色", "부드러운 슬라이드 · 자연스러운 피부색"],
  "三色染印・濃郁電影": ["Three-strip dye transfer · Rich cinema color", "三色ダイトランスファー・濃厚な映画色", "3색 염료 전사 · 진한 영화 색감"],
  "雙色染印・橘紅青綠": ["Two-color dye print · Orange-red and teal", "二色染料・橙赤と青緑", "2색 염료 · 주홍과 청록"],
  "反裝底片・深紅橘黃": ["Reversed film · Deep red to amber", "裏返しフィルム・深紅から橙黄", "뒤집은 필름 · 짙은 빨강에서 주황"],
  "濕版感藍・暖褐影調": ["Blue-sensitive wet plate · Warm brown tone", "青感性の湿板・温かい褐色調", "청감광 습판 · 따뜻한 갈색조"],
  "依原廠光譜感度圖與特性曲線重建的柔調反轉片，亮部過渡較緩、膚色自然、顆粒極細。": ["A soft slide film rebuilt from its published spectral sensitivity and characteristic curve: gentle highlight roll-off, natural skin and very fine grain.", "メーカー公表の分光感度と特性曲線から再現した軟調リバーサル。ハイライトはなだらかで、肌色は自然、粒子は極めて細かくなります。", "제조사가 공개한 분광 감도와 특성 곡선으로 재현한 부드러운 슬라이드 필름입니다. 하이라이트가 완만하고 피부색이 자연스러우며 입자가 매우 곱습니다."],
  "三條黑白分色負片分別記錄紅、綠、藍，再把三種純淨染料依序轉印；色彩濃郁、紅色鮮明，並帶有淡淡的黑白輪廓影像。": ["Three black-and-white negatives record red, green and blue, then three pure dyes are transferred in turn. Rich color, vivid reds and a faint black-and-white key image.", "赤・緑・青を 3 本の白黒ネガに分けて記録し、純度の高い 3 種の染料を順に転写します。濃厚な色と鮮やかな赤に、淡い白黒のキー画像が重なります。", "빨강, 초록, 파랑을 흑백 네거티브 3개에 나누어 기록한 뒤 순도 높은 염료 3종을 차례로 전사합니다. 색이 진하고 빨강이 선명하며 옅은 흑백 키 이미지가 겹칩니다."],
  "只有紅、綠兩條記錄，染成橘紅與藍綠兩色；膚色溫潤，天空轉為青綠，純藍、黃與紫無法呈現。": ["Only red and green records exist, dyed orange-red and blue-green. Skin stays warm and skies turn teal; pure blue, yellow and purple cannot be reproduced.", "赤と緑の 2 記録だけを橙赤と青緑に染めます。肌色は温かく、空は青緑になり、純粋な青・黄・紫は再現できません。", "빨강과 초록 기록만 주홍과 청록으로 염색합니다. 피부색은 따뜻하고 하늘은 청록이 되며 순수한 파랑, 노랑, 보라는 표현되지 않습니다."],
  "底片反裝，光線先穿過片基與紅感層，黃色濾層再擋下藍光；暗部深紅、亮部轉為橘黃，曝光越多越偏黃。": ["The film is loaded backwards, so light passes the base and red layer first and the yellow filter then blocks blue. Shadows go deep red and highlights amber; more exposure shifts toward yellow.", "フィルムを裏返しに装填し、光はまずベースと赤感層を通り、黄フィルター層が青を遮ります。暗部は深紅、明部は橙黄になり、露光を増やすほど黄色に寄ります。", "필름을 뒤집어 넣어 빛이 베이스와 적감층을 먼저 지나고 노란 필터층이 파랑을 막습니다. 어두운 곳은 짙은 빨강, 밝은 곳은 주황이 되며 노출이 많을수록 노랗게 변합니다."],
  "濕版火棉膠只對藍光與紫外線感光，藍天偏白，紅、黃與膚色偏暗，影像帶暖褐色。": ["Wet-plate collodion responds only to blue and ultraviolet light: blue skies turn pale, while reds, yellows and skin darken. The image has a warm brown tone.", "湿板コロジオンは青と紫外線だけに感光します。青空は白く、赤・黄・肌は暗く写り、画像は温かい褐色を帯びます。", "습판 콜로디온은 파랑과 자외선에만 감광합니다. 파란 하늘은 하얗게, 빨강과 노랑, 피부는 어둡게 나오며 이미지는 따뜻한 갈색을 띱니다."],
  "忠實自然・細緻負片": ["Faithful color · Fine-grain negative", "忠実で自然・微粒子ネガ", "충실한 색 · 고운 입자 네거티브"],
  "黑白電影・扎實對比": ["Black-and-white cinema · Firm contrast", "白黒映画・締まったコントラスト", "흑백 영화 · 탄탄한 대비"],
  "平板顆粒・自然層次": ["Tabular grain · Natural tones", "平板粒子・自然な階調", "평판 입자 · 자연스러운 계조"],
  "依原廠光譜感度圖與特性曲線重建，以第四感色層抑制紅感層；色彩忠實、膚色自然，暗部過渡柔和、顆粒極細。": ["Rebuilt from the published spectral sensitivity and characteristic curve, with a fourth color layer that restrains the red layer. Faithful color, natural skin, gentle shadows and very fine grain.", "メーカー公表の分光感度と特性曲線から再構成し、第 4 の感色層で赤感層を抑えます。忠実な色、自然な肌、なだらかな暗部とごく細かい粒子。", "제조사가 공개한 분광 감도와 특성 곡선으로 재구성하고, 네 번째 감색층이 적감층을 억제합니다. 충실한 색, 자연스러운 피부, 부드러운 암부와 아주 고운 입자입니다."],
  "依原廠資料重建的黑白電影底片；對藍光特別敏感，天空偏亮、暗部直接，中間調扎實並帶明顯顆粒。": ["A black-and-white motion-picture film rebuilt from published data. Strong blue sensitivity gives pale skies, with direct shadows, firm midtones and visible grain.", "公表資料から再構成した白黒映画用フィルム。青に強く感光して空は明るく、暗部は締まり、しっかりした中間調と目立つ粒子。", "공개 자료로 재구성한 흑백 영화 필름입니다. 청색에 민감해 하늘이 밝고, 암부가 단단하며, 탄탄한 중간조와 뚜렷한 입자를 보입니다."],
  "依原廠資料重建的平板顆粒黑白片；對藍光較不敏感，各色明暗接近人眼，層次長而顆粒細。": ["A tabular-grain black-and-white film rebuilt from published data. Lower blue sensitivity renders colors close to how the eye sees them, with a long tonal scale and fine grain.", "公表資料から再構成した平板粒子の白黒フィルム。青への感度が低めで、色の明暗が見た目に近く、階調は長く粒子は細かい。", "공개 자료로 재구성한 평판 입자 흑백 필름입니다. 청색 감도가 낮아 색의 명암이 눈으로 보는 것과 비슷하고, 계조가 길며 입자가 곱습니다."],
  "極濃反轉・豔紅深影": ["Ultra-vivid slide · Hot reds, deep shadows", "超鮮やかなリバーサル・燃える赤と深い影", "초고채도 슬라이드 · 강렬한 빨강과 깊은 암부"],
  "鎢光電影・濃郁通透": ["Tungsten cinema · Rich, translucent color", "タングステン映画・濃く透明な色", "텅스텐 영화 · 진하고 투명한 색"],
  "依原廠光譜感度圖與特性曲線重建的鎢光電影負片；反差高、色彩濃而透明，黑色扎實、膚色仍然平穩。": ["A tungsten-balanced motion-picture negative rebuilt from the published spectral sensitivity and characteristic curve. High contrast and rich, translucent color, with firm blacks and steady skin tones.", "公表された分光感度図と特性曲線から再構成したタングステン用映画ネガ。コントラストが高く、色は濃く透明で、黒は締まり、肌色は安定しています。", "공개된 분광 감도도와 특성 곡선으로 재구성한 텅스텐용 영화 네거티브. 대비가 높고 색이 진하면서 투명하며, 검정은 단단하고 피부색은 안정적입니다."],
  "高感日常・粗顆粒": ["High-speed everyday · Coarse grain", "高感度の日常・粗い粒子", "고감도 일상 · 거친 입자"],
  "極細平板・銳利線條": ["Ultra-fine tabular grain · Crisp lines", "超微粒子の平板粒子・鋭い線", "초미립 평판 입자 · 또렷한 선"],
  "依原廠光譜感度圖與特性曲線重建的高彩度反轉片；紅感層延伸更遠，紅與洋紅濃烈，暗部深、亮部收得快。": ["A high-saturation slide film rebuilt from the published spectral sensitivity and characteristic curve. The red layer reaches further, so reds and magentas are intense, with deep shadows and fast-closing highlights.", "公表された分光感度図と特性曲線から再構成した高彩度リバーサルフィルム。赤感層がより長波長まで伸び、赤とマゼンタが強く、影は深く、ハイライトは早く詰まります。", "공개된 분광 감도도와 특성 곡선으로 재구성한 고채도 슬라이드 필름. 적감층이 더 길게 뻗어 빨강과 마젠타가 강렬하고, 암부는 깊으며 하이라이트는 빨리 닫힙니다."],
  "依原廠資料重建的高感光日用負片；反差較強、顆粒明顯，色彩鮮明，暗部很快沉下去。": ["A high-speed everyday negative rebuilt from published data. Firm contrast, visible grain and vivid color, with shadows that fall away quickly.", "公表資料から再構成した高感度の日常用ネガ。コントラストは強めで粒子が目立ち、色は鮮やか、影は早く沈みます。", "공개 자료로 재구성한 고감도 일상용 네거티브. 대비가 강하고 입자가 뚜렷하며 색이 선명하고, 암부는 빠르게 가라앉습니다."],
  "依原廠資料重建的低速平板顆粒黑白片；顆粒極細、線條銳利，藍色偏亮、紅色略暗，中間調平順。": ["A slow tabular-grain black-and-white film rebuilt from published data. Extremely fine grain and crisp lines, with bright blues, slightly dark reds and smooth midtones.", "公表資料から再構成した低感度の平板粒子白黒フィルム。極めて細かい粒子と鋭い線、明るめの青とやや暗い赤、なめらかな中間調が特徴です。", "공개 자료로 재구성한 저감도 평판 입자 흑백 필름. 입자가 극히 곱고 선이 또렷하며, 파랑은 밝고 빨강은 약간 어두우며 중간조가 매끄럽습니다."],
  "日光電影・扎實暖膚": ["Daylight cinema · Firm blacks, warm skin", "デイライト映画・締まった黒と暖かい肌", "주광 영화 · 단단한 검정과 따뜻한 피부"],
  "電視新聞・樸素舊色": ["TV news · Plain, dated color", "テレビニュース・素朴で懐かしい色", "TV 뉴스 · 소박하고 빛바랜 색"],
  "極豔負片・飽滿紅綠": ["Ultra-vivid negative · Bold reds and greens", "超鮮やかなネガ・濃い赤と緑", "초고채도 네거티브 · 강한 빨강과 초록"],
  "黑白幻燈・深黑強反差": ["Black-and-white slide · Deep blacks", "白黒スライド・深い黒と強い対比", "흑백 슬라이드 · 깊은 검정과 강한 대비"],
  "依原廠資料重建的 2026 年日光電影負片；寬容度比 VISION3 短，黑色扎實、色彩較濃，膚色溫暖。": ["A daylight motion-picture negative from 2026, rebuilt from published data. Shorter latitude than VISION3, with firm blacks, fuller color and warm skin.", "2026年のデイライト映画用ネガを公表資料から再構成。VISION3より寛容度が短く、黒は締まり、色は濃いめで、肌は暖かく写ります。", "2026년 주광용 영화 네거티브를 공개 자료로 재구성했습니다. VISION3보다 관용도가 짧고 검정이 단단하며, 색은 더 진하고 피부는 따뜻합니다."],
  "依原廠資料重建的電視新聞用反轉片；三層感光重疊較多，色彩樸素而略帶舊時代氣息，亮部收得緩、顆粒明顯。": ["A television-news slide film rebuilt from published data. Its layers overlap widely, giving plain, slightly dated color, gradual highlights and visible grain.", "テレビニュース用リバーサルフィルムを公表資料から再構成。三層の感光域が大きく重なり、素朴でどこか懐かしい色、緩やかなハイライト、目立つ粒子が特徴です。", "공개 자료로 재구성한 TV 뉴스용 슬라이드 필름. 세 감광층이 넓게 겹쳐 색이 소박하고 옛 느낌이 나며, 하이라이트는 완만하고 입자가 눈에 띕니다."],
  "依原廠資料重建的高彩度日用負片；三層感光分得很開，紅與綠鮮豔飽滿，中頻清晰度高、顆粒極細。": ["A very saturated everyday negative rebuilt from published data. Well separated layers give bold reds and greens, with crisp detail and very fine grain.", "公表資料から再構成した高彩度の日常用ネガ。三層の感光域がはっきり分かれ、赤と緑が濃く、細部は鋭く、粒子は極めて細かく写ります。", "공개 자료로 재구성한 고채도 일상용 네거티브. 세 감광층이 뚜렷이 분리되어 빨강과 초록이 진하고, 디테일이 또렷하며 입자가 매우 곱습니다."],
  "低彩人像・柔和中性": ["Low-saturation portrait · Soft neutral tones", "低彩度ポートレート・柔らかなニュートラル", "저채도 인물 · 부드러운 중간 톤"],
  "依原廠資料重建的專業人像負片；原廠定位為低彩度、低反差，用來壓低過濃的顏色與過強的光比，顆粒極細。": ["A professional portrait negative rebuilt from published data. Agfa positioned it as low in saturation and contrast, to calm strong colours and harsh lighting, with very fine grain.", "公表資料から再構成したプロ用ポートレートネガ。彩度とコントラストを抑える設計で、強すぎる色や明暗差を和らげ、粒子は極めて細かく写ります。", "공개 자료로 재구성한 전문가용 인물 네거티브. 채도와 대비를 낮춘 설계로 지나치게 진한 색과 강한 명암을 누그러뜨리며 입자가 매우 곱습니다."],
  "極高彩度負片・濃烈原色": ["Extreme-saturation negative · Intense primaries", "極彩度ネガ・強烈な原色", "극고채도 네거티브 · 강렬한 원색"],
  "依原廠資料重建的低感度負片；原廠定位為「極高彩度」，連薄霧裡的淡色也會變濃，紅、綠、藍都比 Ultra 100 強烈。": ["A slow negative rebuilt from published data. Agfa rated its saturation extremely high: even pale colours in haze turn rich, and reds, greens and blues are stronger than on Ultra 100.", "公表資料から再構成した低感度ネガ。メーカーが「極めて高い彩度」と位置づけた一本で、霞の中の淡い色まで濃くなり、赤・緑・青は Ultra 100 より強烈です。", "공개 자료로 재구성한 저감도 네거티브. 제조사가 매우 높은 채도로 분류한 필름으로, 옅은 안개 속의 연한 색까지 진해지고 빨강·초록·파랑이 Ultra 100보다 강렬합니다."],
  "依原廠資料重建的黑白幻燈片；直接沖成正片，黑色深、反差強，紅色偏暗，銀粒在暗部較明顯。": ["A black-and-white slide film rebuilt from published data. Processed straight to a positive, it has deep blacks, strong contrast and darker reds, with grain most visible in the shadows.", "公表資料から再構成した白黒スライドフィルム。直接ポジに現像するため黒が深く、コントラストが強く、赤は暗めで、粒子は影の部分で目立ちます。", "공개 자료로 재구성한 흑백 슬라이드 필름. 바로 포지티브로 현상해 검정이 깊고 대비가 강하며, 빨강은 어둡고 입자는 암부에서 더 잘 보입니다."],
  "澱粉彩粒・淡黃玫紅": ["Dyed starch grains · Pale yellow, rosy red", "でんぷん色粒・淡い黄とばら色の赤", "전분 색입자 · 옅은 노랑과 장밋빛 빨강"],
  "網屏加色・三〇年代": ["Additive screen · 1930s", "加色スクリーン・1930年代", "가색 스크린 · 1930년대"],
  "依原廠資料重建的 Agfa 日用負片；反差扎實，紅色偏暖、綠色濃，帶有明亮假日快照的感覺。": ["An everyday Agfa negative rebuilt from published data. Firm contrast, warm reds and dense greens, with the feel of a bright holiday snapshot.", "公表資料から再構成した Agfa の日常用ネガ。締まったコントラスト、暖かい赤と濃い緑で、明るい休日のスナップのような印象です。", "공개 자료로 재구성한 Agfa 일상용 네거티브. 단단한 대비, 따뜻한 빨강과 짙은 초록으로 밝은 휴일 스냅 같은 느낌을 줍니다."],
  "依實測光譜重建的 1907 年彩色乾版；光穿過橘紅、綠、藍紫三色澱粉粒後相加成色，黃色偏淡、紅色帶玫瑰味，整體柔和。沒有公布特性曲線，反差為設計值。": ["A 1907 color plate rebuilt from measured spectra. Light passing through orange-red, green and blue-violet starch grains adds up to color, giving pale yellows, rosy reds and a soft look. No characteristic curve was published, so contrast is a design value.", "測定された分光データから再構成した1907年のカラー乾板。橙赤・緑・青紫に染めたでんぷん粒を通った光が加算されて色になります。黄は淡く、赤はばら色を帯び、全体に柔らかな描写です。特性曲線は公表されていないため、コントラストは設計値です。", "측정된 분광 자료로 재구성한 1907년 컬러 건판. 주홍, 초록, 청자색 전분 입자를 통과한 빛이 더해져 색이 됩니다. 노랑은 옅고 빨강은 장밋빛을 띠며 전체적으로 부드럽습니다. 공개된 특성 곡선이 없어 대비는 설계값입니다."],
  "依實測光譜重建的 1935 年加色彩色片；紅、綠、藍細網屏讓光相加成色，黃色收斂、紅色鮮而偏橘，暗部厚實。不畫出規則網格，反差為設計值。": ["A 1935 additive color film rebuilt from measured spectra. A fine red, green and blue screen adds light into color, with restrained yellows, vivid orange-leaning reds and solid shadows. The regular grid itself is not drawn, and contrast is a design value.", "測定された分光データから再構成した1935年の加色式カラーフィルム。赤・緑・青の細かなスクリーンを通った光が加算されて色になります。黄は控えめ、赤は鮮やかでやや橙寄り、暗部は重厚です。規則的な格子模様は描画せず、コントラストは設計値です。", "측정된 분광 자료로 재구성한 1935년 가색 컬러 필름. 빨강, 초록, 파랑의 미세한 스크린을 통과한 빛이 더해져 색이 됩니다. 노랑은 절제되고 빨강은 선명하며 주홍에 가깝고 암부는 묵직합니다. 규칙적인 격자무늬는 그리지 않으며 대비는 설계값입니다."],
  "即影即有・強反差窄寬容": ["Instant · Strong contrast, narrow range", "インスタント・高コントラスト、狭いラティチュード", "즉석 · 강한 대비, 좁은 관용도"],
  "依原廠曲線與實測染料重建的即影即有；反差強、寬容度窄，亮部很快全白，黑色偏淺並微微偏紫，細節柔軟。": ["An instant print rebuilt from published curves and measured dyes. Strong contrast and a narrow exposure range: highlights reach white quickly, blacks stay shallow with a faint violet tint, and detail is soft.", "公表された特性曲線と実測した色素から再構成したインスタント写真。コントラストが強くラティチュードが狭いため、明部はすぐ白くなり、黒は浅めでわずかに紫を帯びる。細部は柔らか。", "공개된 특성 곡선과 실측 염료로 재구성한 즉석 사진. 대비가 강하고 관용도가 좁아 밝은 부분은 금방 하얘지고, 검정은 얕으며 살짝 보랏빛을 띱니다. 세부는 부드럽습니다."],
  "即影即有・乾淨色彩微紫暗部": ["Instant · Clean color, faint violet shadows", "インスタント・澄んだ色、わずかに紫の暗部", "즉석 · 맑은 색, 살짝 보랏빛 암부"],
  "依原廠曲線與染料光譜重建的即影即有；色彩乾淨、黑色較深並微微偏紫，亮部很快全白，細節柔軟。": ["An instant print rebuilt from published curves and dye spectra. Clean color, fairly deep blacks with a faint violet tint, highlights that reach white quickly, and soft detail.", "公表された特性曲線と色素スペクトルから再構成したインスタント写真。色は澄み、黒は深めでわずかに紫を帯びる。明部はすぐ白くなり、細部は柔らか。", "공개된 특성 곡선과 염료 스펙트럼으로 재구성한 즉석 사진. 색이 맑고 검정은 비교적 깊으며 살짝 보랏빛을 띱니다. 밝은 부분은 금방 하얘지고 세부는 부드럽습니다."],
  "撕拉片・奶油亮部紫暗部": ["Peel-apart · Creamy highlights, violet shadows", "ピールアパート・クリーム色の明部と紫の暗部", "필어파트 · 크림빛 명부와 보랏빛 암부"],
  "依原廠曲線與實測染料重建的撕拉片；反差柔和，亮部偏奶油黃、暗部偏紫，黑色偏淺，沖洗溫度影響明顯。": ["A peel-apart print rebuilt from published curves and measured dyes. Gentle contrast, creamy yellow highlights, violet shadows and shallow blacks. Processing temperature has a strong effect.", "公表された特性曲線と実測した色素から再構成したピールアパート写真。コントラストは穏やかで、明部はクリーム色、暗部は紫を帯び、黒は浅め。処理温度の影響が大きい。", "공개된 특성 곡선과 실측 염료로 재구성한 필어파트 사진. 대비가 부드럽고 밝은 부분은 크림빛, 어두운 부분은 보랏빛이며 검정은 얕습니다. 현상 온도의 영향이 큽니다."],
  "紅外線底片・發光綠葉黑天空": ["Infrared film · Glowing foliage, black skies", "赤外線フィルム・光る葉と黒い空", "적외선 필름 · 빛나는 잎과 검은 하늘"],
  "依原廠資料重建的高感度紅外線黑白片；綠葉明亮發光、藍天沉黑、膚色光滑白皙，亮部帶有沒有抗暈層的光暈與粗顆粒。紅外光由顏色推估，綠色物品會偏亮。": ["A high-speed infrared black-and-white film rebuilt from published data. Foliage glows, blue skies turn nearly black, skin looks smooth and pale, and highlights bloom because the film has no anti-halation layer. Infrared light is estimated from color, so green objects may look too bright.", "公開データから再現した高感度赤外線モノクロフィルム。葉は明るく光り、青空はほぼ黒、肌はなめらかに白く写り、ハレーション防止層がないためハイライトがにじみます。赤外光は色から推定するため、緑色の物は明るくなりすぎることがあります。", "공개된 자료로 재현한 고감도 적외선 흑백 필름입니다. 잎은 밝게 빛나고 파란 하늘은 거의 검게, 피부는 매끄럽고 희게 나오며, 헐레이션 방지층이 없어 밝은 부분이 번집니다. 적외선은 색에서 추정하므로 녹색 물건은 지나치게 밝아질 수 있습니다."],
  "控制風格本身的套用程度；數值越高風格越明顯。曝光、白平衡、降噪、暗角與膚色等修正不受影響，會完整作用；「效果計算」選舊版時，修正會依同一比例減弱。": ["Controls how strongly the look itself is applied; higher is stronger. Corrections such as exposure, white balance, noise reduction, vignette and skin are unaffected and act in full. With Effect Calculation set to Legacy, corrections are reduced by the same ratio.", "スタイル自体の適用度です。値を上げるほど強くなります。露出、ホワイトバランス、ノイズ除去、周辺光量、肌などの補正には影響せず、そのまま適用されます。「効果の計算」が旧版の場合は、補正も同じ割合で弱まります。", "스타일 자체의 적용 정도입니다. 값이 클수록 스타일이 뚜렷해집니다. 노출, 화이트 밸런스, 노이즈 감소, 비네팅, 피부 등의 보정은 영향을 받지 않고 그대로 적용됩니다. ‘효과 계산’이 이전 버전이면 보정도 같은 비율로 약해집니다."],
  "模擬顯影的進行與藥水的消耗。設為 0 時關閉，以下各項都不會生效；提高後，時間越長、溫度越高、藥水越活躍，反差越強。擴散影響明暗交界的範圍，提高攪拌會減弱藥水耗竭造成的局部差異。": ["Simulates development progress and developer exhaustion. At 0 it is off and the controls below do nothing. Above 0, longer time, higher temperature and more active developer raise contrast. Diffusion sets the reach along light–dark edges, and more agitation reduces local differences caused by exhaustion.", "現像の進み方と現像液の消耗を再現します。0 でオフになり、以下の項目は働きません。上げると、時間が長いほど、温度が高いほど、現像液が活発なほどコントラストが強くなります。拡散は明暗の境目に及ぶ範囲、攪拌を増やすと消耗による局所的な差が弱まります。", "현상 진행과 현상액 소모를 재현합니다. 0이면 꺼지며 아래 항목은 작동하지 않습니다. 값을 올리면 시간이 길수록, 온도가 높을수록, 현상액이 활발할수록 대비가 강해집니다. 확산은 명암 경계에 미치는 범위이며, 교반을 늘리면 소모로 생기는 국부 차이가 줄어듭니다."],
  "底片預設保留片種原有的銀密度。提高數值讓更多銀留在片上，反差更高、色彩更淡；降低則相反，中灰亮度大致不變。回到預設只清除額外調整，不會移除底片本身的保留銀。": ["Film default retains the stock’s original silver. Higher values leave more silver in the film for stronger contrast and muted color; lower values do the opposite, with mid-gray staying about the same. Reset clears only the extra adjustment, preserving the stock’s retained silver.", "フィルムの初期設定は銘柄本来の銀濃度を維持します。値を上げるとフィルムに残る銀が増え、コントラストが強く色は淡くなり、下げるとその逆になります。中間グレーの明るさはほぼ変わりません。リセットは追加分だけを戻し、元の残留銀は維持します。", "필름 기본값은 필름 고유의 은 농도를 유지합니다. 값을 높이면 필름에 은이 더 남아 대비가 강해지고 색은 옅어지며, 낮추면 그 반대입니다. 중간 회색 밝기는 거의 변하지 않습니다. 초기화는 추가 조정만 지우며 필름 자체의 잔류 은은 유지합니다."],
  "調整相片材料的最大密度；正值使紙黑更深、暗部反差略增，相片掃描也會保留此效果。": ["Adjusts maximum paper density. Positive values deepen paper blacks and slightly raise shadow contrast, also retained in photo scans.", "印画紙の最大濃度を調整します。正の値で黒が深くなり、暗部のコントラストも少し上がります。写真スキャンにも残ります。", "인화지 최대 농도를 조정합니다. 양수는 검정을 깊게 하고 어두운 부분의 대비를 조금 높이며 사진 스캔에도 유지됩니다."],
  "調整模擬顯影的時間；越長反差越強，越短越柔和。需先提高顯影效果。": ["Sets simulated development time: longer gives stronger contrast, shorter is softer. Raise Development Effect first.", "模擬現像の時間を調整します。長いほどコントラストが強く、短いほど柔らかくなります。先に現像効果を上げてください。", "모의 현상 시간을 조절합니다. 길수록 대비가 강하고 짧을수록 부드럽습니다. 먼저 현상 효과를 높이세요."],
  "以 20°C 為參考的相對反應速率模型，溫度越高反差越強；需啟用顯影效果，不是特定藥水的時間表。Polaroid Spectra、669 與 667 依原廠 13°C 與 35°C 的曲線直接改變成品：低溫偏暗、高溫偏亮，彩色片的色調也隨之改變，不需啟用顯影效果。": ["Relative reaction rate referenced to 20°C; higher temperature gives stronger contrast. Requires the development effect. This is not a development time chart for a specific processing chemical. Polaroid Spectra, 669 and 667 follow the published 13°C and 35°C curves and change the print directly: cold is darker, heat is lighter, and on the color films the tint shifts too, with no need to turn on the development effect.", "20°C を基準とする相対反応速度モデルで、温度が高いほどコントラストが強くなります。現像効果を有効にする必要があります。特定の現像薬品の処理時間表ではありません。Polaroid Spectra、669、667 は公表された 13°C と 35°C の特性曲線に従って仕上がりが直接変わります。低温では暗く、高温では明るくなり、カラーフィルムでは色調も変化します。現像効果を有効にする必要はありません。", "20°C 기준 상대 반응 속도 모델로, 온도가 높을수록 대비가 강해집니다. 현상 효과를 켜야 하며 특정 현상 약품의 처리 시간표는 아닙니다. Polaroid Spectra, 669, 667은 공개된 13°C와 35°C 특성 곡선에 따라 결과가 직접 바뀝니다. 저온에서는 어둡고 고온에서는 밝아지며 컬러 필름은 색조도 달라집니다. 현상 효과를 켤 필요가 없습니다."],
  "顯影劑的相對活性，100 為參考；越高反差越強。需啟用顯影效果。": ["Relative developer activity; 100 is the reference. Higher gives stronger contrast. Requires the development effect.", "現像液の相対活性です。100 が基準で、高いほどコントラストが強くなります。現像効果を有効にする必要があります。", "현상액의 상대 활성도입니다. 100이 기준이며 높을수록 대비가 강해집니다. 현상 효과를 켜야 합니다."],
  "舊版計算的增減感、顆粒與色層反差只作用在底片與原片。到數位調整的「整體」分頁，把「效果計算」改成最新版，這裡就能調整。": ["With the Legacy calculation, push/pull, grain and layer contrast act on film and Original only. Open the Overall tab under digital adjustments and set Effect calculation to Latest to use them here.", "旧版の計算では、増減感、粒子、色層コントラストはフィルムとオリジナルだけに働きます。デジタル調整の「全体」タブで「効果の計算」を最新版にすると、ここでも調整できます。", "이전 버전 계산에서는 증감감, 입자, 색층 대비가 필름과 원본에만 작용합니다. 디지털 조정의 ‘전체’ 탭에서 ‘효과 계산’을 최신 버전으로 바꾸면 여기에서도 조정할 수 있습니다."],
  "黑白相紙不會染上光源的顏色：色溫較低的光反差較柔，較高的光反差較強。": ["Black-and-white paper does not take on the light’s color: warmer light gives softer contrast, cooler light stronger contrast.", "白黒印画紙は光源の色に染まりません。色温度が低い光ではコントラストが柔らかく、高い光では強くなります。", "흑백 인화지는 광원 색에 물들지 않습니다. 색온도가 낮은 빛은 대비가 부드럽고 높은 빛은 대비가 강합니다."],
  "效果計算": ["Effect calculation", "効果の計算", "효과 계산"],
  "最新版": ["Latest", "最新版", "최신 버전"],
  "第三版": ["Version 3", "第3版", "버전 3"],
  "第二版": ["Version 2", "第2版", "버전 2"],
  "第一版": ["Version 1", "第1版", "버전 1"],
  "更新後各項數值不變，但會採用修正過的 RAW 亮部顏色與底片白色；越早編輯的照片變化越大，可以按「上一步」還原。選取多張照片時會一起更新。": ["Every setting keeps its value, but the corrected RAW highlight color and film whites are applied. The older the edit, the larger the change; use Undo to go back. All selected photos are updated together.", "各設定の数値は変わりませんが、修正した RAW のハイライトの色とフィルムの白が使われます。古い編集ほど変化が大きくなります。「元に戻す」で戻せます。複数の写真を選んでいるときはまとめて更新します。", "설정값은 그대로이며 수정된 RAW 하이라이트 색과 필름 흰색이 적용됩니다. 오래전에 편집한 사진일수록 변화가 크며 ‘실행 취소’로 되돌릴 수 있습니다. 여러 사진을 선택하면 함께 업데이트됩니다."],
  "這張照片使用較早的計算": ["This photo uses an earlier calculation", "この写真は以前の計算を使用", "이전 계산을 사용하는 사진"],
  "更新計算": ["Update calculation", "計算を更新", "계산 업데이트"],
  "舊版": ["Legacy", "旧版", "이전 버전"],
  "最新版讓感光層的顯影差異只作用在底片，風格強度低於 100 時白色不再偏色（Gold 200 原本偏藍）。第三版讓滑桿從頭到尾都有作用：分區顆粒疊加在整體顆粒上，高光補償平均增加，電影拷貝片改用自己的褪色速率，正片負沖改為實拍對照量得的高反差與偏色。第二版重做曝光、亮度、對比、HDR、鮮豔度與飽和度：提高曝光時天空與皮膚不再整片變白，亮度與對比不再吃掉暗部，亮部能壓回層次而不發灰，HDR 不再泛白，鮮豔度會保護膚色；磨皮只柔化膚質、保留五官，預覽與輸出一致；底片的膚色依實測皮膚光譜校正，不再偏黃。第一版讓顯影、藥水、顆粒、白平衡、降噪、暗角與磨皮等調整真正有作用，也不再跟著風格強度打折。早先儲存的照片停在原本的版本，外觀不變；切換後可能需要重新微調。": ["Latest applies the developer’s per-layer color shift to the film only, so whites no longer pick up a tint when Style Strength is below 100 (Gold 200 used to turn blue). Version 3 makes sliders act along their whole range: zone grain adds to the overall grain, highlight compensation rises evenly, motion-picture print film fades at its own rates, and Cross Process uses the high contrast and color cast measured from side-by-side photos. Version 2 reworked exposure, brightness, contrast, HDR, vibrance and saturation: raising exposure no longer turns skies and skin solid white, brightness and contrast no longer swallow the shadows, highlights can be pulled back without turning gray, HDR no longer looks hazy, and vibrance protects skin tones; skin smoothing softens texture while keeping facial features, with matching preview and export; and film skin tones follow measured skin spectra instead of leaning yellow. Version 1 made development, developer, grain, white balance, noise reduction, vignette and skin smoothing really work and no longer reduced them by Style Strength. Photos saved earlier stay on their original version with an unchanged look; after switching you may need to fine-tune again.", "最新版では、感光層ごとの現像の差がフィルムにだけ働き、スタイル強度が 100 未満でも白に色が付きません（Gold 200 は以前、青く寄っていました）。第3版ではスライダーが端から端まで効きます。領域別の粒子は全体の粒子に加算され、ハイライト補償は均等に強まり、映画用ポジフィルムは専用の速度で退色し、クロスプロセスは比較撮影から測った高コントラストと色偏りになります。第2版では露出、明るさ、コントラスト、HDR、自然な彩度、彩度を作り直しました。露出を上げても空や肌が真っ白に飛ばず、明るさとコントラストで暗部がつぶれず、ハイライトは灰色にならずに階調を戻せ、HDR は白っぽくならず、自然な彩度は肌色を保護します。肌補正は肌の質感だけをやわらげて目鼻立ちを残し、プレビューと書き出しで同じ結果になります。フィルムの肌色は実測した肌の分光反射率に合わせて補正し、黄色く寄らなくなりました。第1版では、現像、現像液、粒子、ホワイトバランス、ノイズ除去、周辺光量、肌補正などがはっきり効くようになり、スタイル強度による減衰もなくなりました。以前に保存した写真は元の版のまま見た目が変わりません。切り替えた後は微調整が必要になる場合があります。", "최신 버전은 감광층별 현상 차이를 필름에만 적용해, 스타일 강도가 100보다 낮아도 흰색에 색이 끼지 않습니다(Gold 200은 이전에 파랗게 치우쳤습니다). 버전 3에서는 슬라이더가 처음부터 끝까지 작용합니다. 영역별 입자는 전체 입자에 더해지고, 하이라이트 보정은 고르게 강해지며, 영화 상영용 필름은 고유한 속도로 퇴색하며, 크로스 프로세스는 비교 촬영에서 측정한 높은 대비와 색 치우침을 사용합니다. 버전 2는 노출, 밝기, 대비, HDR, 생동감, 채도를 새로 만들었습니다. 노출을 올려도 하늘과 피부가 하얗게 날아가지 않고, 밝기와 대비가 어두운 영역을 뭉개지 않으며, 밝은 영역은 회색으로 변하지 않고 계조를 되살릴 수 있고, HDR은 뿌옇게 되지 않으며, 생동감은 피부색을 보호합니다. 피부 보정은 이목구비를 유지하면서 피부 결만 부드럽게 하고 미리보기와 내보내기 결과가 같으며, 필름의 피부색은 실측한 피부 분광 반사율에 맞춰 보정해 더 이상 노랗게 치우치지 않습니다. 버전 1은 현상, 현상액, 입자, 화이트 밸런스, 노이즈 제거, 비네트, 피부 보정이 실제로 작용하게 했고 스타일 강도에 따라 약해지지 않게 했습니다. 이전에 저장한 사진은 원래 버전을 유지하며 모습이 바뀌지 않습니다. 버전을 바꾼 뒤에는 다시 미세 조정해야 할 수 있습니다."],
  "此處偏色較重，色溫與色偏已調到上限，仍無法完全變成中性灰。": ["This area has a strong color cast. Temperature and tint are at their limits and it still cannot become fully neutral gray.", "この部分は色かぶりが強く、色温度と色かぶり補正を上限まで調整しても完全なニュートラルグレーにはなりません。", "이 부분은 색 치우침이 심해 색온도와 색조를 한계까지 조정해도 완전한 중성 회색이 되지 않습니다."],
  "三個感光層各自獨立的顆粒比例；0 為單色顆粒，100 為各層完全獨立，彩色斑點最明顯。需啟用顆粒。": ["How independent the grain in the three color layers is: 0 gives neutral grain, 100 fully independent layers with the most visible color specks. Requires grain.", "3つの感光層の粒子がどれだけ独立しているか。0 は無彩色の粒子、100 は各層が完全に独立し、色の斑点が最も目立ちます。粒子を有効にする必要があります。", "세 감광층 입자가 서로 독립된 정도입니다. 0은 무채색 입자, 100은 각 층이 완전히 독립되어 색 반점이 가장 뚜렷합니다. 입자를 켜야 합니다."],
  "色彩修訂": ["Color revision", "色の改訂", "색상 수정"],
  "新選用時採用重新調整過的灰階偏色與掃描彩度：掃描的彩度與同款底片印成相片的結果較一致，中性灰也不再明顯偏黃。0 為修訂前的樣貌，早先儲存的照片維持不變。": ["Newly chosen films use retuned gray balance and scan saturation: scans match prints from the same film more closely, and neutral grays no longer lean clearly yellow. 0 is the look before the revision. Photos saved earlier stay as they were.", "新しく選んだフィルムには、調整し直したグレーバランスとスキャン彩度を使います。スキャンの彩度が同じフィルムのプリントに近づき、ニュートラルグレーがはっきり黄色に寄ることもなくなります。0 は改訂前の見た目です。以前に保存した写真は変わりません。", "새로 선택한 필름에는 다시 조정한 회색 균형과 스캔 채도를 사용합니다. 스캔 채도가 같은 필름의 인화 결과에 더 가까워지고, 중성 회색이 뚜렷하게 노란색으로 치우치지 않습니다. 0은 수정 전 모습입니다. 이전에 저장한 사진은 그대로 유지됩니다."],
  "反差修訂": ["Contrast revision", "コントラストの改訂", "대비 수정"],
  "新選用時採用重新調整過的掃描反差：與同一張負片印在相紙上的反差一致。0 為修訂前的樣貌，早先儲存的照片維持不變。": ["Newly chosen films use a retuned scan contrast that matches the same negative printed on paper. 0 is the look before the revision. Photos saved earlier stay as they were.", "新しく選んだフィルムには、調整し直したスキャンのコントラストを使います。同じネガを印画紙に焼いたときのコントラストに一致します。0は改訂前の仕上がりです。以前に保存した写真は変わりません。", "새로 선택한 필름에는 다시 조정한 스캔 대비를 사용하며, 같은 네거티브를 인화지에 인화했을 때의 대비와 일치합니다. 0은 수정 전의 모습이며, 이전에 저장한 사진은 그대로 유지됩니다."],
  "拍攝曝光": ["Shooting exposure", "撮影時の露出", "촬영 노출"],
  "拍攝時多曝（正）或少曝（負）幾級，沖印時再把中灰調回原位，因此不是單純變亮或變暗。多曝時暗部打開、亮部較早變淡，彩色底片顆粒變細、黑白底片變粗；少曝時暗部灰濁、細節消失，彩色底片顆粒變粗。能承受多少依底片而定：Portra 400 多曝 4 級仍然正常，Phoenix 200 多曝 1 級亮部就失去層次；底片飽和後，成品會偏亮、淡薄。暗部的灰濁程度依 Portra 400 的實際掃描校正。幻燈片、即影即有與歷史製程沒有沖印補償這一步，不適用。": ["Over- (positive) or underexpose (negative) by this many stops when shooting; the lab then brings middle gray back, so this is not plain brightening or darkening. Overexposure opens the shadows and lets highlights fade earlier, with finer grain on color film and coarser grain on black-and-white. Underexposure leaves muddy gray shadows without detail and coarser grain on color film. How much a film can take differs: Portra 400 still looks normal four stops over, while Phoenix 200 loses highlight detail at one. Once the film is saturated, the print turns out bright and washed out. The muddiness of the shadows is calibrated against real Portra 400 scans. Not available for slide, instant or historical processes, which have no print correction step.", "撮影時に露出オーバー（プラス）またはアンダー（マイナス）にする段数です。プリント時に中間グレーを元に戻すため、写真全体が明るく、または暗くなるわけではありません。オーバーではシャドウが開いてハイライトが早めに淡くなり、カラーでは粒状が細かく、白黒では粗くなります。アンダーではシャドウが灰色に濁って情報が失われ、カラーの粒状が粗くなります。許容範囲はフィルムによって異なり、Portra 400 は 4 段オーバーでも正常ですが、Phoenix 200 は 1 段でハイライトの階調が失われます。フィルムが飽和すると、仕上がりは明るく淡くなります。シャドウの濁りは Portra 400 の実際のスキャンに合わせて調整しています。プリント補正の工程がないスライド、インスタント、歴史的技法では使えません。", "촬영할 때 노출을 과다(양수) 또는 부족(음수)으로 준 스톱 수입니다. 인화할 때 중간 회색을 원래대로 맞추므로 사진 전체가 밝아지거나 어두워지지는 않습니다. 과다 노출에서는 암부가 열리고 하이라이트가 일찍 옅어지며, 컬러 필름은 입자가 고와지고 흑백 필름은 거칠어집니다. 노출 부족에서는 암부가 회색으로 탁해져 디테일이 사라지고 컬러 필름의 입자가 거칠어집니다. 허용 범위는 필름마다 달라 Portra 400은 4스톱 과다에서도 정상이지만 Phoenix 200은 1스톱에서 하이라이트 계조가 사라집니다. 필름이 포화되면 결과물이 밝고 옅어집니다. 암부의 탁한 정도는 실제 Portra 400 스캔에 맞췄습니다. 인화 보정 단계가 없는 슬라이드, 즉석 필름, 역사적 공정에는 사용할 수 없습니다."],
  "拍攝光線": ["Taking light", "撮影光", "촬영 광원"],
  "底片依日光或鎢絲燈配色；光線不符又沒加濾鏡時會偏色，而且暗部與亮部偏得不一樣。正值偏暖，如日光底片拍鎢絲燈；負值偏藍，如燈光底片拍日光；±100 相當於日光與鎢絲燈互換。依各底片的感光光譜計算，與白平衡不同。黑白與色層特殊的底片不適用。": ["Film is balanced for daylight or tungsten light. When the light does not match and no filter is used, the photo takes on a cast that differs between shadows and highlights. Positive is warmer, like daylight film under tungsten light; negative is bluer, like tungsten film in daylight; ±100 swaps daylight and tungsten. Computed from each film's spectral sensitivity, unlike white balance. Not available for black-and-white films or films with remapped color layers.", "フィルムは日光またはタングステン光に合わせて作られています。光が合わず、フィルターも使わないと色かぶりが生じ、シャドウとハイライトで程度が異なります。正の値は暖色（デイライトフィルムでタングステン光を撮影）、負の値は青（タングステンフィルムで日中を撮影）で、±100 は日光とタングステン光の入れ替えに相当します。各フィルムの分光感度から計算し、ホワイトバランスとは異なります。白黒と特殊な色層のフィルムでは使えません。", "필름은 주광 또는 텅스텐광에 맞춰 만들어집니다. 광원이 맞지 않고 필터도 쓰지 않으면 색이 치우치며, 어두운 부분과 밝은 부분의 정도가 다릅니다. 양수는 따뜻한 색(주광 필름으로 텅스텐광 촬영), 음수는 푸른색(텅스텐 필름으로 주간 촬영)이며, ±100은 주광과 텅스텐광을 맞바꾼 것에 해당합니다. 각 필름의 분광 감도로 계산하며 화이트밸런스와는 다릅니다. 흑백 및 특수 색층 필름에는 적용되지 않습니다."],
  "燈光幻燈・柔階分色清楚": ["Studio-light slide · Soft tones, clear color", "タングステン用スライド・柔らかな階調と明快な色", "텅스텐 슬라이드 · 부드러운 계조와 또렷한 색"],
  "依原廠資料重建的攝影棚燈光幻燈片；反差柔和、亮部過渡慢，紅綠藍分得清楚，長時間曝光也很穩定。以白平衡正確的照片為準；把「拍攝光線」調成負值，就是在日光下不加濾鏡的偏藍效果。": ["A studio tungsten slide film rebuilt from factory data: gentle contrast, slowly rolling highlights, clearly separated reds, greens and blues, and stable long exposures. It expects a correctly white-balanced photo; a negative Taking Light gives the blue cast of using it in daylight without a filter.", "メーカー資料から再現したスタジオ照明用スライドフィルム。穏やかなコントラスト、ゆるやかなハイライト、はっきり分かれる赤・緑・青が特徴で、長時間露光でも安定します。ホワイトバランスが合った写真を前提とし、「撮影光」を負の値にするとフィルターなしで日中に撮影した青みになります。", "제조사 자료로 재현한 스튜디오 조명용 슬라이드 필름입니다. 부드러운 대비와 완만한 하이라이트, 뚜렷하게 나뉘는 빨강·초록·파랑이 특징이며 장시간 노출에도 안정적입니다. 화이트밸런스가 맞은 사진을 기준으로 하며, “촬영 광원”을 음수로 하면 필터 없이 주간에 촬영한 푸른빛이 됩니다."],
  "七〇年代電影・金橙濃郁": ["1970s cinema · Golden, dense color", "70年代映画・金色がかった濃い色", "70년대 영화 · 금빛의 짙은 색"],
  "依原廠資料重建的鎢光電影負片，1970 到 80 年代電影的主力；橙黃偏金、藍天略帶紫、青色轉藍，綠葉濃，反差紮實。": ["A tungsten-balanced motion-picture negative rebuilt from factory data, the workhorse of 1970s and 80s cinema: oranges and yellows turn golden, blue skies lean slightly violet, cyans shift to blue, foliage is dense and contrast is firm.", "メーカー資料から再現したタングステン用映画ネガフィルム。1970～80年代の映画で主力だった一本です。橙と黄は金色寄り、青空はわずかに紫、シアンは青に寄り、緑は濃く、コントラストはしっかりしています。", "제조사 자료로 재현한 텅스텐용 영화 네거티브 필름으로, 1970~80년대 영화의 주력이었습니다. 주황과 노랑은 금빛, 파란 하늘은 살짝 보랏빛, 시안은 파랑 쪽으로 기울고, 초록은 짙으며 대비가 단단합니다."],
  "九〇年代電影・乾淨均衡": ["1990s cinema · Clean, balanced color", "90年代映画・澄んだ均整のとれた色", "90년대 영화 · 깨끗하고 균형 잡힌 색"],
  "依原廠資料重建的 1990 年代鎢光電影負片 5248；顆粒細、邊緣銳利，各色均衡、膚色偏暖，亮部比 VISION3 早收。": ["The 1990s tungsten-balanced motion-picture negative 5248 rebuilt from factory data: fine grain, crisp edges, balanced color with slightly warm skin, and highlights that roll off earlier than VISION3.", "メーカー資料から再現した1990年代のタングステン用映画ネガフィルム 5248。細かい粒子と鋭い輪郭、均整のとれた色とやや暖かい肌が特徴で、ハイライトは VISION3 より早く収まります。", "제조사 자료로 재현한 1990년대 텅스텐용 영화 네거티브 필름 5248입니다. 고운 입자와 날카로운 윤곽, 균형 잡힌 색과 살짝 따뜻한 피부가 특징이며 하이라이트는 VISION3보다 일찍 눌립니다."],
  "極豔反轉・灰階中性": ["Ultra-vivid slide · Neutral grays", "超鮮烈リバーサル・グレーは中立", "초고채도 슬라이드 · 중립적인 회색"],
  "依原廠資料重建的高彩度幻燈片；階調接近 E100，紅、綠、藍卻濃得多，綠葉尤其鮮翠，灰階仍維持中性。": ["A high-saturation slide film rebuilt from factory data: tones close to E100 but far denser reds, greens and blues, with especially vivid foliage, while grays stay neutral.", "メーカー資料から再現した高彩度スライドフィルム。階調は E100 に近いものの、赤・緑・青ははるかに濃く、とくに緑の葉が鮮やかで、グレーは中立を保ちます。", "제조사 자료로 재현한 고채도 슬라이드 필름입니다. 계조는 E100에 가깝지만 빨강·초록·파랑이 훨씬 진하고 특히 초록 잎이 선명하며, 회색은 중립을 유지합니다."],
  "彩色沖洗黑白・柔順細緻": ["C-41 black and white · Smooth, fine", "カラー現像の白黒・滑らかで繊細", "컬러 현상 흑백 · 매끄럽고 섬세함"],
  "依原廠資料重建的黑白片，以彩色負片的 C-41 藥水沖洗，影像是染料而不是銀粒；亮部細滑、層次平順，紅色與膚色比一般黑白片亮，藍天較沉。": ["A black-and-white film rebuilt from factory data and processed in color-negative C-41 chemistry, so the image is dye instead of silver: smooth highlights, even gradation, brighter reds and skin than most black-and-white films, and deeper blue skies.", "メーカー資料から再現した、カラーネガ用のC-41処理で現像する白黒フィルム。画像は銀ではなく色素でできており、ハイライトは滑らか、階調はなだらかで、赤と肌は一般的な白黒フィルムより明るく、青空は落ち着いて写ります。", "제조사 자료로 재현한 흑백 필름으로, 컬러 네거티브용 C-41 약품으로 현상하여 이미지가 은이 아닌 염료로 이루어집니다. 하이라이트가 매끄럽고 계조가 고르며, 빨강과 피부는 일반 흑백 필름보다 밝고 파란 하늘은 차분하게 표현됩니다."],
  "高感夜拍・粗粒硬朗": ["High speed for night · Coarse, firm", "高感度の夜景・粗粒で硬調", "고감도 야간 촬영 · 굵고 단단함"],
  "新聞高感・濃黑硬調": ["Fast press film · Deep blacks, hard midtones", "報道用高感度・深い黒と硬調", "보도용 고감도 · 짙은 검정과 강한 대비"],
  "依原廠資料重建的高感度黑白片，以感光度 1600、D-76 沖洗 7½ 分鐘為準；中間調反差強、暗部濃黑，亮部轉緩而保留層次，適合舞台、夜間與新聞題材。": ["A fast black-and-white film rebuilt from published data, exposed at EI 1600 and developed 7½ minutes in D-76: hard midtones and deep blacks, with highlights that ease off and keep their detail. Suited to stage, night and press subjects.", "公表資料から再構成した高感度の白黒フィルム。感度1600、D-76で7分半の現像を基準にしています。中間調は硬く、影は深い黒に沈み、ハイライトは緩やかに抑えられて階調が残ります。舞台、夜景、報道に向きます。", "공개 자료로 재구성한 고감도 흑백 필름으로, 감도 1600과 D-76 7분 30초 현상을 기준으로 합니다. 중간톤 대비가 강하고 암부는 짙은 검정으로 가라앉으며, 하이라이트는 완만해져 계조가 남습니다. 무대, 야간, 보도 사진에 어울립니다."],
  "極高反差・只剩黑與白": ["Extreme-contrast lith · Only black and white", "超硬調リス・黒と白だけの世界", "초고대비 리스 · 검정과 흰색만"],
  "依原廠資料重建的製版用正色片，以 D-11 顯影為準；中間調只剩約兩級，亮的全白、暗的全黑，紅色與膚色偏暗。適合剪影、線條、建築與版畫般的畫面，黑白的分界由曝光決定。": ["A graphic-arts orthochromatic film rebuilt from published data, developed in D-11. Only about two stops of midtones survive: anything brighter goes white, anything darker goes black, and reds and skin turn dark. Suited to silhouettes, line work, architecture and print-like images; exposure sets where black meets white.", "公表資料から再構成した製版用のオルソフィルム。D-11現像を基準にしています。中間調は約2段分しか残らず、明るい部分は白、暗い部分は黒に振り切れ、赤や肌は暗く写ります。シルエット、線画、建築、版画のような表現に向き、白と黒の境目は露出で決まります。", "공개 자료로 재구성한 제판용 오르토 필름으로, D-11 현상을 기준으로 합니다. 중간톤은 약 2스톱만 남아 밝은 곳은 흰색, 어두운 곳은 검정이 되며 빨강과 피부는 어둡게 나옵니다. 실루엣, 선, 건축, 판화 같은 화면에 어울리고 흑백의 경계는 노출로 정합니다."],
  "只感藍光・老照片影調": ["Blue-sensitive · Early-photograph tones", "青だけに感光・古い写真の調子", "청색광만 감광 · 옛 사진의 톤"],
  "依原廠資料重建的盲色片，只對藍光與紫外線感光；藍天與陰影偏亮，紅、黃、綠與膚色偏暗，層次像早期的黑白照片，但影調中性、細節清楚。": ["A blue-sensitive film rebuilt from published data. It sees only blue light and ultraviolet: skies and shade turn pale while reds, yellows, greens and skin turn dark. The tones recall early photographs, but stay neutral and finely detailed.", "公表資料から再構成したレギュラー（青感光）フィルム。青と紫外線にしか感光せず、青空や日陰は明るく、赤・黄・緑と肌は暗く写ります。初期の写真のような調子ですが、色調は中性で細部は明瞭です。", "공개 자료로 재구성한 청감성 필름입니다. 파란빛과 자외선에만 감광해 하늘과 그늘은 밝고 빨강, 노랑, 초록, 피부는 어둡게 나옵니다. 초기 사진 같은 계조이면서도 색조는 중성이고 세부가 또렷합니다."],
  "紅藍互換・金橙天空": ["Red and blue swapped · Golden skies", "赤と青を入れ替え・金色の空", "빨강과 파랑 반전 · 금빛 하늘"],
  "紅色與藍色互換的變色負片：天空轉為金橙，紅、橙與膚色轉為藍綠，綠葉成為祖母綠，灰色只帶一點黃綠。原廠沒有公布感光資料，依官方描述與公開實拍校準。": ["A colour-shifting negative that swaps red and blue: skies turn golden orange, reds, oranges and skin turn teal, foliage becomes emerald, and greys pick up only a hint of green-yellow. No sensitivity data has been published; it is matched to the maker’s description and to published photographs.", "赤と青が入れ替わるカラーシフトネガ。空は金色がかったオレンジに、赤・オレンジ・肌は青緑に、葉はエメラルドに変わり、グレーはわずかに黄緑を帯びます。感色性の公表資料はなく、メーカーの説明と公開作例に合わせて調整しています。", "빨강과 파랑이 뒤바뀌는 색 변환 네거티브입니다. 하늘은 금빛 주황으로, 빨강과 주황과 피부는 청록으로, 잎은 에메랄드로 바뀌며 회색은 연한 황록빛만 띱니다. 공개된 감광 자료가 없어 제조사 설명과 공개된 실제 사진에 맞춰 조정했습니다."],
  "灰調都會・獨留紅色": ["Muted city tones · Reds remain", "くすんだ都会の色・赤だけが残る", "가라앉은 도시 색 · 빨강만 남는다"],
  "刻意降低彩度的負片：天空、水面與綠葉偏灰，只有紅色與橙色保留下來，反差強、暗部深沉。原廠沒有公布感光資料，依官方描述與公開實拍校準。": ["A negative that deliberately mutes colour: skies, water and foliage turn greyish while reds and oranges hold on, with strong contrast and deep shadows. No sensitivity data has been published; it is matched to the maker’s description and to published photographs.", "意図的に彩度を抑えたネガ。空・水面・葉は灰色がかり、赤とオレンジだけが残ります。コントラストは強く、影は深く沈みます。感色性の公表資料はなく、メーカーの説明と公開作例に合わせて調整しています。", "일부러 채도를 낮춘 네거티브입니다. 하늘, 수면, 잎은 회색을 띠고 빨강과 주황만 남으며, 대비가 강하고 암부가 깊습니다. 공개된 감광 자료가 없어 제조사 설명과 공개된 실제 사진에 맞춰 조정했습니다."],
  "藍紅互換・粉橙天空": ["Blue and red switched · Peach skies", "青と赤を交換・桃色の空", "파랑과 빨강 교환 · 복숭앗빛 하늘"],
  "紅光與藍光互換的變色負片：藍天轉為粉橙，紅色與膚色轉為藍色與青色，黃色轉青，綠葉偏藍綠；亮部帶粉紅、暗部帶青。感色依 HARMAN 公布的光譜圖重建，影調依公開實拍校準。": ["A colour-shifting negative that records red as blue and blue as red: blue skies turn peach-orange, reds and skin turn blue and cyan, yellow becomes cyan and foliage leans teal, with pinkish highlights and teal shadows. Colour response is rebuilt from HARMAN’s published spectrogram; tones are matched to published photographs.", "赤と青の光を入れ替えて記録するカラーシフトネガ。青空は桃色がかったオレンジに、赤や肌は青やシアンに、黄色はシアンに、葉は青緑に変わり、明部はピンク、暗部は青緑を帯びます。感色性はHARMAN公表の分光図から再構成し、階調は公開作例に合わせています。", "빨간빛과 파란빛을 서로 바꿔 기록하는 색 변환 네거티브입니다. 파란 하늘은 복숭앗빛 주황으로, 빨강과 피부는 파랑과 청록으로, 노랑은 청록으로 바뀌고 잎은 청록을 띱니다. 밝은 부분은 분홍, 어두운 부분은 청록 기운이 돕니다. 감색성은 HARMAN이 공개한 분광 도표로 재구성하고 계조는 공개된 실제 사진에 맞췄습니다."],
  "依原廠資料重建的高感度平板顆粒黑白片，以感光度 3200、T-MAX 顯影 12 分鐘為準；顆粒粗而分明，中間調反差高，暗部較早沉入黑色，適合夜景與室內。": ["A high-speed tabular-grain black-and-white film rebuilt from factory data, exposed at EI 3200 and developed 12 minutes in T-MAX developer: distinct coarse grain, high midtone contrast and shadows that fall to black early. Suited to night scenes and interiors.", "メーカー資料から再現した高感度の平板粒子白黒フィルム。感度3200、T-MAX現像液で12分を基準にしています。粒子は粗くはっきりし、中間調のコントラストが高く、シャドウは早めに黒へ沈みます。夜景や室内に向きます。", "제조사 자료로 재현한 고감도 평판 입자 흑백 필름으로, 감도 3200과 T-MAX 현상액 12분을 기준으로 합니다. 입자가 굵고 뚜렷하며 중간톤 대비가 높고 어두운 부분은 일찍 검게 가라앉습니다. 야경과 실내에 어울립니다."],
  "高感幻燈・粗粒強反差": ["High-speed slide · Coarse, contrasty", "高感度リバーサル・粗粒で高コントラスト", "고감도 슬라이드 · 굵은 입자, 강한 대비"],
  "依原廠資料重建的高感度幻燈片，以感光度 1600、增感兩級沖洗為準；顆粒粗大分明，反差強、寬容度窄，亮部較快變白，染料與 E100 相同，適合舞台、夜景與復古的粗粒彩色。": ["A high-speed slide film rebuilt from factory data, exposed at EI 1600 with a two-stop push: large, distinct grain, strong contrast, narrow latitude and highlights that reach white quickly, with the same dyes as E100. Suited to stage, night scenes and grainy vintage color.", "メーカー資料から再現した高感度リバーサルフィルム。感度1600、2段増感現像を基準にしています。粒子は大きくはっきりし、コントラストが高く寛容度は狭く、ハイライトは早めに白くなります。色素は E100 と同じです。舞台や夜景、粗粒のレトロなカラーに向きます。", "제조사 자료로 재현한 고감도 슬라이드 필름으로, 감도 1600과 2스톱 증감 현상을 기준으로 합니다. 입자가 크고 뚜렷하며 대비가 강하고 관용도가 좁아 밝은 부분이 빨리 희어집니다. 염료는 E100과 같습니다. 무대, 야경, 거친 입자의 복고풍 컬러에 어울립니다."],
  "黑白撕拉片・明快強反差": ["B&W peel-apart · Bright, contrasty", "白黒ピールアパート・明快で高コントラスト", "흑백 필오프 · 밝고 강한 대비"],
  "依原廠曲線重建的 ISO 3000 黑白撕拉片，沖出來就是正片；影調短而明快，亮部很快變白，黑色停在深灰，線條柔和。拍攝時的氣溫會改變明暗。": ["An ISO 3000 black-and-white peel-apart instant film rebuilt from the published curve; the print is the positive itself. The tonal range is short and bright, highlights reach white quickly, blacks stop at dark gray and detail is soft. The temperature while shooting changes the density.", "公表された特性曲線から再現した ISO 3000 の白黒ピールアパートフィルム。現像するとそのままポジになります。階調は短く明快で、ハイライトは早く白くなり、黒は濃いグレーで止まり、輪郭は柔らかめです。撮影時の気温で濃さが変わります。", "공개된 특성 곡선으로 재현한 ISO 3000 흑백 필오프 즉석 필름으로, 현상하면 바로 양화가 됩니다. 계조가 짧고 밝으며 밝은 부분은 빨리 희어지고 검정은 짙은 회색에서 멈추며 윤곽은 부드럽습니다. 촬영할 때의 기온에 따라 밝기가 달라집니다."],
  "黑白撕拉片・綿長細膩影調": ["B&W peel-apart · Long, smooth tones", "白黒ピールアパート・長く滑らかな階調", "흑백 필오프 · 길고 매끄러운 계조"],
  "依原廠曲線重建的 ISO 50 大型黑白撕拉片，取它的相片（正片）；影調綿長、過渡柔順，暗部留有層次，紅色偏暗，顆粒幾乎看不見。": ["An ISO 50 large-format black-and-white peel-apart film rebuilt from the published curve of its print (positive): a long, smoothly graded tonal scale with open shadows, darker reds and almost invisible grain.", "公表された特性曲線から再現した ISO 50 の大判白黒ピールアパートフィルム。プリント（ポジ）側を採用しています。階調は長く滑らかで、シャドウの階調が残り、赤は暗めに写り、粒子はほとんど見えません。", "공개된 특성 곡선으로 재현한 ISO 50 대형 흑백 필오프 필름으로, 사진(양화) 쪽을 사용했습니다. 계조가 길고 부드럽게 이어지며 어두운 부분의 층이 남고, 빨강은 어둡게 나오며 입자는 거의 보이지 않습니다."],
  "夜間紀錄・粗獷顆粒": ["Night surveillance · Raw, gritty grain", "夜間記録・荒々しい粒子", "야간 기록 · 거친 입자"],
  "依原廠曲線與濾鏡倍數重建的高感度紀錄用黑白片，以感光度 3200、DK-50 沖洗 8 分鐘為準；顆粒粗獷、反差強、線條柔，對紅色特別敏感，燈光與膚色偏亮、藍色偏暗，帶有監視與新聞照片的氣氛。": ["A high-speed black-and-white recording film rebuilt from the published curves and filter factors, exposed at EI 3200 and developed for 8 minutes in DK-50: raw grain, strong contrast, soft detail and strong red sensitivity that lightens lamps and skin and darkens blue, with the mood of surveillance and press photographs.", "公表された特性曲線とフィルター係数から再現した高感度記録用白黒フィルム。感度3200、DK-50 で8分の現像を基準にしています。粒子は荒くコントラストが高く、輪郭は柔らかめ。赤に強く感じるため灯りや肌は明るく、青は暗く写り、監視写真や報道写真のような雰囲気になります。", "공개된 특성 곡선과 필터 계수로 재현한 고감도 기록용 흑백 필름으로, 감도 3200과 DK-50 8분 현상을 기준으로 합니다. 입자가 거칠고 대비가 강하며 윤곽은 부드럽고, 빨강에 민감해 조명과 피부는 밝고 파랑은 어둡게 나와, 감시 사진이나 보도 사진 같은 분위기를 냅니다."],
  "紅外線底片・細膩俐落的白葉黑天": ["Infrared film · Fine grain, white leaves, black skies", "赤外線フィルム・微粒子の白い葉と黒い空", "적외선 필름 · 고운 입자의 흰 잎과 검은 하늘"],
  "依原廠資料重建的 750 nm 紅外線黑白片，加紅濾鏡拍攝；綠葉雪白、藍天與水面沉黑，反差強，顆粒細、輪廓俐落，沒有 HIE 那樣的光暈。": ["A 750 nm infrared black-and-white film rebuilt from factory data and shot through a red filter: snow-white foliage, black skies and water, strong contrast, fine grain and crisp edges, without the glow of HIE.", "メーカー資料から再現した 750 nm の赤外線白黒フィルムで、赤フィルターを使って撮影します。葉は雪のように白く、青空や水面は黒く沈み、コントラストは高め。粒子は細かく輪郭は鮮明で、HIE のような光のにじみはありません。", "제조사 자료로 재현한 750 nm 적외선 흑백 필름으로, 빨강 필터를 끼워 촬영합니다. 잎은 눈처럼 희고 푸른 하늘과 수면은 검게 가라앉으며 대비가 강합니다. 입자가 곱고 윤곽이 또렷하며 HIE 같은 빛 번짐은 없습니다."],
  "即影即有・藍暗部黃綠亮部": ["Instant print · Blue shadows, yellow-green highlights", "インスタント・青い影と黄緑のハイライト", "즉석 필름 · 푸른 암부와 황록색 하이라이트"],
  "依原廠分層曲線與實測染料重建的 600 系列即影即有；反差強，暗部偏藍、亮部偏黃綠，黑色比 Spectra 深，亮部很快全白，細節柔軟。": ["The 600-series integral instant print rebuilt from published layer curves and measured dyes: strong contrast, blue shadows, yellow-green highlights, deeper blacks than Spectra, highlights that reach white quickly and soft detail.", "公表された層別の特性曲線と実測した染料から再現した600シリーズのインスタント写真。コントラストは高く、暗部は青み、ハイライトは黄緑みを帯びます。黒は Spectra より深く、明部はすぐに白く飛び、細部は柔らかめです。", "공개된 층별 특성 곡선과 실측 염료로 재현한 600 시리즈 즉석 사진입니다. 대비가 강하고 암부는 푸르며 하이라이트는 황록색을 띱니다. 검정은 Spectra보다 깊고 밝은 부분은 금세 하얗게 되며 세부는 부드럽습니다."],
  "超微粒・紅敏細膩": ["Ultra-fine grain · Red-sensitive, smooth", "超微粒子・赤に高感度、なめらか", "초미립자 · 적색 감도, 매끄러움"],
  "依原廠資料重建的超微粒黑白片；顆粒幾乎看不見、線條極銳利，紅色與膚色偏亮、藍色偏沉，層次平順。": ["An ultra-fine-grain black-and-white film rebuilt from published data. Grain is almost invisible and lines are extremely crisp. Reds and skin render lighter, blues darker, with smooth tones.", "公表資料から再構成した超微粒子の白黒フィルム。粒子はほとんど見えず、線は極めて鋭い。赤と肌は明るめ、青は沈み気味で、階調はなめらか。", "공개된 자료로 재구성한 초미립자 흑백 필름. 입자가 거의 보이지 않고 선이 매우 날카롭습니다. 빨강과 피부는 밝고 파랑은 가라앉으며 계조가 매끄럽습니다."],
  "鈀金相紙・暖棕柔和層次": ["Palladium · Warm brown, gentle tonal scale", "パラジウムプリント・温かな茶色と柔らかな階調", "팔라듐 인화 · 따뜻한 갈색, 부드러운 계조"],
  "依存世原作的影像色與公布的相紙參數重建的鈀金印相；黑白底片接觸印相，暗部是柔和的深棕、亮部暖黃，層次綿長，沒有純黑與純白。": ["A palladium print rebuilt from the image tone of surviving prints and published paper parameters. Contact-printed from a black-and-white negative: soft dark-brown shadows, warm yellowish highlights and a long tonal scale without pure black or white.", "現存する作品の色調と公表された印画紙のパラメーターから再現したパラジウムプリントです。白黒ネガの密着焼きで、暗部は柔らかな濃い茶色、明部は温かな黄色になり、純黒や純白のない長い階調が続きます。", "현존하는 원작의 색조와 공개된 인화지 매개변수로 재현한 팔라듐 인화입니다. 흑백 네거티브를 밀착 인화하여 암부는 부드러운 짙은 갈색, 명부는 따뜻한 노란색이며, 순수한 검정과 흰색 없이 계조가 길게 이어집니다."],
  "蛋白相紙・奶油亮部紅褐暗部": ["Albumen · Creamy highlights, red-brown shadows", "鶏卵紙・クリーム色の明部と赤褐色の暗部", "알부민 인화 · 크림빛 명부, 적갈색 암부"],
  "依存世原作的實測顏色與公布曲線重建的十九世紀蛋白相紙；濕版感藍，藍天偏白、紅色偏暗，亮部奶油黃、暗部紅褐，層次綿長。": ["A nineteenth-century albumen print rebuilt from the measured colors of surviving prints and a published curve. The blue-sensitive wet plate renders skies pale and reds dark. Highlights are creamy yellow, shadows red-brown, and the tonal scale is long.", "現存する作品の実測色と公表された特性曲線から再現した19世紀の鶏卵紙プリントです。青に感光する湿板のため、青空は白っぽく、赤は暗く写ります。明部はクリーム色、暗部は赤褐色で、階調が長く続きます。", "현존하는 원작의 실측 색상과 공개된 특성 곡선으로 재현한 19세기 알부민 인화입니다. 청색에만 감광하는 습판이라 하늘은 희게, 빨강은 어둡게 나타납니다. 명부는 크림빛, 암부는 적갈색이며 계조가 깁니다."],
  "四〇年代歐洲電影・沉穩復古": ["1940s European cinema · Calm, vintage", "1940年代ヨーロッパ映画・落ち着いたレトロ", "1940년대 유럽 영화 · 차분한 복고풍"],
  "依當年的論文重建的 Agfacolor 負片與電影正片；天空偏鋼藍、綠葉轉橄欖、紅色帶磚色，膚色溫暖，整體色彩收斂。": ["Agfacolor negative and cinema print film rebuilt from papers of the period. Skies turn steel blue, foliage olive and reds brick-like, with warm skin and restrained color overall.", "当時の論文から再構成した Agfacolor のネガと映画用ポジ。空はスチールブルー、葉はオリーブ色、赤はレンガ色に寄り、肌は温かく、全体の色は控えめです。", "당시 논문을 바탕으로 재구성한 Agfacolor 네거티브와 영화용 포지티브. 하늘은 강청색, 잎은 올리브색, 빨강은 벽돌색으로 기울고 피부는 따뜻하며 전체 색은 절제됩니다."],
  "藍曬・普魯士藍單色": ["Blueprint · Prussian blue monochrome", "青写真・プルシアンブルー単色", "청사진 · 프러시안 블루 단색"],
  "依實測光譜與公布曲線重建的藍曬；黑白底片接觸印相，暗部是飽滿的普魯士藍，中間調偏淺，亮部回到紙白。": ["A cyanotype rebuilt from measured pigment spectra and published curves. A black-and-white negative is contact-printed: shadows are rich Prussian blue, midtones are light, and highlights return to paper white.", "実測した顔料スペクトルと公表された特性曲線から再構成したサイアノタイプ。白黒ネガを密着焼きし、暗部は豊かなプルシアンブルー、中間調は明るめ、明部は紙の白に戻る。", "실측한 안료 스펙트럼과 공개된 특성 곡선으로 재구성한 시아노타입. 흑백 네거티브를 밀착 인화해 어두운 부분은 진한 프러시안 블루, 중간조는 밝은 편이며 밝은 부분은 종이의 흰색으로 돌아갑니다."],
  "假日負片・暖紅濃綠": ["Everyday negative · Warm red, dense green", "日常ネガ・暖かい赤と濃い緑", "일상 네거티브 · 따뜻한 빨강과 짙은 초록"],
  "AI 模型算不出有效的結果，模型檔案很可能已經損壞。請重新下載這個模型，照片未變更。": ["The AI model produced no usable result; its file is probably damaged. Download the model again. Photo unchanged.", "AI モデルが有効な結果を出せませんでした。ファイルが壊れている可能性があります。モデルを再ダウンロードしてください。写真は変更されていません。", "AI 모델이 유효한 결과를 내지 못했습니다. 파일이 손상되었을 수 있습니다. 모델을 다시 다운로드하세요. 사진은 변경되지 않았습니다."],
  "片幅長邊": ["Film long edge", "フィルム長辺", "필름 긴 변"],
  "以毫米指定曝光片幅長邊；同樣輸出尺寸下，片幅越大，顆粒及光學散射尺度越小。": ["Exposed film long edge in millimeters. Larger formats produce smaller grain and optical scattering at the same output size.", "露光面の長辺を mm で指定。同じ出力寸法では、大きいフォーマットほど粒子と光学散乱が小さくなります。", "노출 필름의 긴 변을 mm로 지정합니다. 같은 출력 크기에서 판형이 클수록 입자와 광학 산란이 작아집니다."],
  "粒徑分布": ["Grain size distribution", "粒径分布", "입자 크기 분포"],
  "增加大小晶體的分布寬度，並校正平均覆蓋面積；需啟用顆粒。": ["Widens crystal sizes while normalizing mean covered area. Requires grain.", "平均被覆面積を補正しながら結晶の粒径分布を広げます。粒子の有効化が必要です。", "평균 피복 면적을 보정하면서 결정 크기 분포를 넓힙니다. 입자 효과가 필요합니다."],
  "乳劑分層": ["Emulsion layering", "乳剤の層構造", "유제 층 구조"],
  "讓暗部由粗晶體、亮部由細晶體構成，平均亮度不變；0 為各階調粒徑相同，需啟用顆粒。": ["Builds shadows from coarse crystals and highlights from fine ones without changing mean brightness. 0 keeps one crystal size for every tone. Requires grain.", "平均の明るさを変えずに、暗部を粗い結晶、明部を細かい結晶で構成します。0 では全階調が同じ粒径です。粒子の有効化が必要です。", "평균 밝기를 바꾸지 않고 어두운 영역은 굵은 결정, 밝은 영역은 고운 결정으로 구성합니다. 0이면 모든 톤의 결정 크기가 같습니다. 입자 효과가 필요합니다."],
  "底片顆粒特性": ["Film grain character", "フィルム粒状の特性", "필름 그레인 특성"],
  "增感／減感沖洗": ["Push/pull processing", "増感・減感現像", "증감/감감 현상"],
  "未偵測到可用後端": ["No available backend detected", "使用できるバックエンドが見つかりません", "사용 가능한 백엔드를 찾지 못했습니다"],
  "正片染色": ["Base tint", "ベースの染色", "베이스 염색"],
  "無染色": ["No tint", "染色なし", "염색 없음"],
  "染色濃度": ["Tint density", "染色の濃度", "염색 농도"],
  "把黑白影像印在預先染色的電影正片上，只影響黑白風格：亮部染成單一顏色，暗部仍是黑色，可與相片調色併用。顏色依 Kodak 1929 年公布的 Sonochrome 主波長、透光率與光譜重建；深色片實際放映會更暗。": ["Prints the black-and-white image on pre-tinted cinema positive film. Black-and-white styles only: highlights take one color while shadows stay black, and it can be combined with photo toning. Colors are rebuilt from the dominant wavelengths, transmissions and spectra Kodak published for Sonochrome in 1929; dark tints look darker when actually projected.", "白黒画像を、あらかじめ染色された映画用ポジフィルムに焼き付けます。白黒スタイル専用です。ハイライトは単色に染まり、シャドウは黒のままで、調色と併用できます。色は Kodak が1929年に公表した Sonochrome の主波長、透過率、分光曲線から再現しています。濃い色は、実際の映写ではさらに暗く見えます。", "흑백 이미지를 미리 염색한 영화용 포지티브 필름에 인화합니다. 흑백 스타일에만 적용되며, 명부는 한 가지 색으로 물들고 암부는 검게 남습니다. 사진 조색과 함께 쓸 수 있습니다. 색은 Kodak이 1929년에 공개한 Sonochrome의 주파장, 투과율, 분광 곡선으로 재현했습니다. 짙은 색은 실제 영사에서 더 어둡게 보입니다."],
  "染料的濃度；100 為原片的顏色，越低越接近無染色的黑白片。": ["Dye density. 100 is the original film color; lower values approach an untinted black-and-white film.", "染料の濃度です。100 は元のフィルムの色で、下げるほど染色のない白黒フィルムに近づきます。", "염료의 농도입니다. 100은 원래 필름의 색이며, 낮출수록 염색하지 않은 흑백 필름에 가까워집니다."],
  "Rose Dorée · 深暖粉": ["Rose Dorée · Deep warm pink", "Rose Dorée · 深みのある暖かいピンク", "Rose Dorée · 짙고 따뜻한 분홍"],
  "Peachblow · 膚粉": ["Peachblow · Flesh pink", "Peachblow · 肌色がかったピンク", "Peachblow · 살구빛 분홍"],
  "Afterglow · 橙": ["Afterglow · Orange", "Afterglow · オレンジ", "Afterglow · 주황"],
  "Firelight · 黃橙": ["Firelight · Yellow-orange", "Firelight · 黄みのオレンジ", "Firelight · 노란 주황"],
  "Candleflame · 橙黃": ["Candleflame · Orange-yellow", "Candleflame · 橙みの黄", "Candleflame · 주황빛 노랑"],
  "Sunshine · 黃": ["Sunshine · Yellow", "Sunshine · 黄", "Sunshine · 노랑"],
  "Verdante · 綠": ["Verdante · Green", "Verdante · 緑", "Verdante · 초록"],
  "Aquagreen · 藍綠": ["Aquagreen · Blue-green", "Aquagreen · 青緑", "Aquagreen · 청록"],
  "Turquoise · 藍": ["Turquoise · Blue", "Turquoise · 青", "Turquoise · 파랑"],
  "Azure · 天藍": ["Azure · Sky blue", "Azure · 空色", "Azure · 하늘색"],
  "Nocturne · 紫藍": ["Nocturne · Violet-blue", "Nocturne · 紫みの青", "Nocturne · 보랏빛 파랑"],
  "Purplehaze · 藍紫": ["Purplehaze · Blue-violet", "Purplehaze · 青紫", "Purplehaze · 청보라"],
  "Fleur de Lis · 偏藍的紫": ["Fleur de Lis · Blue-purple", "Fleur de Lis · 青みの紫", "Fleur de Lis · 푸른 자주"],
  "Amaranth · 紅紫": ["Amaranth · Red-purple", "Amaranth · 赤紫", "Amaranth · 붉은 자주"],
  "Caprice · 冷粉紅": ["Caprice · Cool pink", "Caprice · 冷たいピンク", "Caprice · 차가운 분홍"],
  "Inferno · 洋紅": ["Inferno · Red-magenta", "Inferno · 赤みのマゼンタ", "Inferno · 붉은 마젠타"],
  "重複曝光": ["Double exposure", "多重露光", "다중 노출"],
  "同一格底片曝光兩次：兩張照片的光量在感光之前相加，再一起沖洗。一張的亮部會蓋過另一張，暗部則透出另一張的影像，剪影疊上花草或天空的效果最明顯。第二張只用在目前這張照片，切換底片時會保留。": ["One frame exposed twice: the light of both photos adds up before the film reacts, then they are developed together. Bright areas of one photo cover the other, while its dark areas let the other show through, so a silhouette over plants or sky works best. The second photo belongs to the current photo only and stays when you switch films.", "1コマに2回露光します。2枚の光量をフィルムが感光する前に足し合わせ、一緒に現像します。一方の明部はもう一方を覆い、暗部にはもう一方の像が現れるため、シルエットに草花や空を重ねると効果的です。2枚目は現在の写真だけに使われ、フィルムを切り替えても保持されます。", "한 프레임에 두 번 노출합니다. 두 사진의 빛이 필름이 감광되기 전에 더해진 뒤 함께 현상됩니다. 한 사진의 밝은 부분은 다른 사진을 덮고 어두운 부분에는 다른 사진이 드러나므로, 실루엣에 꽃이나 하늘을 겹치면 효과가 가장 뚜렷합니다. 두 번째 사진은 현재 사진에만 적용되며 필름을 바꿔도 유지됩니다."],
  "選擇第二張照片…": ["Choose Second Photo…", "2枚目の写真を選択…", "두 번째 사진 선택…"],
  "更換照片…": ["Replace Photo…", "写真を変更…", "사진 교체…"],
  "尚未選擇": ["None selected", "未選択", "선택 안 함"],
  "找不到檔案": ["File not found", "ファイルが見つかりません", "파일을 찾을 수 없음"],
  "第二張比例": ["Second photo share", "2枚目の割合", "두 번째 사진 비율"],
  "第二張占總曝光量的比例，兩張合計維持正常曝光。50 為各半；提高後第二張更明顯，原本的照片變淡。": ["Share of the total exposure given to the second photo; the two together keep a normal exposure. 50 splits it evenly; higher values strengthen the second photo and weaken the original.", "総露光量のうち2枚目が占める割合です。2枚の合計は適正露出に保たれます。50で半分ずつ、上げると2枚目が強く、元の写真が薄くなります。", "전체 노출량에서 두 번째 사진이 차지하는 비율이며, 두 장의 합은 적정 노출을 유지합니다. 50은 절반씩이고, 높일수록 두 번째 사진이 강해지고 원래 사진은 옅어집니다."],
  "第二張大小": ["Second photo size", "2枚目の大きさ", "두 번째 사진 크기"],
  "100 為剛好填滿畫面；放大後可用下方的位置選擇要疊上的部分。": ["100 just fills the frame. Enlarge it, then use the positions below to choose which part is overlaid.", "100で画面にちょうど収まります。拡大すると、下の位置で重ねる部分を選べます。", "100은 화면을 꼭 채웁니다. 확대한 뒤 아래 위치로 겹칠 부분을 고를 수 있습니다."],
  "第二張水平位置": ["Second photo horizontal position", "2枚目の水平位置", "두 번째 사진 가로 위치"],
  "第二張垂直位置": ["Second photo vertical position", "2枚目の垂直位置", "두 번째 사진 세로 위치"],
  "正值向右移。第二張在這個方向剛好填滿畫面、沒有多出的部分時無法移動，請先放大。": ["Positive values move it right. If the second photo has nothing to spare in this direction it cannot move; enlarge it first.", "正の値で右へ移動します。この方向に余りがない場合は動かせません。先に拡大してください。", "양수는 오른쪽으로 이동합니다. 이 방향으로 남는 부분이 없으면 움직일 수 없으니 먼저 확대하세요."],
  "正值向上移。第二張在這個方向剛好填滿畫面、沒有多出的部分時無法移動，請先放大。": ["Positive values move it up. If the second photo has nothing to spare in this direction it cannot move; enlarge it first.", "正の値で上へ移動します。この方向に余りがない場合は動かせません。先に拡大してください。", "양수는 위쪽으로 이동합니다. 이 방향으로 남는 부분이 없으면 움직일 수 없으니 먼저 확대하세요."],
  "第二張左右翻轉": ["Flip second photo", "2枚目を左右反転", "두 번째 사진 좌우 반전"],
  "選取第二張照片": ["Choose the second photo", "2枚目の写真を選択", "두 번째 사진 선택"],
  "請先選擇第二張照片": ["Choose the second photo first", "先に2枚目の写真を選択してください", "먼저 두 번째 사진을 선택하세요"],
  "重複曝光的設定格式不符": ["Invalid double exposure setting", "多重露光の設定形式が正しくありません", "다중 노출 설정 형식이 올바르지 않습니다"],
  "找不到重複曝光的第二張照片，請重新選擇或移除。": ["The second photo of the double exposure was not found. Choose it again or remove it.", "多重露光の2枚目の写真が見つかりません。選び直すか削除してください。", "다중 노출의 두 번째 사진을 찾을 수 없습니다. 다시 선택하거나 제거하세요."],
  "無法讀取重複曝光的第二張照片，請改選其他照片或移除。": ["The second photo of the double exposure could not be read. Choose another photo or remove it.", "多重露光の2枚目の写真を読み込めません。別の写真を選ぶか削除してください。", "다중 노출의 두 번째 사진을 읽을 수 없습니다. 다른 사진을 고르거나 제거하세요."],
  "預先曝光": ["Pre-flash", "プレフラッシュ", "프리플래시"],
  "補光色溫": ["Flash color", "補光の色温度", "보조광 색온도"],
  "漏光": ["Light leak", "光線漏れ", "빛샘"],
  "漏光位置": ["Leak position", "光線漏れの位置", "빛샘 위치"],
  "漏光範圍": ["Leak spread", "光線漏れの範囲", "빛샘 범위"],
  "相機背蓋的遮光海綿老化或沒關緊時，光線由縫隙照到底片。光從底片背面進來，最先照到感紅層，因此邊緣是紅、橘，往中心轉黃，最強處接近白；黑白、即影即有與彩色乾版等底片只變亮，不帶顏色。漏光與拍攝的光一起顯影，顆粒與反差由底片決定。每 14 約加一級，0 關閉。": ["When a camera back's light seals age or it is not fully closed, light reaches the film through the gap. It enters from behind and hits the red-sensitive layer first, so the edges turn red and orange, then yellow toward the center, and nearly white where strongest. Black-and-white, instant and color-plate films only get brighter, without color. The leak is developed together with the photographed light, so grain and contrast come from the film. Every 14 adds about one stop; 0 is off.", "カメラの裏蓋のモルトが劣化したり閉まりきっていないと、隙間から光がフィルムに当たります。光はフィルムの裏側から入り、最初に赤感層に届くため、周辺は赤やオレンジ、中心に向かって黄色、最も強い部分は白に近づきます。白黒、インスタント、カラー乾板などは色が付かず明るくなるだけです。撮影した光と一緒に現像されるので、粒子とコントラストはフィルムで決まります。約 14 ごとに 1 段増え、0 でオフです。", "카메라 뒷뚜껑의 차광 스펀지가 낡았거나 제대로 닫히지 않으면 틈새로 빛이 필름에 닿습니다. 빛은 필름 뒷면으로 들어와 적감층에 먼저 닿으므로 가장자리는 빨강과 주황, 중심으로 갈수록 노랑, 가장 강한 곳은 흰색에 가까워집니다. 흑백, 즉석, 컬러 건판 필름은 색 없이 밝아지기만 합니다. 촬영한 빛과 함께 현상되므로 입자와 대비는 필름이 결정합니다. 약 14마다 1스톱씩 늘어나며 0이면 꺼집니다."],
  "縫隙在畫面邊緣的位置，由上方中央起順時針計算：0 為上、90 為右、180 為下、270 為左。裁切時漏光留在原本的底片邊緣。需先提高漏光。": ["Where the gap sits along the frame edge, clockwise from the top center: 0 is top, 90 right, 180 bottom, 270 left. When you crop, the leak stays at the original film edge. Raise Light leak first.", "隙間が画面の縁のどこにあるかを、上中央から時計回りに指定します。0 は上、90 は右、180 は下、270 は左です。切り抜いても光線漏れは元のフィルムの縁に残ります。先に「光線漏れ」を上げてください。", "틈새가 화면 가장자리의 어디에 있는지를 위쪽 중앙에서 시계 방향으로 지정합니다. 0은 위, 90은 오른쪽, 180은 아래, 270은 왼쪽입니다. 잘라내도 빛샘은 원래 필름 가장자리에 남습니다. 먼저 빛샘을 올려야 합니다."],
  "光線往畫面內照進多遠：0 只在邊緣，100 可達畫面中央。需先提高漏光。": ["How far the light reaches into the frame: 0 stays at the edge, 100 can reach the center. Raise Light leak first.", "光が画面の内側へどこまで届くかを指定します。0 は縁だけ、100 は中央まで届きます。先に「光線漏れ」を上げてください。", "빛이 화면 안쪽으로 얼마나 들어오는지 지정합니다. 0은 가장자리에만, 100은 중앙까지 닿습니다. 먼저 빛샘을 올려야 합니다."],
  "拍攝前後讓整張底片均勻多受一點弱光，電影攝影常用來柔化反差、帶出暗部細節：暗部抬高、反差降低、色彩變淡。數值是補光占中灰曝光的百分比，12 約低三級、25 約低兩級，與業界各自定義的「幾 % flash」不能直接換算。負片會調回中灰亮度，亮部因此略暗；幻燈片與即影即有則整體變亮。": ["Gives the whole film a weak, even extra exposure before or after shooting, a cinematography technique for softening contrast and opening up shadows: blacks lift, contrast drops and colors become paler. The value is the flash exposure as a percentage of the mid-gray exposure; 12 is about three stops below and 25 about two. It does not convert directly to the industry’s “percent flash”, which each lab defines its own way. Negatives are brought back to the same mid-gray brightness, so highlights end up slightly darker; slides and instant film become brighter overall.", "撮影の前後に、フィルム全体へ弱い均一な光を加えます。コントラストを和らげ、暗部の細部を引き出す映画撮影の技法です。暗部が持ち上がり、コントラストが下がって色が淡くなります。数値は中間グレーの露光に対する割合で、12は約3段、25は約2段下です。業界で使われる「何%フラッシュ」は現像所ごとに定義が違うため、直接換算できません。ネガは中間グレーの明るさに戻すため、ハイライトがやや暗くなります。スライドとインスタントは全体が明るくなります。", "촬영 전후에 필름 전체에 약하고 고른 빛을 더합니다. 대비를 부드럽게 하고 암부의 세부를 살리는 영화 촬영 기법입니다. 암부가 들리고 대비가 낮아지며 색이 옅어집니다. 값은 중간 회색 노출에 대한 비율로, 12는 약 3스톱, 25는 약 2스톱 아래입니다. 업계의 ‘몇 % 플래시’는 현상소마다 정의가 달라 그대로 환산할 수 없습니다. 네거티브는 중간 회색 밝기로 되돌리므로 명부가 조금 어두워집니다. 슬라이드와 즉석 필름은 전체가 밝아집니다."],
  "補光的顏色，主要留在暗部。正值偏暖，負值偏藍；±100 相當於 Kodak 85B 與 80A 濾鏡。需先提高預先曝光，黑白底片不適用。": ["Color of the extra light, which stays mostly in the shadows. Positive is warmer, negative is bluer; ±100 matches the Kodak 85B and 80A filters. Raise Pre-flash first. Not used by black-and-white films.", "補光の色です。主に暗部に残ります。正の値で暖かく、負の値で青くなり、±100は Kodak 85B と 80A フィルターに相当します。先にプレフラッシュを上げてください。白黒フィルムには使えません。", "보조광의 색이며 주로 암부에 남습니다. 양수는 따뜻하게, 음수는 푸르게 되며 ±100은 Kodak 85B와 80A 필터에 해당합니다. 먼저 프리플래시를 올려야 하며, 흑백 필름에는 적용되지 않습니다."],
  "直接觀看，不印相": ["View directly, no print", "直接鑑賞（プリントなし）", "직접 감상(인화 안 함)"],
  "Ilfochrome 相紙模擬": ["Ilfochrome paper simulation", "Ilfochrome ペーパー シミュレーション", "Ilfochrome 인화지 시뮬레이션"],
  "Ilfochrome（Cibachrome）直接由幻燈片放大成相片：黑位比幻燈片淺，亮部與暗部收得較柔和，顏色再經過一次相紙染料。依原廠曲線、感光層與染料模擬。": ["Ilfochrome (Cibachrome) enlarges a slide directly onto paper. Blacks are lighter than on the slide, highlights and shadows roll off more gently, and colors pass through a second set of dyes. Simulated from the manufacturer's curves, sensitivities and dyes.", "Ilfochrome（Cibachrome）はスライドから直接引き伸ばす印画紙です。黒はスライドより浅く、ハイライトとシャドウはなだらかになり、色は印画紙の色素をもう一度通ります。公表された特性曲線・感色層・色素に基づくシミュレーションです。", "Ilfochrome(Cibachrome)은 슬라이드를 직접 확대하는 인화지입니다. 검정은 슬라이드보다 옅고 밝은 부분과 어두운 부분이 부드럽게 이어지며, 색은 인화지 염료를 한 번 더 거칩니다. 공개된 특성 곡선, 감색층, 염료를 바탕으로 시뮬레이션합니다."],
  "直接掃描幻燈片，或先放大成 Ilfochrome 相片再掃描。": ["Scan the slide directly, or enlarge it to an Ilfochrome print first and scan the print.", "スライドを直接スキャンするか、Ilfochrome にプリントしてからスキャンします。", "슬라이드를 직접 스캔하거나 Ilfochrome으로 인화한 다음 스캔합니다."],
  "幻燈片成像、印相與觀看分開計算；曝光正值變亮、負值變暗。": ["Slide exposure, printing and viewing are calculated separately. Positive exposure brightens; negative darkens.", "スライドの撮影、プリント、鑑賞を個別に計算します。露出は正で明るく、負で暗くなります。", "슬라이드 촬영, 인화, 감상을 따로 계산합니다. 노출은 양수일 때 밝아지고 음수일 때 어두워집니다."],
  " 級": [" stops", " 段", " 스톱"],
  "以較高（正）或較低（負）的感光度拍攝，再延長或縮短顯影。增感使反差與顆粒增加、暗部細節減少，減感相反；中灰亮度不變。負片依 Kodak Portra 800、Tri-X 400 與 T-MAX 400 的原廠曲線，黑白幻燈片依 Agfa Scala；彩色反轉片沒有公布曲線，為估計值。即影即有、濕版、特藝彩色、加色網屏、反裝底片、藍曬、蛋白相紙、鈀金相紙與 Agfacolor 不適用。": ["Shoot at a higher (positive) or lower (negative) film speed, then extend or shorten development. Pushing raises contrast and grain and loses shadow detail; pulling does the opposite. Middle gray stays put. Negatives follow Kodak's published curves for Portra 800, Tri-X 400 and T-MAX 400, black-and-white slides follow Agfa Scala; no curves are published for color reversal film, so those are estimates. Not available for instant, wet-plate, Technicolor, additive-screen or redscale film, for cyanotype, albumen or palladium prints, or for Agfacolor.", "感度を高く（プラス）または低く（マイナス）設定して撮影し、現像を延長または短縮します。増感するとコントラストと粒状が増えて暗部の情報が減り、減感ではその逆になります。中間グレーの明るさは変わりません。ネガは Kodak Portra 800、Tri-X 400、T-MAX 400 の公表曲線、白黒スライドは Agfa Scala に基づきます。カラーリバーサルは曲線が公表されていないため推定値です。インスタント、湿板、テクニカラー、加色スクリーン、レッドスケール、サイアノタイプ、鶏卵紙、パラジウムプリント、Agfacolor では使えません。", "더 높은(양수) 또는 낮은(음수) 감도로 촬영한 뒤 현상 시간을 늘리거나 줄입니다. 증감하면 대비와 그레인이 늘고 암부 디테일이 줄며, 감감은 반대입니다. 중간 회색의 밝기는 그대로입니다. 네거티브는 Kodak Portra 800, Tri-X 400, T-MAX 400의 공개 곡선을, 흑백 슬라이드는 Agfa Scala를 따릅니다. 컬러 리버설은 공개된 곡선이 없어 추정값입니다. 즉석 필름, 습판, 테크니컬러, 가색 스크린, 레드스케일, 시아노타입, 알부민 인화, 팔라듐 인화, Agfacolor에는 적용되지 않습니다."],
  "彩色底片的三個感光層各有獨立的顆粒，依 Kodak 的分層顆粒曲線，沒有公布資料的片種取相近底片；黑白底片的顆粒隨銀密度增加，亮部比暗部明顯。Autochrome 的彩色斑點來自染色澱粉粒，也由這裡調整，0 為關閉。其他底片 0 為原本的顆粒，需啟用顆粒。黑白幻燈片、以彩色藥水沖洗的黑白片、藍曬、蛋白相紙與鈀金相紙不適用。": ["Color film: independent grain in the red-, green- and blue-sensitive layers, based on Kodak's per-layer granularity curves; films without published data use a similar film. Black-and-white film: grain grows with silver density, so highlights show more than shadows. Autochrome: also sets the color speckle from its dyed starch grains, where 0 turns it off. For other films, 0 keeps the original grain and grain must be on. Not available for black-and-white slide film, black-and-white film processed in color chemistry, or cyanotype, albumen or palladium prints.", "カラーフィルムは、Kodakの層別粒状度曲線に基づき、赤・緑・青の感色層にそれぞれ独立した粒状を与えます。公表データのないフィルムは近いフィルムの値を使います。白黒フィルムは銀の濃度とともに粒状が増え、シャドウよりハイライトで目立ちます。Autochrome では、染色したでんぷん粒による色斑点の強さもここで調整し、0で消えます。その他のフィルムでは0は元の粒状で、粒状の有効化が必要です。白黒スライド、カラー現像の白黒フィルム、サイアノタイプ、鶏卵紙、パラジウムプリントでは使えません。", "컬러 필름은 Kodak의 층별 입상도 곡선에 따라 적·녹·청 감색층에 각각 독립된 그레인을 주며, 공개 자료가 없는 필름은 비슷한 필름의 값을 사용합니다. 흑백 필름은 은 농도와 함께 그레인이 늘어 어두운 부분보다 밝은 부분에서 뚜렷합니다. Autochrome에서는 염색한 전분 입자의 색 반점도 여기서 조절하며 0이면 꺼집니다. 다른 필름은 0이 원래 그레인이며 그레인을 켜야 합니다. 흑백 슬라이드, 컬러 현상 흑백 필름, 시아노타입, 알부민 인화, 팔라듐 인화에는 적용되지 않습니다."],
  "底片清晰度": ["Film sharpness", "フィルムの鮮鋭度", "필름 선명도"],
  "依原廠資料表的 MTF 曲線重現底片的細節衰減與顯影邊緣效應；沒有公布資料的片種取同級底片。0 關閉。": ["Reproduces the film's loss of fine detail and the edge effect of development from the manufacturer's published MTF curves. Films without published data use a comparable film. 0 turns it off.", "メーカー公表のMTF曲線に基づき、フィルムの細部の低下と現像のエッジ効果を再現します。公表データのないフィルムは同等のフィルムの値を使います。0でオフ。", "제조사가 공개한 MTF 곡선에 따라 필름의 세부 감쇠와 현상 가장자리 효과를 재현합니다. 공개 자료가 없는 필름은 동급 필름의 값을 사용합니다. 0은 끄기."],
  "乳劑解析力衰減": ["Emulsion resolution loss", "乳剤の解像力低下", "유제 해상력 감소"],
  "模擬片種與色層的光學細節衰減；0 保留原始解析力，數值不是實測 MTF。": ["Approximates detail loss by stock and color layer. Zero preserves resolution. Values are not measured MTF.", "銘柄と色層による細部の減衰を近似。0 は元の解像力を維持。実測 MTF 値ではありません。", "필름과 색층별 세부 감소를 근사합니다. 0은 해상력을 유지하며 실측 MTF 값이 아닙니다."],
  "紙基散射": ["Paper scattering", "印画紙の散乱", "인화지 산란"],
  "光學印相後的紙基散射；直接底掃與正片不套用。": ["Paper scattering after optical printing. Bypassed for scans and reversal film.", "光学プリント後の紙基材の散乱。スキャンとリバーサルには適用しません。", "광학 인화 후 인화지 산란입니다. 스캔과 리버설 필름에는 적용하지 않습니다."],
  "紙白反射率": ["Paper white reflectance", "紙白の反射率", "인화지 백색 반사율"],
  "光學印相紙白的相對反射率；100 不額外降低紙白。": ["Relative white reflectance for optical paper. 100 applies no additional white reduction.", "光学印画紙の白の相対反射率。100 は紙白を追加で暗くしません。", "광학 인화지 백색의 상대 반사율입니다. 100은 백색을 추가로 낮추지 않습니다."],
  "紙黑密度偏移": ["Paper maximum density offset", "印画紙の最大濃度補正", "인화지 최대 농도 보정"],
  "調整印相材料最大密度；正值使紙黑更深，直接底掃與正片不套用。": ["Changes maximum paper density. Positive values deepen paper black. Bypassed for scans and reversal film.", "印画紙の最大濃度を補正。正の値で黒を深くします。スキャンとリバーサルは対象外です。", "인화지 최대 농도를 조정합니다. 양수는 검정을 깊게 합니다. 스캔과 리버설에는 적용하지 않습니다."],
  "調整相片材料最大密度；正值使紙黑更深，直接底掃與正片不套用。": ["Changes maximum paper density. Positive values deepen paper black. Bypassed for scans and reversal film.", "印画紙の最大濃度を補正。正の値で黒を深くします。スキャンとリバーサルは対象外です。", "인화지 최대 농도를 조정합니다. 양수는 검정을 깊게 합니다. 스캔과 리버설에는 적용하지 않습니다."],
  "互易律失效": ["Reciprocity failure", "相反則不軌", "상반칙 불궤"],
  "依虛擬曝光時間模擬感度與色層響應下降；0 關閉，並非數位照片 EXIF 的自動還原。": ["Models sensitivity and layer response loss using virtual exposure duration. Zero disables it. Does not reconstruct film exposure from digital EXIF.", "仮想露光時間から感度と色層の応答低下を模擬。0 で無効。デジタル EXIF からの露光復元ではありません。", "가상 노출 시간으로 감도와 색층 응답 저하를 모사합니다. 0이면 꺼집니다. 디지털 EXIF에서 필름 노출을 복원하지 않습니다."],
  "需先提高互易律失效。曝光越久，底片感度下降越多；採用原廠補償資料時，開始下降的時間依底片而定，多數為 1 秒，Provia 100F、Astia 100F、Velvia 100 與 Acros 100 要到一、兩分鐘，在那之前不會有變化。不改動原圖 EXIF。": ["Increase reciprocity failure first. The longer the exposure, the more speed the film loses. With manufacturer data, the loss starts at a time that depends on the film: usually 1 second, but one to two minutes for Provia 100F, Astia 100F, Velvia 100 and Acros 100, with no change before that. Original EXIF is unchanged.", "先に相反則不軌の量を上げてください。露光が長いほどフィルムの感度は下がります。メーカー資料を使う場合、低下が始まる時間はフィルムごとに異なり、多くは 1 秒ですが、Provia 100F・Astia 100F・Velvia 100・Acros 100 は 1～2 分で、それまでは変化しません。元の EXIF は変更しません。", "먼저 상반칙 불궤를 높이세요. 노출이 길수록 필름 감도가 더 떨어집니다. 제조사 자료를 쓰면 감도 저하가 시작되는 시간은 필름마다 다르며 대부분 1초이지만, Provia 100F, Astia 100F, Velvia 100, Acros 100은 1~2분이고 그 전에는 변화가 없습니다. 원본 EXIF는 바뀌지 않습니다."],
  "底片過期": ["Expired film", "期限切れフィルム", "유통기한 지난 필름"],
  "模擬沒拍過的底片放了多年才使用。天然輻射會讓底片在拍照前就先受一點光：暗部變灰、反差與感度下降、暗部顆粒變粗並帶偏色，亮部幾乎不變；感度越高越明顯，冷藏也擋不住。數值依 NASA 兩次太空任務量測十款底片的結果求得，天然背景取每年 0.1 rad；高溫與潮濕造成的變質沒有數據，未計入。掃描來源為「底片」時先扣掉一半灰霧（設計值，模擬沖印店的修正），「相片」則不扣。即影即有、特藝彩色與歷史製程不適用。": ["Simulates using unexposed film that has been stored for years. Natural radiation gives the film a little exposure before the photo is taken: shadows turn grey, contrast and speed drop, and shadow grain gets coarser with a colour cast, while highlights barely change. Faster films suffer more, and refrigeration does not stop it. Values are fitted to ten films measured by NASA on two space missions, assuming a natural background of 0.1 rad per year; damage from heat and humidity has no usable data and is not included. When the scan source is Film, half of the fog is removed first (a design value that mimics lab correction); with Photo it is not. Not available for instant film, Technicolor and historical processes.", "未撮影のフィルムを長年保管してから使った状態を再現します。自然放射線により撮影前にわずかに感光するため、暗部が灰色になり、コントラストと感度が下がり、暗部の粒子が粗くなって色かぶりします。明部はほとんど変わりません。高感度ほど影響が大きく、冷蔵しても防げません。数値は NASA が 2 回の宇宙ミッションで測定した 10 種のフィルムから求め、自然放射線は年間 0.1 rad としています。高温多湿による劣化は使えるデータがないため含みません。スキャン元が「フィルム」のときは、ラボの補正を想定してかぶりの半分を差し引きます（設計値）。「写真」では差し引きません。インスタントフィルム、テクニカラー、歴史的技法では使えません。", "촬영하지 않은 필름을 오랫동안 보관한 뒤 사용한 상태를 재현합니다. 자연 방사선 때문에 촬영 전에 조금 감광되어 어두운 부분이 회색이 되고, 대비와 감도가 떨어지며, 어두운 부분의 입자가 거칠어지고 색이 치우칩니다. 밝은 부분은 거의 변하지 않습니다. 감도가 높을수록 심하고 냉장 보관으로도 막을 수 없습니다. 값은 NASA가 두 차례 우주 임무에서 측정한 필름 10종에서 구했으며 자연 방사선은 연간 0.1 rad로 봅니다. 고온다습에 의한 변질은 쓸 수 있는 자료가 없어 포함하지 않습니다. 스캔 원본이 필름이면 현상소의 보정을 본떠 포그의 절반을 먼저 뺍니다(설계값). 사진이면 빼지 않습니다. 즉석 필름, 테크니컬러, 역사적 공정에는 적용되지 않습니다."],
  "染料褪色": ["Dye fading", "染料の退色", "염료 퇴색"],
  " 年": [" yr", " 年", " 년"],
  "模擬彩色照片在暗處存放多年後的褪色。幻燈片依 1964 年 Ektachrome 的實測，青染料最先消失，畫面轉紅；掃描來源選「相片」時依 Kodak Ektacolor 37 相紙的實測，青染料先褪、白底逐漸泛黃，程度隨保存濕度而定；相紙選電影拷貝片時依 Kodak 公布的 1982 年以前拷貝片，青染料最先消失、黃染料次之，最後只剩洋紅，整個畫面變成粉紅；選「底片」時掃描的是負片，依 Vericolor III，變化很小。較新的底片與相紙穩定得多，請視為等效年數。黑白、加色、特藝彩色與即影即有不適用。": ["Simulates the fading of color photos kept in the dark for years. Slides follow measurements of 1964 Ektachrome: cyan dye goes first and the picture turns red. With Photo as the scan source, it follows Kodak Ektacolor 37 paper: cyan fades first and whites slowly yellow, depending on Storage humidity. With a motion-picture print film as the paper, it follows Kodak data for release prints made before 1982: cyan goes first, then yellow, until only magenta is left and the whole picture turns pink. With Film, the negative is scanned, following Vericolor III, and changes very little. Newer films and papers are far more stable, so treat the value as equivalent years. Not available for black-and-white, additive color, Technicolor or instant films.", "暗所で長年保管したカラー写真の退色を再現します。スライドは 1964 年の Ektachrome の実測に基づき、シアン染料が最初に失われて画面が赤くなります。スキャン元が「写真」のときは Kodak Ektacolor 37 印画紙の実測に基づき、シアン染料から退色して白地が徐々に黄ばみ、程度は「保管時の湿度」で変わります。印画紙に映画用ポジフィルムを選ぶと、1982 年以前の上映プリントについて Kodak が公表したデータに基づき、シアン、イエローの順に失われてマゼンタだけが残り、画面全体がピンクになります。「フィルム」ではネガをスキャンするため Vericolor III に基づき、変化はわずかです。新しいフィルムや印画紙ははるかに安定しているため、相当年数とお考えください。白黒、加色法、テクニカラー、インスタントには適用されません。", "어두운 곳에 오래 보관한 컬러 사진의 퇴색을 재현합니다. 슬라이드는 1964년 Ektachrome 실측에 따라 시안 염료가 먼저 사라져 화면이 붉어집니다. 스캔 원본이 ‘사진’이면 Kodak Ektacolor 37 인화지의 실측에 따라 시안 염료부터 퇴색하고 흰 바탕이 점차 노래지며, 정도는 ‘보관 습도’에 따라 달라집니다. 인화지를 영화 상영용 필름으로 고르면 1982년 이전 상영 프린트에 대한 Kodak 공개 자료를 따라 시안, 옐로 순으로 사라지고 마젠타만 남아 화면 전체가 분홍빛이 됩니다. ‘필름’이면 네거티브를 스캔하므로 Vericolor III에 따라 변화가 매우 작습니다. 최신 필름과 인화지는 훨씬 안정적이므로 환산 연수로 보세요. 흑백, 가색법, 테크니컬러, 즉석 필름에는 적용되지 않습니다."],
  "相片褪色時的保存環境。0 為乾燥（24°C、濕度 40%）：只有青染料明顯消失，相片偏紅；100 為潮濕（26°C、濕度 60%）：三層染料都褪，紙基泛黃，相片偏黃褐。依 Kodak Ektacolor 37 相紙在兩種條件下的原廠量測；電影拷貝片依 Kodak 公布的溫度與濕度係數換算，潮濕時約快 2.5 倍，片基不泛黃。需先提高染料褪色，掃描來源選「相片」；幻燈片與底片掃描只有一種條件的數據，不適用。": ["Storage conditions of the faded print. 0 is dry (24°C, 40% humidity): only the cyan dye fades noticeably and the print turns reddish. 100 is humid (26°C, 60% humidity): all three dyes fade, the paper yellows and the print turns yellowish brown. Based on Kodak's measurements of Ektacolor 37 paper under both conditions. Motion-picture print film uses Kodak's published temperature and humidity factors: about 2.5 times faster when humid, with no yellowing of the base. Raise Dye fading first and set the scan source to Photo. Not available for slides or film scans, which have data for one condition only.", "退色したプリントの保管環境です。0 は乾燥（24°C、湿度 40%）で、シアン染料だけが目立って失われ、写真は赤みを帯びます。100 は多湿（26°C、湿度 60%）で、3 層の染料がすべて退色し、紙が黄ばんで黄褐色になります。Kodak Ektacolor 37 印画紙を両方の条件で測定したメーカーのデータに基づきます。映画用ポジフィルムは Kodak が公表した温度と湿度の係数で換算し、多湿では約 2.5 倍速く退色し、ベースは黄ばみません。先に「染料の退色」を上げ、スキャン元を「写真」にしてください。スライドとフィルムスキャンは 1 つの条件のデータしかないため適用されません。", "퇴색한 인화 사진의 보관 환경입니다. 0은 건조(24°C, 습도 40%)로 시안 염료만 눈에 띄게 사라져 사진이 붉어집니다. 100은 다습(26°C, 습도 60%)으로 세 염료가 모두 퇴색하고 종이가 노래져 황갈색이 됩니다. Kodak Ektacolor 37 인화지를 두 조건에서 측정한 제조사 자료를 따릅니다. 영화 상영용 필름은 Kodak이 공개한 온도·습도 계수로 환산하며, 다습하면 약 2.5배 빠르고 베이스는 노래지지 않습니다. 먼저 염료 퇴색을 올리고 스캔 원본을 ‘사진’으로 설정하세요. 슬라이드와 필름 스캔은 한 조건의 자료만 있어 적용되지 않습니다."],
  "展示照度": ["Display light", "展示時の照度", "전시 조도"],
  "灰塵與刮痕": ["Dust & scratches", "ほこりと傷", "먼지와 긁힘"],
  "灰塵與毛屑": ["Dust and hairs", "ほこりと繊維くず", "먼지와 보풀"],
  "刮痕": ["Scratches", "傷", "긁힘"],
  "痕跡排列": ["Mark pattern", "跡の配置", "자국 배치"],
  "底片表面的灰塵與細毛在掃描或放大時擋住光：負片的成品是白點與白絲，正片是黑點。數量與大小依 35 mm 底片的實測統計，100 為嚴重髒污，20 接近沒擦乾淨的底片，0 關閉。痕跡固定在底片上，裁切時不會移動；片幅越大，痕跡相對越小。": ["Dust and fine hairs on the film block light during scanning or enlarging: they turn into white specks and threads with negatives and black ones with slides. Amount and size follow measured statistics of 35 mm film. 100 is heavily soiled, 20 is close to film that was not wiped clean, 0 is off. Marks stay fixed to the film when you crop; the larger the format, the smaller they appear.", "フィルム表面のほこりや細い繊維は、スキャンや引き伸ばしのときに光を遮ります。ネガでは白い点や糸、ポジでは黒い点になります。数と大きさは 35mm フィルムの実測統計に基づきます。100 はひどい汚れ、20 は拭き残しのあるフィルム程度、0 でオフ。跡はフィルムに固定され、切り抜いても動きません。フォーマットが大きいほど相対的に小さくなります。", "필름 표면의 먼지와 가는 보풀은 스캔하거나 확대할 때 빛을 가립니다. 네거티브에서는 흰 점과 실로, 슬라이드에서는 검은 점으로 나타납니다. 개수와 크기는 35mm 필름의 실측 통계를 따릅니다. 100은 심한 오염, 20은 깨끗이 닦지 않은 필름 정도이며 0은 끄기입니다. 자국은 필름에 고정되어 잘라내도 움직이지 않습니다. 판형이 클수록 상대적으로 작아집니다."],
  "片基上的細刮痕，多半沿著走片方向：負片的成品是白線，正片是黑線。數值越高條數越多，0 關閉。": ["Fine scratches on the film base, mostly along the direction of film travel: white lines with negatives, black lines with slides. Higher values add more scratches; 0 is off.", "フィルムベースの細い傷で、多くはフィルム送りの方向に沿います。ネガでは白い線、ポジでは黒い線になります。値が大きいほど本数が増え、0 でオフ。", "필름 베이스의 가는 긁힘으로, 대부분 필름이 이동하는 방향을 따릅니다. 네거티브에서는 흰 선, 슬라이드에서는 검은 선이 됩니다. 값이 클수록 개수가 늘어나며 0은 끄기입니다."],
  "換一組灰塵與刮痕的位置。每張照片的痕跡各自不同；同一張照片用同一個數值，每次都相同。需先提高灰塵與毛屑或刮痕。": ["Chooses another arrangement of dust and scratches. Each photo gets its own marks; the same photo with the same setting always looks the same. Requires Dust and hairs or Scratches above 0.", "ほこりと傷の配置を切り替えます。跡は写真ごとに異なり、同じ写真と同じ設定なら毎回同じになります。先に「ほこりと繊維くず」か「傷」を上げてください。", "먼지와 긁힘의 배치를 바꿉니다. 자국은 사진마다 다르며, 같은 사진에 같은 값을 쓰면 항상 같습니다. 먼저 먼지와 보풀 또는 긁힘을 올리세요."],
  "相片掛在牆上或放在櫥窗時每天照 12 小時的照度，照的年數就是染料褪色的年數。0 為收在相簿裡；一般室內約 120 lux，窗邊約 1300 lux。見光時洋紅染料最先消失，相片偏青綠，而且亮部比暗部褪得快，與暗處褪色偏紅相反。洋紅與青依 Kodak Ektacolor 74 與 37 相紙的實測，黃染料沒有數據，取與青相同。需先提高染料褪色，掃描來源選「相片」；電影拷貝片不適用。": ["Illuminance on a print hung on a wall or in a shop window, 12 hours a day, for the number of years set by Dye fading. 0 keeps it in an album; a typical room is about 120 lux and a window about 1300 lux. In light the magenta dye goes first, so the print turns cyan-green and highlights fade faster than shadows, the opposite of the reddish cast from dark storage. Magenta and cyan follow measurements of Kodak Ektacolor 74 and 37 papers; there is no data for yellow, so it uses the cyan rate. Raise Dye fading first and set the scan source to Photo. Not available for motion-picture print film.", "壁やショーウィンドウに飾った写真に 1 日 12 時間当たる照度です。年数は「染料の退色」で設定した年数です。0 はアルバム保管、一般的な室内は約 120 lux、窓際は約 1300 lux です。光の下ではマゼンタ染料が最初に失われて青緑に傾き、ハイライトはシャドウより早く退色します。暗所保管で赤みを帯びるのとは逆です。マゼンタとシアンは Kodak Ektacolor 74 と 37 印画紙の実測に基づき、イエローはデータがないためシアンと同じ値です。先に「染料の退色」を上げ、スキャン元を「写真」にしてください。映画用ポジフィルムには適用されません。", "벽이나 쇼윈도에 걸린 사진에 하루 12시간 비치는 조도이며, 기간은 염료 퇴색의 연수입니다. 0은 앨범 보관, 일반 실내는 약 120 lux, 창가는 약 1300 lux입니다. 빛을 받으면 마젠타 염료가 먼저 사라져 청록색으로 기울고, 밝은 부분이 어두운 부분보다 빨리 퇴색합니다. 어두운 곳에서 붉어지는 것과 반대입니다. 마젠타와 시안은 Kodak Ektacolor 74와 37 인화지의 실측을 따르고, 옐로는 자료가 없어 시안과 같은 값을 씁니다. 먼저 염료 퇴색을 올리고 스캔 원본을 ‘사진’으로 설정하세요. 영화 상영용 필름에는 적용되지 않습니다."],
  "保存濕度": ["Storage humidity", "保管時の湿度", "보관 습도"],
  "老相簿・泛黃偏紅・淡反差": ["Old album · yellowed, reddish, soft contrast", "古いアルバム・黄ばみと赤み・淡いコントラスト", "오래된 앨범・누렇고 붉은 색・부드러운 대비"],
  "褪色老拷貝・只剩洋紅": ["Faded release print · only magenta left", "退色した上映プリント・マゼンタだけ", "빛바랜 상영 프린트・마젠타만 남음"],
  "1950 到 1980 年代初的電影拷貝，在片庫放了約三十年：青染料剩不到三成、黃染料約剩一半，洋紅幾乎不變，整個畫面變成粉紅與暗紅，黑色不再深。青染料的褪色依 Kodak 公布的拷貝片數據，黃與洋紅沒有公布值，依實際拷貝的影格估計；負片以 Eastman 5247 為準。": ["A release print from the 1950s to the early 1980s after about thirty years in the vault: less than a third of the cyan dye and about half of the yellow are left while magenta has hardly changed, so the whole picture turns pink and dark red and blacks are no longer deep. Cyan fading follows Kodak's published data for print film; no figures were published for yellow and magenta, so they are estimated from frames of actual prints. The negative is based on Eastman 5247.", "1950 年代から 1980 年代初頭の上映プリントを約 30 年保管した状態です。シアン染料は 3 割弱、イエロー染料は約半分しか残らず、マゼンタはほとんど変わらないため、画面全体がピンクと暗い赤になり、黒の深みも失われます。シアンの退色は Kodak が公表したプリントフィルムのデータに基づき、公表値のないイエローとマゼンタは実際のプリントのコマから推定しています。ネガは Eastman 5247 に基づきます。", "1950년대부터 1980년대 초까지의 상영 프린트를 약 30년 보관한 상태입니다. 시안 염료는 3할이 채 남지 않고 옐로 염료는 약 절반만 남으며 마젠타는 거의 변하지 않아, 화면 전체가 분홍과 어두운 붉은색이 되고 검은색도 깊지 않습니다. 시안의 퇴색은 Kodak이 공개한 프린트 필름 자료를 따르고, 공개된 값이 없는 옐로와 마젠타는 실제 프린트의 프레임으로 추정했습니다. 네거티브는 Eastman 5247을 기준으로 합니다."],
  "放在相簿裡約五十年的彩色相片：青染料先褪，黑色變成紅棕，白底泛黃，反差變淡。相紙的褪色依 Kodak Ektacolor 37 的原廠量測計算；底片以同年代的 Eastman 5247 代替，不是當年消費型底片的資料。": ["A color snapshot kept in an album for about fifty years: cyan dye has faded first, blacks have turned reddish brown, whites have yellowed and contrast is softer. Paper fading follows Kodak's measurements of Ektacolor 37. The negative is represented by Eastman 5247 from the same era, not by data for the consumer films of the day.", "アルバムに約 50 年間しまわれていたカラー写真です。シアン染料から退色し、黒は赤褐色に、白地は黄ばみ、コントラストが弱くなっています。印画紙の退色は Kodak Ektacolor 37 のメーカー測定に基づきます。ネガは同年代の Eastman 5247 で代用しており、当時の一般向けフィルムのデータではありません。", "앨범에 약 50년 동안 보관된 컬러 사진입니다. 시안 염료가 먼저 퇴색해 검은색은 적갈색으로 변하고, 흰 바탕은 노래지고, 대비가 약해졌습니다. 인화지의 퇴색은 Kodak Ektacolor 37의 제조사 측정값을 따릅니다. 네거티브는 같은 시대의 Eastman 5247로 대신했으며, 당시 일반 소비자용 필름의 자료가 아닙니다."],
  "原廠補償資料": ["Manufacturer data", "メーカー補正資料", "제조사 보정 자료"],
  "依各款底片公布的長時間曝光補償表，計算感度下降、偏色與反差。沒有公布的片種取同類底片的平均；特藝彩色、濕版、蛋白相紙、Autochrome、Dufaycolor、Paget 與 Kodachrome 1940s 沿用共用公式。0 為全部使用共用公式；需先提高互易律失效。": ["Uses each film's published long-exposure table to work out the loss of speed, color shift and contrast. Films without published values use the average of similar films; Technicolor, wet plate, albumen, Autochrome, Dufaycolor, Paget and Kodachrome 1940s keep the shared formula. 0 uses the shared formula for all films. Increase reciprocity failure first.", "各フィルムの公表された長時間露光の補正表から、感度の低下、色の偏り、コントラストを計算します。公表値のないフィルムは同種の平均を使い、テクニカラー、湿板、鶏卵紙、オートクローム、デュフェイカラー、パジェット、Kodachrome 1940s は共通式のままです。0 ではすべて共通式を使います。先に相反則不軌の量を上げてください。", "각 필름에 공개된 장시간 노출 보정표로 감도 저하, 색 치우침, 콘트라스트를 계산합니다. 공개 값이 없는 필름은 비슷한 필름의 평균을 쓰고, 테크니컬러, 습판, 알부민 인화, 오토크롬, 듀페이컬러, 패짓, Kodachrome 1940s는 공통 공식을 유지합니다. 0이면 모두 공통 공식을 씁니다. 먼저 상반칙 불궤 강도를 높이세요."],
  "虛擬曝光秒數": ["Virtual exposure duration", "仮想露光秒数", "가상 노출 시간"],
  "底片模擬的曝光時間；只用於互易律失效，不改動原圖 EXIF。": ["Exposure time used only for simulated reciprocity failure. Does not change source EXIF.", "相反則不軌の模擬だけに使う露光時間。元画像の EXIF は変更しません。", "상반칙 불궤 모사에만 쓰는 노출 시간입니다. 원본 EXIF를 바꾸지 않습니다."],
  "基底抗暈": ["Base antihalation", "支持体のハレーション防止", "베이스 할레이션 억제"],
  "紅暈光環": ["Halation ring", "ハレーションの光輪", "할레이션 고리"],
  "相片調色": ["Print toning", "プリント調色", "인화 조색"],
  "無調色": ["No toning", "調色なし", "조색 없음"],
  "硫化 · 棕褐": ["Sulfide · Sepia", "硫化 · セピア", "황화 · 세피아"],
  "硒 · 紫褐深黑": ["Selenium · Purple-brown, deeper blacks", "セレン · 紫褐色と深い黒", "셀레늄 · 자갈색과 깊은 검정"],
  "金 · 藍黑": ["Gold · Blue-black", "金 · 青黒", "금 · 청흑"],
  "鐵藍 · 藍色": ["Iron blue · Blue", "鉄青 · 青", "철청 · 파랑"],
  "調色程度": ["Toning amount", "調色の度合い", "조색 정도"],
  "模擬黑白相片的化學調色，只影響黑白風格：硫化轉為棕褐並變淡，硒偏紫褐並加深最暗處，金偏藍黑，鐵藍轉為藍色並變濃。": ["Simulates chemical toning of black-and-white prints; affects black-and-white styles only. Sulfide turns brown and lighter, selenium leans purple-brown with deeper blacks, gold leans blue-black, and iron blue turns blue and denser.", "白黒プリントの化学調色を再現し、白黒スタイルにのみ影響します。硫化は茶色に変わって薄くなり、セレンは紫褐色を帯びて最暗部が深まり、金は青黒く、鉄青は青く濃くなります。", "흑백 인화지의 화학 조색을 재현하며 흑백 스타일에만 적용됩니다. 황화는 갈색으로 옅어지고, 셀레늄은 자갈색을 띠며 가장 어두운 부분이 깊어지고, 금은 청흑색, 철청은 파랗고 진해집니다."],
  "影像銀轉換的比例。硫化與鐵藍從亮部開始，未達 100 時暗部仍保留黑色；硒與金整體依比例轉換。": ["Share of image silver converted. Sulfide and iron blue start in the highlights, so shadows stay black below 100; selenium and gold convert evenly.", "画像銀が変化する割合です。硫化と鉄青はハイライトから始まり、100 未満では暗部に黒い銀が残ります。セレンと金は全体が均等に変化します。", "화상 은이 변환되는 비율입니다. 황화와 철청은 하이라이트부터 시작하여 100 미만에서는 어두운 부분에 검은 은이 남습니다. 셀레늄과 금은 전체가 고르게 변환됩니다."],
  "依片基厚度與全反射計算返照落點，在強光周圍形成光環；濕版等玻璃板較厚，光環也大得多。0 為一般柔和紅暈，需啟用紅暈。": ["Places returned light using base thickness and total internal reflection, forming a ring around strong highlights. Glass plates such as wet collodion are thicker, so their ring is much larger. 0 keeps the usual soft halation; requires halation.", "ベースの厚さと全反射から戻り光の位置を計算し、強い光の周囲に光輪を作ります。湿板などのガラス板は厚いため、光輪もずっと大きくなります。0 は通常の柔らかなハレーションです。ハレーションを有効にしてください。", "필름 베이스 두께와 전반사로 되돌아온 빛의 위치를 계산해 강한 빛 둘레에 고리를 만듭니다. 습판 같은 유리판은 두꺼워 고리도 훨씬 큽니다. 0은 일반적인 부드러운 할레이션이며 할레이션을 먼저 켜야 합니다."],
  "增加吸收並減弱基底返照；50 保留既有返照比例，需啟用紅暈。": ["Increases absorption and reduces base reflection. 50 retains the previous ratio. Requires halation.", "吸収を増やし支持体の反射を減らします。50 は従来の比率。ハレーションの有効化が必要です。", "흡수를 높이고 베이스 반사를 줄입니다. 50은 기존 비율입니다. 할레이션이 필요합니다."],
  "保留銀": ["Retained silver", "残留銀", "잔류 은"],
  "在已顯影負片加入中性銀密度，影響掃描與印相；0 不額外保留銀。": ["Adds neutral silver density to developed film, affecting scanning and printing. Zero adds none.", "現像済みフィルムに中性の銀濃度を加え、スキャンとプリントに反映。0 は追加しません。", "현상된 필름에 중성 은 농도를 더해 스캔과 인화에 반영합니다. 0은 추가하지 않습니다."],
  "顯影溫度": ["Developer temperature", "現像温度", "현상 온도"],
  "以 20°C 為參考的相對反應速率模型；需啟用顯影效果，不是特定藥水的時間表。Polaroid Spectra 與 669 依原廠 13°C 與 35°C 的曲線直接改變成品：低溫偏暗、高溫偏亮，色調也隨之改變，不需啟用顯影效果。": ["Relative reaction rate referenced to 20°C. Requires the development effect. This is not a development time chart for a specific processing chemical. Polaroid Spectra and 669 follow the published 13°C and 35°C curves and change the print directly: cold is darker, heat is lighter, and the tint shifts too, with no need to turn on the development effect.", "20°C を基準とする相対反応速度モデルです。現像効果を有効にする必要があります。特定の現像薬品の処理時間表ではありません。Polaroid Spectra と 669 は公表された 13°C と 35°C の特性曲線に従って仕上がりが直接変わります。低温では暗く、高温では明るくなり、色調も変化します。現像効果を有効にする必要はありません。", "20°C 기준 상대 반응 속도 모델입니다. 현상 효과를 켜야 하며 특정 현상 약품의 처리 시간표는 아닙니다. Polaroid Spectra와 669는 공개된 13°C와 35°C 특성 곡선에 따라 결과가 직접 바뀝니다. 저온에서는 어둡고 고온에서는 밝아지며 색조도 달라집니다. 현상 효과를 켤 필요가 없습니다."],
  "顯影劑活性": ["Developer activity", "現像液の活性", "현상액 활성도"],
  "顯影劑相對活性；100 為參考，用於反應速率，不代表實測藥水配方。": ["Relative developer activity; 100 is the reference. Controls reaction speed, not an experimentally measured formulation of processing chemicals.", "現像液の相対活性です。100 を基準に反応速度を調整します。実測した現像薬品の配合を表すものではありません。", "현상액의 상대 활성도이며 100이 기준입니다. 반응 속도를 조정하며 실측한 현상 약품의 배합을 나타내지는 않습니다."],
  "印相材料": ["Print material", "印画材料", "인화 재료"],
  "相片材料": ["Photo material", "写真素材", "사진 재료"],
  "片種原設定": ["Stock reference", "銘柄の基準", "필름 기준"],
  "亮面印相": ["Glossy paper", "光沢紙", "광택 인화지"],
  "霧面印相": ["Matte paper", "マット紙", "무광 인화지"],
  "暖調纖維紙": ["Warm fiber paper", "温黒調バライタ紙", "온조 섬유 인화지"],
  "獨立的藝術性印相材料模型；直接底掃與正片不套用，不代表原廠紙材量測。": ["Independent artistic paper model. Bypassed for scans and reversal film; not a manufacturer measurement.", "独立した芸術的な印画紙モデル。スキャンとリバーサルは対象外。メーカーの実測値ではありません。", "독립적인 예술적 인화지 모델입니다. 스캔과 리버설에는 적용하지 않으며 제조사 실측값이 아닙니다."],
  "獨立的藝術性相片材料模型；直接底掃與正片不套用，不代表原廠紙材量測。": ["Independent artistic paper model. Bypassed for scans and reversal film; not a manufacturer measurement.", "独立した芸術的な印画紙モデル。スキャンとリバーサルは対象外。メーカーの実測値ではありません。", "독립적인 예술적 인화지 모델입니다. 스캔과 리버설에는 적용하지 않으며 제조사 실측값이 아닙니다."],

  "曝光先分離亮度與色彩，只調整亮度後再套用底片效果；正值變亮、負值變暗。高光抑制開啟時保護亮部，降低曝光時保留暗部層次。0 EV 不改變原有外觀。": ["Exposure separates luminance from color and adjusts luminance before applying film effects. Positive values brighten; negative values darken. Highlight protection preserves bright detail when enabled, and lowering exposure preserves shadow detail. Zero EV leaves the original appearance unchanged.", "露出は明るさと色を分離し、明るさだけを調整してからフィルム効果を適用します。正の値で明るく、負の値で暗くなります。ハイライト保護がオンの場合は明部を保護し、露出を下げる際は暗部の階調を保ちます。0 EV では元の見え方を変えません。", "노출은 밝기와 색을 분리하고 밝기만 조정한 뒤 필름 효과를 적용합니다. 양수는 밝게, 음수는 어둡게 합니다. 하이라이트 보호가 켜져 있으면 밝은 영역을 보호하며, 노출을 낮추면 암부 계조를 보존합니다. 0 EV는 기존 모습을 유지합니다."],
  "預設關閉，印相／觀看曝光範圍為 ±8 EV；開啟後擴大至 ±16 EV。關閉時仍保留已設定的超範圍數值。": ["Off by default, with a print/viewing exposure range of ±8 EV. Enable to extend it to ±16 EV. Turning this off preserves existing values outside the standard range.", "初期設定ではオフで、プリント／鑑賞露出の範囲は ±8 EV です。オンにすると ±16 EV に拡張します。オフにしても設定済みの範囲外の値は保持されます。", "기본적으로 꺼져 있으며 인화/감상 노출 범위는 ±8 EV입니다. 켜면 ±16 EV로 확장됩니다. 꺼도 이미 설정된 범위 밖의 값은 유지됩니다."],
  "預設開啟，提高印相／觀看曝光時柔和壓縮高光，保留亮部層次。關閉後不再壓縮高光；降低曝光時的暗部保護不受影響。": ["On by default. Increasing print/viewing exposure gently compresses highlights to preserve bright detail. Turning this off removes highlight compression; shadow protection when lowering exposure is unchanged.", "初期設定ではオンです。プリント／鑑賞露出を上げるとハイライトを穏やかに圧縮し、明部の階調を保ちます。オフにするとハイライト圧縮を無効にします。露出を下げた際の暗部保護には影響しません。", "기본적으로 켜져 있습니다. 인화/감상 노출을 높이면 하이라이트를 부드럽게 압축하여 밝은 영역의 계조를 보존합니다. 끄면 하이라이트 압축이 해제되며, 노출을 낮출 때의 암부 보호에는 영향을 주지 않습니다."],
  "預設開啟，可在全域調整中設定 HDR 模擬強度。關閉後隱藏該滑桿，預覽與匯出皆不套用 HDR 模擬；原有強度設定會保留。": ["On by default. Adjust HDR simulation strength in the global adjustments. Turning this off hides the slider and disables HDR simulation in previews and exports while preserving the saved strength.", "初期設定ではオンで、全体調整で HDR シミュレーションの強さを設定できます。オフにするとスライダーが非表示になり、プレビューと書き出しに HDR シミュレーションを適用しません。設定済みの強さは保持されます。", "기본적으로 켜져 있으며 전체 조정에서 HDR 시뮬레이션 강도를 설정할 수 있습니다. 끄면 슬라이더가 숨겨지고 미리 보기와 내보내기에 HDR 시뮬레이션이 적용되지 않지만 기존 강도 설정은 유지됩니다."],
  "提高 EV 時柔和壓縮高光，降低 EV 時保留暗部層次；0 EV 保留原有外觀。": ["Positive EV gently compresses highlights; negative EV preserves shadow detail. Zero EV keeps the original appearance.", "EVを上げるとハイライトを穏やかに圧縮し、下げると暗部の階調を保護します。0 EVでは元の見え方を保ちます。", "EV를 높이면 밝은 영역을 부드럽게 압축하고, 낮추면 어두운 영역의 계조를 보호합니다. 0 EV는 기존 모습을 유지합니다."],
  "匯入自訂底片": ["Import custom film", "カスタムフィルムを読み込む", "사용자 필름 가져오기"],
  "匯出自訂底片": ["Export custom film", "カスタムフィルムを書き出す", "사용자 필름 내보내기"],
  "底片已匯出。": ["Film exported.", "フィルムを書き出しました。", "필름을 내보냈습니다."],
  "底片匯出失敗。": ["Could not export film.", "フィルムを書き出せませんでした。", "필름을 내보내지 못했습니다."],
  "已匯入「{0}」。": ["Imported “{0}”.", "「{0}」を読み込みました。", "“{0}”을 가져왔습니다."],
  "底片檔案過大，無法匯入。": ["Film file is too large to import.", "フィルムファイルが大きすぎます。", "필름 파일이 너무 큽니다."],
  "底片檔案格式不正確，無法匯入。": ["Invalid film file.", "フィルムファイルの形式が正しくありません。", "잘못된 필름 파일입니다."],
  "不支援此底片檔案版本或基礎風格。": ["Unsupported film file version or base style.", "このフィルムのバージョンまたは基本スタイルには対応していません。", "지원하지 않는 필름 파일 버전 또는 기본 스타일입니다."],

  "第 {0} 張／共 {1} 張": ["Photo {0} of {1}", "{1} 枚中 {0} 枚目", "총 {1}장 중 {0}번째"],
  "共 {0} 張": ["{0} photos", "全 {0} 枚", "총 {0}장"],
  "GR III・負片": ["GR III · Negative", "GR III・ネガ", "GR III · 네거티브"],
  "GR III・高反差黑白": ["GR III · Hard Monochrome", "GR III・ハードモノトーン", "GR III · 고대비 흑백"],
  "柔和反差、略浮黑位、褪色印相與暖亮部": ["Soft contrast, lifted blacks, faded prints and warm highlights", "柔らかなコントラスト、浮かせた黒、褪色したプリントと暖かいハイライト", "부드러운 대비, 살짝 올린 블랙, 바랜 인화와 따뜻한 밝은 영역"],
  "深黑與亮白、強化明暗幾何；強度 50 仍維持黑白": ["Deep blacks and bright whites; monochrome at strength 50", "深い黒と明るい白。強度50でもモノクロを維持", "깊은 검정과 밝은 흰색. 강도 50에서도 흑백 유지"],
  "黃色亮部、冷陰影、收斂彩度的電影反差": ["Yellow highlights, cool shadows and restrained cinematic color", "黄色いハイライト、冷たい影、抑えた彩度の映画調", "노란 밝은 영역, 차가운 그림자와 절제된 영화 색감"],
  "偏綠陰影、偏冷亮部與低彩度都市色調": ["Green shadows, cool highlights and muted urban color", "緑寄りの影、冷たいハイライト、低彩度の都市色調", "녹색 그림자, 차가운 밝은 영역과 저채도 도시 색감"],
  "以 Oklab 明度曲線、色相分離、陰影與亮部色調模擬相機風格；獨立近似，並非原廠 LUT。": ["Camera-inspired Oklab tone, hue separation and split toning; independently designed, not a manufacturer LUT.", "Oklabの明度曲線、色相分離、シャドウとハイライトでカメラの色調を近似。メーカー純正LUTではありません。", "Oklab 명도 곡선, 색상 분리와 분할 색조로 카메라 색감을 근사합니다. 제조사 LUT가 아닙니다."],

  "Fujifilm・Bleach Bypass": ["Fujifilm · Bleach Bypass", "Fujifilm・ブリーチバイパス", "Fujifilm · 블리치 바이패스"],
  "銀殘留電影感：高反差、低彩度、壓暗的紅色；由相機直出照片量得": ["Silver-retention cinema look: high contrast, low saturation and darkened reds; measured from in-camera JPEGs", "銀残し風の映画調：高コントラスト、低彩度、暗く沈む赤。カメラ撮って出しの写真から測定", "은잔류 영화풍: 높은 대비, 낮은 채도, 어둡게 가라앉은 빨강. 카메라 JPEG 원본에서 측정"],
  "比較同一場景以標準模式與此模式直出的照片，量得明度曲線與各色相的彩度、色相、明度變化；獨立近似，並非原廠 LUT。": ["Tone curve and per-hue chroma, hue and lightness changes measured by comparing in-camera JPEGs of the same scenes in standard mode and in this mode; an independent approximation, not a manufacturer LUT.", "同じ場面を標準モードとこのモードで撮影したカメラ JPEG を比較し、階調曲線と色相ごとの彩度・色相・明度の変化を測定。独自の近似であり、メーカー製 LUT ではありません。", "같은 장면을 표준 모드와 이 모드로 촬영한 카메라 JPEG를 비교해 계조 곡선과 색상별 채도·색상·명도 변화를 측정했습니다. 독자적인 근사이며 제조사 LUT가 아닙니다."],
  "模擬相機": ["Camera Simulation", "カメラシミュレーション", "카메라 시뮬레이션"],
  "底片庫": ["Film Library", "フィルムライブラリ", "필름 라이브러리"],
  "修復筆刷": ["Repair brush", "修復ブラシ", "복구 브러시"],
  "正在下載修復模型": ["Downloading repair model", "修復モデルをダウンロード中", "복구 모델 다운로드 중"],
  "下載完成，正在準備模型。": ["Download complete. Preparing the model.", "ダウンロード完了。モデルを準備中です。", "다운로드 완료. 모델을 준비하고 있습니다."],
  "首次使用需下載模型，之後可離線修復。": ["Download the model once, then repair offline.", "初回にモデルをダウンロードすると、オフラインで修復できます。", "처음 모델을 다운로드하면 오프라인으로 복구할 수 있습니다."],
  "只調整膚色區域：負值偏冷、正值偏暖，0 為中性。黑白風格不適用。": ["Adjust skin tones only: negative is cooler, positive is warmer, and 0 is neutral. Not used by black-and-white styles.", "肌色の範囲のみ調整します。負の値は寒色、正の値は暖色、0 は中立です。白黒スタイルでは使いません。", "피부색 영역만 조정합니다. 음수는 차갑게, 양수는 따뜻하게, 0은 중립입니다. 흑백 스타일에는 적용되지 않습니다."],
  "掃描或正片模式在成品上套用印相光源色彩補償；曝光正值變亮、負值變暗。原始參考不改變光源色調。": ["Scanned or reversal images receive print-light color compensation on the finished image. Positive exposure brightens; negative darkens. Original reference leaves the lighting color unchanged.", "スキャン・リバーサルでは仕上がり画像にプリント光源の色補正を適用します。露出の正値は明るく、負値は暗くします。元の基準では光源の色を変更しません。", "스캔 또는 리버설 모드에서는 완성 이미지에 인화 광원 색 보정을 적용합니다. 양수 노출은 밝게, 음수는 어둡게 합니다. 원본 기준은 광원 색을 바꾸지 않습니다."],
  "膚色冷暖": ["Skin warmth", "肌の色温度", "피부 색온도"],
  "筆刷大小": ["Brush size", "ブラシサイズ", "브러시 크기"],
  "撤回筆畫": ["Undo stroke", "ストロークを戻す", "획 되돌리기"],
  "清除筆跡": ["Clear strokes", "ストロークを消去", "획 지우기"],
  "套用修復": ["Apply repair", "修復を適用", "복구 적용"],
  "取消修復": ["Cancel repair", "修復をキャンセル", "복구 취소"],
  "塗抹要修復的區域": ["Paint the area to repair", "修復する範囲を塗る", "복구할 영역 칠하기"],
  "修復筆刷：塗抹後移除物件並補齊背景；首次使用需下載本機模型。": ["Repair brush: paint to remove objects and fill the background. A local model downloads on first use.", "修復ブラシ：塗った部分の物体を除去し背景を補完します。初回にローカルモデルをダウンロードします。", "복구 브러시: 칠한 물체를 지우고 배경을 채웁니다. 처음 사용할 때 로컬 모델을 다운로드합니다."],
  "在原片上塗抹要移除的物件，再按「套用修復」。": ["Paint over objects on the source photo, then choose Apply repair.", "元の写真で除去する物体を塗り、「修復を適用」を押します。", "원본 사진에서 지울 물체를 칠한 다음 복구 적용을 누르세요."],
  "正在準備本機修復工具…": ["Preparing the local repair tool…", "ローカル修復ツールを準備中…", "로컬 복구 도구 준비 중…"],
  "首次使用：正在下載修復模型（約 217 MB）…": ["First use: downloading the repair model (about 217 MB)…", "初回：修復モデルをダウンロード中（約 217 MB）…", "처음 사용: 복구 모델 다운로드 중(약 217 MB)…"],
  "正在修復塗抹區域…": ["Repairing the painted area…", "塗った範囲を修復中…", "칠한 영역 복구 중…"],
  "正在取消修復…": ["Cancelling repair…", "修復をキャンセル中…", "복구 취소 중…"],
  "請先在照片上塗抹要修復的區域。": ["Paint an area on the photo first.", "先に写真の修復する範囲を塗ってください。", "먼저 사진에서 복구할 영역을 칠하세요."],
  "修復模型無法使用，請稍後重試。": ["The repair model is unavailable. Please try again.", "修復モデルを利用できません。再試行してください。", "복구 모델을 사용할 수 없습니다. 다시 시도하세요."],
  "修復模型下載失敗，請檢查網路後重試。": ["Repair model download failed. Check your connection and try again.", "修復モデルをダウンロードできません。接続を確認して再試行してください。", "복구 모델 다운로드에 실패했습니다. 연결을 확인하고 다시 시도하세요."],
  "這張照片的修復次數已達上限，請先匯出成品再繼續。": ["This photo has reached the repair limit. Export it before continuing.", "修復回数の上限に達しました。書き出してから続けてください。", "이 사진의 복구 한도에 도달했습니다. 내보낸 후 계속하세요."],
  "安裝檔中找不到相符的 App，請重新下載或手動安裝。": [
    "The installer does not contain the matching app. Download it again or install manually.",
    "インストーラに一致するアプリが見つかりません。再ダウンロードするか、手動でインストールしてください。",
    "설치 파일에서 일치하는 앱을 찾을 수 없습니다. 다시 다운로드하거나 수동으로 설치해 주세요."
  ],
  "安裝檔中有多個相符的 App，無法判斷要安裝哪一個。": [
    "The installer contains multiple matching apps. The app to install could not be determined.",
    "インストーラに一致するアプリが複数あるため、インストールするアプリを特定できません。",
    "설치 파일에 일치하는 앱이 여러 개 있어 설치할 앱을 결정할 수 없습니다."
  ],
  "GitHub 的版本資訊無法讀取，請稍後再試。": [
    "The GitHub release information could not be read. Try again later.",
    "GitHub のリリース情報を読み取れません。しばらくしてから再試行してください。",
    "GitHub 릴리스 정보를 읽을 수 없습니다. 잠시 후 다시 시도해 주세요."
  ],
  "連線逾時，請稍後再試。": [
    "The connection timed out. Try again later.",
    "接続がタイムアウトしました。しばらくしてから再試行してください。",
    "연결 시간이 초과되었습니다. 잠시 후 다시 시도해 주세요."
  ],
  "網路連線已中斷，請恢復連線後再試一次。": [
    "The network connection was interrupted. Reconnect and try again.",
    "ネットワーク接続が切断されました。接続を復旧してから再試行してください。",
    "네트워크 연결이 끊어졌습니다. 연결을 복구한 후 다시 시도해 주세요."
  ],
  "無法安全連線至 GitHub，請確認系統日期與網路設定。": [
    "A secure connection to GitHub could not be established. Check your system date and network settings.",
    "GitHub に安全に接続できません。システムの日付とネットワーク設定を確認してください。",
    "GitHub에 안전하게 연결할 수 없습니다. 시스템 날짜와 네트워크 설정을 확인해 주세요."
  ],
  "更新需要的檔案不存在，請重新下載或手動安裝。": [
    "A file required for the update is missing. Download it again or install manually.",
    "更新に必要なファイルが見つかりません。再ダウンロードするか、手動でインストールしてください。",
    "업데이트에 필요한 파일이 없습니다. 다시 다운로드하거나 수동으로 설치해 주세요."
  ],
  "無法讀取或寫入更新檔案，請將 App 移到可寫入的「應用程式」資料夾後再試。": [
    "Update files could not be read or written. Move the app to a writable Applications folder and try again.",
    "更新ファイルを読み書きできません。書き込み可能な「アプリケーション」フォルダにアプリを移動してから再試行してください。",
    "업데이트 파일을 읽거나 쓸 수 없습니다. 쓰기 가능한 응용 프로그램 폴더로 앱을 옮긴 후 다시 시도해 주세요."
  ],
  "磁碟空間不足，請釋放空間後再更新。": [
    "There is not enough disk space. Free up space before updating.",
    "ディスクの空き容量が不足しています。空き容量を確保してから更新してください。",
    "디스크 공간이 부족합니다. 공간을 확보한 후 업데이트해 주세요."
  ],
  "檢查更新失敗（{0}：{1}）。原本的 App 保持不變，請稍後再試。": [
    "Checking for updates failed ({0}: {1}). The original app is unchanged. Try again later.",
    "更新の確認に失敗しました（{0}：{1}）。元のアプリは変更されていません。しばらくしてから再試行してください。",
    "업데이트 확인에 실패했습니다({0}: {1}). 기존 앱은 변경되지 않았습니다. 잠시 후 다시 시도해 주세요."
  ],
  "下載更新失敗（{0}：{1}）。原本的 App 保持不變，請稍後再試。": [
    "Downloading the update failed ({0}: {1}). The original app is unchanged. Try again later.",
    "更新のダウンロードに失敗しました（{0}：{1}）。元のアプリは変更されていません。しばらくしてから再試行してください。",
    "업데이트 다운로드에 실패했습니다({0}: {1}). 기존 앱은 변경되지 않았습니다. 잠시 후 다시 시도해 주세요."
  ],
  "準備更新失敗（{0}：{1}）。原本的 App 保持不變，請稍後再試。": [
    "Preparing the update failed ({0}: {1}). The original app is unchanged. Try again later.",
    "更新の準備に失敗しました（{0}：{1}）。元のアプリは変更されていません。しばらくしてから再試行してください。",
    "업데이트 준비에 실패했습니다({0}: {1}). 기존 앱은 변경되지 않았습니다. 잠시 후 다시 시도해 주세요."
  ],
  "安裝更新失敗（{0}：{1}）。原本的 App 保持不變，請稍後再試。": [
    "Installing the update failed ({0}: {1}). The original app is unchanged. Try again later.",
    "更新のインストールに失敗しました（{0}：{1}）。元のアプリは変更されていません。しばらくしてから再試行してください。",
    "업데이트 설치에 실패했습니다({0}: {1}). 기존 앱은 변경되지 않았습니다. 잠시 후 다시 시도해 주세요."
  ],
  "刪除": ["Delete", "削除", "삭제"],
  "刪除自訂底片「{0}」？": ["Delete custom film “{0}”?", "カスタムフィルム「{0}」を削除しますか？", "사용자 지정 필름 ‘{0}’을(를) 삭제할까요?"],
  "刪除後，已套用到照片上的調整會保留。": ["Adjustments already applied to photos will be kept.", "写真に適用済みの調整は保持されます。", "사진에 이미 적용한 조정은 유지됩니다."],
  "選取照片目錄…": [
    "Choose Photo Folder…",
    "写真フォルダを選択…",
    "사진 폴더 선택…"
  ],
  "開啟照片…": [
    "Open Photo…",
    "写真を開く…",
    "사진 열기…"
  ],
  "匯出照片…": [
    "Export Photo…",
    "写真を書き出す…",
    "사진 내보내기…"
  ],
  "設定…": [
    "Settings…",
    "設定…",
    "설정…"
  ],
  "照片": [
    "Photo",
    "写真",
    "사진"
  ],
  "AI 輔助計算": [
    "AI Assistance",
    "AI アシスト",
    "AI 보정"
  ],
  "放大": [
    "Zoom In",
    "拡大",
    "확대"
  ],
  "縮小": [
    "Zoom Out",
    "縮小",
    "축소"
  ],
  "符合視窗": [
    "Fit to Window",
    "ウインドウに合わせる",
    "창에 맞추기"
  ],
  "工作台": [
    "Workspace",
    "作業台",
    "작업 공간"
  ],
  "AI 核心": [
    "AI Models",
    "AI モデル",
    "AI 모델"
  ],
  "底片": [
    "Film",
    "フィルム",
    "필름"
  ],
  "尚未啟動": [
    "Not started",
    "未起動",
    "시작 안 됨"
  ],
  "啟動中": [
    "Starting",
    "起動中",
    "시작 중"
  ],
  "運作中（僅限本機）": [
    "Running (local only)",
    "実行中（ローカルのみ）",
    "실행 중(로컬 전용)"
  ],
  "無法啟動：{0}": [
    "Could not start: {0}",
    "起動できません：{0}",
    "시작할 수 없습니다: {0}"
  ],
  "已停用": [
    "Disabled",
    "無効",
    "비활성화됨"
  ],
  "操作會同步更新 macOS App。匯出預設不覆寫；AI 分析完成前請以 get_state 查詢進度。": [
    "Actions update the macOS app. Export does not overwrite by default; poll get_state until AI analysis completes.",
    "操作は macOS アプリに反映されます。書き出しは既定では上書きしません。AI 解析完了まで get_state で進捗を確認してください。",
    "작업은 macOS 앱에 반영됩니다. 내보내기는 기본적으로 덮어쓰지 않습니다. AI 분석 완료까지 get_state로 진행 상황을 확인하세요."
  ],
  "以「{0}」為基礎儲存的自訂參數。": [
    "Custom settings based on “{0}”.",
    "「{0}」を基に保存したカスタム設定。",
    "“{0}” 기반의 사용자 설정입니다."
  ],
  "自訂底片": [
    "Custom Film",
    "カスタムフィルム",
    "사용자 필름"
  ],
  "原始影像": [
    "Original Image",
    "元の画像",
    "원본 이미지"
  ],
  "場景、主體與整體亮度分析": [
    "Analyze scene, subject and overall brightness",
    "シーン・被写体・全体の明るさを解析",
    "장면, 피사체 및 전체 밝기 분석"
  ],
  "亮部／中調／暗部調整參數": [
    "Adjust highlights, midtones and shadows",
    "ハイライト・中間調・シャドウを調整",
    "밝은 영역, 중간톤 및 어두운 영역 조정"
  ],
  "單張局部動態範圍壓縮曲線": [
    "Compress local dynamic range",
    "局所的なダイナミックレンジを圧縮",
    "영역별 다이내믹 레인지 압축"
  ],
  "風格比例與背景模糊": [
    "Style strength and background blur",
    "スタイル強度と背景ぼかし",
    "스타일 강도 및 배경 흐림"
  ],
  "膚色、美白與磨皮": [
    "Skin tone, brightening and smoothing",
    "肌色・美白・肌の滑らかさ",
    "피부색, 미백 및 피부 보정"
  ],
  "降噪、顆粒與暗角": [
    "Noise reduction, grain and vignette",
    "ノイズ低減・粒子・周辺減光",
    "노이즈 감소, 입자 및 비네팅"
  ],
  "套用參數並產生預覽": [
    "Apply adjustments and generate preview",
    "調整を適用してプレビューを生成",
    "조정 적용 및 미리보기 생성"
  ],
  "写真現像": [
    "FilmDevelop",
    "写真現像",
    "사진 현상"
  ],
  "照片沖洗": [
    "FilmDevelop",
    "写真現像",
    "사진 현상"
  ],
  "關於 {0}": [
    "About {0}",
    "{0}について",
    "{0} 정보"
  ],
  "照片調整暫時無法儲存：{0}": [
    "Photo edits could not be saved: {0}",
    "写真の調整を保存できません：{0}",
    "사진 조정을 저장할 수 없습니다: {0}"
  ],
  "尚未載入任何模型。": [
    "No model loaded.",
    "モデルが読み込まれていません。",
    "불러온 모델이 없습니다."
  ],
  "無效的模型下載網址：{0}": [
    "Invalid model download URL: {0}",
    "モデルのダウンロード URL が無効です：{0}",
    "모델 다운로드 URL이 잘못되었습니다: {0}"
  ],
  "模型下載已取消": [
    "Model download cancelled",
    "モデルのダウンロードをキャンセルしました",
    "모델 다운로드 취소됨"
  ],
  "模型匯入已取消": [
    "Model import cancelled",
    "モデルの読み込みをキャンセルしました",
    "모델 가져오기 취소됨"
  ],
  "尚未安裝可用模型。模型目錄：{0}": [
    "No usable model installed. Model folder: {0}",
    "使用できるモデルがありません。モデルフォルダ：{0}",
    "사용 가능한 모델이 없습니다. 모델 폴더: {0}"
  ],
  "{0} 不是有效的 GGUF 模型檔": [
    "{0} is not a valid GGUF model",
    "{0} は有効な GGUF モデルではありません",
    "{0}은(는) 유효한 GGUF 모델이 아닙니다"
  ],
  "找不到 mmproj 檔案。請同時選取主模型與 mmproj，或確認同一個資料夾內有 mmproj GGUF 檔：{0}": [
    "No mmproj found. Select both the main model and mmproj, or place its mmproj GGUF file in the same folder: {0}",
    "mmproj がありません。主モデルと mmproj を選択するか、同じフォルダに mmproj GGUF を配置してください：{0}",
    "mmproj가 없습니다. 기본 모델과 mmproj를 함께 선택하거나 같은 폴더에 mmproj GGUF를 넣으세요: {0}"
  ],
  "模型下載失敗（HTTP {0}）": [
    "Model download failed (HTTP {0})",
    "モデルのダウンロードに失敗しました（HTTP {0}）",
    "모델 다운로드 실패(HTTP {0})"
  ],
  "模型匯入、下載或目錄掃描正在進行中": [
    "Model import, download or folder scan is in progress",
    "モデルの読み込み・ダウンロード・フォルダ検索中です",
    "모델 가져오기, 다운로드 또는 폴더 검색이 진행 중입니다"
  ],
  "最均衡、推薦使用": [
    "Recommended balance",
    "バランス重視・おすすめ",
    "균형 잡힌 권장 모델"
  ],
  "Gemma 4 · 輕量指令模型": [
    "Gemma 4 · Lightweight instruction model",
    "Gemma 4 · 軽量指示モデル",
    "Gemma 4 · 경량 지시 모델"
  ],
  "Gemma 4 · 指令模型": [
    "Gemma 4 · Instruction model",
    "Gemma 4 · 指示モデル",
    "Gemma 4 · 지시 모델"
  ],
  "已切換模型：{0}": [
    "Model selected: {0}",
    "モデルを切り替えました：{0}",
    "모델 선택됨: {0}"
  ],
  "正在掃描模型目錄…": [
    "Scanning model folder…",
    "モデルフォルダを検索中…",
    "모델 폴더 검색 중…"
  ],
  "未找到 GGUF 主模型或 MLX 視覺模型；請確認所選目錄包含完整權重與設定檔。": [
    "No GGUF main model or MLX vision model found. Check that weights and configuration files are complete.",
    "GGUF 主モデルまたは MLX 視覚モデルがありません。重みと設定ファイルを確認してください。",
    "GGUF 기본 모델 또는 MLX 비전 모델이 없습니다. 가중치와 설정 파일을 확인하세요."
  ],
  "找到 {0} 個主模型，其中 {1} 個可使用。": [
    "Found {0} main models; {1} usable.",
    "主モデル {0} 件、使用可能 {1} 件。",
    "기본 모델 {0}개 발견, {1}개 사용 가능."
  ],
  "正在還原先前選擇的模型目錄；完成前無法分析。": [
    "Restoring the previous model folder. Analysis is unavailable until this finishes.",
    "以前のモデルフォルダを復元中です。完了まで解析できません。",
    "이전 모델 폴더를 복원 중입니다. 완료될 때까지 분석할 수 없습니다."
  ],
  "無法還原模型目錄，請確認磁碟已連接或重新選擇。{0}": [
    "Cannot restore model folder. Connect the disk or select the folder again. {0}",
    "モデルフォルダを復元できません。ディスクを接続するか、再選択してください。{0}",
    "모델 폴더를 복원할 수 없습니다. 디스크를 연결하거나 폴더를 다시 선택하세요. {0}"
  ],
  "無法還原模型目錄，請重新選擇。{0}": [
    "Cannot restore model folder. Select it again. {0}",
    "モデルフォルダを復元できません。再選択してください。{0}",
    "모델 폴더를 복원할 수 없습니다. 다시 선택하세요. {0}"
  ],
  "此目錄無法保存存取權限，重新開啟 App 後需再次選擇。": [
    "Folder access cannot be saved. Select it again after restarting the app.",
    "アクセス権を保存できません。アプリ再起動後に再選択してください。",
    "폴더 접근 권한을 저장할 수 없습니다. 앱을 다시 시작한 후 선택하세요."
  ],
  "{0} 已下載並設為目前模型": [
    "{0} downloaded and selected",
    "{0} をダウンロードして選択しました",
    "{0} 다운로드 및 선택 완료"
  ],
  "目前選取的是單一 MLX 模型資料夾；請以「選取模型目錄」改選上層模型庫，避免將新權重混入原模型。": [
    "A single MLX model folder is selected. Choose its parent model library to avoid mixing new weights with the existing model.",
    "単一の MLX モデルフォルダが選択されています。重みの混在を防ぐため、親のモデルライブラリを選択してください。",
    "단일 MLX 모델 폴더가 선택되어 있습니다. 가중치가 섞이지 않도록 상위 모델 라이브러리를 선택하세요."
  ],
  "{0} 已刪除": [
    "{0} deleted",
    "{0} を削除しました",
    "{0} 삭제됨"
  ],
  "AI 核心已就緒。": [
    "AI engine ready.",
    "AI エンジンの準備ができました。",
    "AI 엔진 준비 완료."
  ],
  "目錄中的模型已不存在，請重新選擇。": [
    "The model no longer exists. Select it again.",
    "モデルが見つかりません。再選択してください。",
    "모델이 더 이상 존재하지 않습니다. 다시 선택하세요."
  ],
  "MLX 視覺模型已就緒。": [
    "MLX vision model ready.",
    "MLX 視覚モデルの準備ができました。",
    "MLX 비전 모델 준비 완료."
  ],
  "GGUF 視覺模型已就緒。": [
    "GGUF vision model ready.",
    "GGUF 視覚モデルの準備ができました。",
    "GGUF 비전 모델 준비 완료."
  ],
  "目前正在處理照片。": [
    "A photo is being processed.",
    "写真を処理中です。",
    "사진을 처리 중입니다."
  ],
  "無法讀取圖片：{0}": [
    "Cannot read image: {0}",
    "画像を読み込めません：{0}",
    "이미지를 읽을 수 없습니다: {0}"
  ],
  "選取的檔案不是可支援的圖片格式。": [
    "The selected image format is unsupported.",
    "選択した画像形式に対応していません。",
    "선택한 이미지 형식은 지원하지 않습니다."
  ],
  "原片": [
    "Original",
    "オリジナル",
    "원본"
  ],
  "自然色彩": [
    "Natural Color",
    "自然な色彩",
    "자연스러운 색상"
  ],
  "日式風格一": [
    "Japanese Color I",
    "和風カラー I",
    "일본 감성 컬러 I"
  ],
  "日式風格二": [
    "Japanese Color II",
    "和風カラー II",
    "일본 감성 컬러 II"
  ],
  "日式黑白強烈": [
    "Japanese Bold B&W",
    "和風・力強い白黒",
    "일본 감성 강한 흑백"
  ],
  "日式標準黑白": [
    "Japanese Standard B&W",
    "和風・標準白黒",
    "일본 감성 표준 흑백"
  ],
  "日式黑白淡雅": [
    "Japanese Soft B&W",
    "和風・柔らかな白黒",
    "일본 감성 부드러운 흑백"
  ],
  "底片 Provia": [
    "Provia Film",
    "Provia フィルム",
    "Provia 필름"
  ],
  "底片 Classic Chrome": [
    "Classic Chrome Film",
    "Classic Chrome フィルム",
    "Classic Chrome 필름"
  ],
  "底片 Classic Neg.": [
    "Classic Neg. Film",
    "Classic Neg. フィルム",
    "Classic Neg. 필름"
  ],
  "保留原始曝光與色調，不套用底片效果": [
    "Keep original exposure and tones without film effects",
    "元の露出と色調を保ち、フィルム効果を適用しません",
    "필름 효과 없이 원래 노출과 색조 유지"
  ],
  "自動修正曝光與白平衡；正常的照片維持原貌": [
    "Automatic exposure and white balance; well-exposed photos stay as they are",
    "露出とホワイトバランスを自動補正。適正な写真はそのまま保ちます",
    "노출과 화이트 밸런스를 자동 보정하며, 정상적인 사진은 그대로 유지합니다"
  ],
  "青藍清透、柔亮空氣感": [
    "Clear cyan and airy highlights",
    "澄んだ青緑と柔らかな明るさ",
    "맑은 청록색과 화사한 밝기"
  ],
  "柔霧高光、淡青暖粉": [
    "Misty highlights, pale cyan and warm pink",
    "霞むハイライト、淡い青緑と暖かなピンク",
    "안개 같은 밝은 영역, 연한 청록과 따뜻한 분홍"
  ],
  "高反差、深黑街拍感": [
    "High contrast and deep street-photography blacks",
    "高コントラストとストリート向けの深い黒",
    "강한 대비와 거리 사진의 깊은 검정"
  ],
  "厚實中調、顆粒稍重": [
    "Rich midtones with heavier grain",
    "豊かな中間調とやや強い粒子",
    "풍부한 중간톤과 강한 입자"
  ],
  "細膩灰階、柔和留白": [
    "Fine grayscale with soft negative space",
    "繊細な階調と柔らかな余白",
    "섬세한 회색조와 부드러운 여백"
  ],
  "中性乾淨、自然飽和": [
    "Clean neutral colors and natural saturation",
    "すっきりした中性色と自然な彩度",
    "깔끔한 중립색과 자연스러운 채도"
  ],
  "低飽和、冷靜紀實": [
    "Muted saturation and cool documentary tones",
    "低彩度でクールなドキュメンタリー調",
    "낮은 채도와 차분한 다큐멘터리 색조"
  ],
  "青綠陰影、柔和負片感": [
    "Cyan-green shadows and soft negative-film tones",
    "青緑のシャドウと柔らかなネガ調",
    "청록색 어두운 영역과 부드러운 네거티브 색조"
  ],
  "白色相紙(細)": [
    "White paper (thin)",
    "白い印画紙（細）",
    "흰 인화지(얇게)"
  ],
  "白色相紙(寬)": [
    "White paper (wide)",
    "白い印画紙（太）",
    "흰 인화지(넓게)"
  ],
  "白色相紙(拍立得)": [
    "White paper (instant)",
    "白い印画紙（インスタント）",
    "흰 인화지(즉석)"
  ],
  "黑色細框": [
    "Thin black border",
    "細い黒枠",
    "얇은 검정 테두리"
  ],
  "復古底片": [
    "Vintage film",
    "レトロフィルム",
    "빈티지 필름"
  ],
  "35 mm 底片": ["35 mm film", "35mm フィルム", "35mm 필름"],
  "留白內框": [
    "Inset border",
    "余白付き内枠",
    "여백 안쪽 테두리"
  ],
  "YYYY年M月D日": [
    "YYYY年M月D日",
    "YYYY年M月D日",
    "YYYY年M月D日"
  ],
  "yyyy年M月d日": [
    "yyyy年M月d日",
    "yyyy年M月d日",
    "yyyy年M月d日"
  ],
  "關閉": [
    "Off",
    "オフ",
    "끔"
  ],
  "原始比例": [
    "Original Ratio",
    "元の比率",
    "원본 비율"
  ],
  "自由裁切": [
    "Free Crop",
    "自由に切り抜く",
    "자유 자르기"
  ],
  "匯出照片": [
    "Export Photo",
    "写真を書き出す",
    "사진 내보내기"
  ],
  "匯出": [
    "Export",
    "書き出す",
    "내보내기"
  ],
  "匯出失敗：{0}": [
    "Export failed: {0}",
    "書き出しに失敗しました：{0}",
    "내보내기 실패: {0}"
  ],
  "{0} 不支援 {1} bit 匯出；可用色深為 {2} bit。": [
    "{0} does not support {1}-bit export. Supported depths: {2} bit.",
    "{0} は {1} bit 出力に対応していません。対応色深度：{2} bit。",
    "{0}은(는) {1}비트 내보내기를 지원하지 않습니다. 지원 색심도: {2}비트."
  ],
  "目前沒有可匯出的照片，或影像仍在處理中。": [
    "No photo to export, or processing is still in progress.",
    "書き出す写真がないか、処理中です。",
    "내보낼 사진이 없거나 처리 중입니다."
  ],
  "輸出檔案已存在；若要覆寫，請指定 overwrite: true。": [
    "The output file exists. Set overwrite: true to replace it.",
    "出力ファイルが存在します。上書きするには overwrite: true を指定してください。",
    "출력 파일이 있습니다. 덮어쓰려면 overwrite: true를 지정하세요."
  ],
  "以原始解析度輸出": [
    "Export at original resolution",
    "元の解像度で書き出す",
    "원본 해상도로 내보내기"
  ],
  "已匯出：{0}": [
    "Exported: {0}",
    "書き出しました：{0}",
    "내보내기 완료: {0}"
  ],
  "檔案格式": [
    "File format",
    "ファイル形式",
    "파일 형식"
  ],
  "色深": [
    "Bit depth",
    "色深度",
    "색심도"
  ],
  "匯出檔案格式": [
    "Export file format",
    "書き出しファイル形式",
    "내보내기 파일 형식"
  ],
  "匯出色深": [
    "Export bit depth",
    "書き出し色深度",
    "내보내기 색심도"
  ],
  "16 bit／色彩通道": [
    "16 bit/channel",
    "16 bit／チャンネル",
    "채널당 16비트"
  ],
  "8 bit／色彩通道": [
    "8 bit/channel",
    "8 bit／チャンネル",
    "채널당 8비트"
  ],
  "{0} 僅支援 8 bit；16 bit 請選 PNG 或 TIFF。": [
    "{0} supports only 8 bit; choose PNG or TIFF for 16 bit.",
    "{0} は 8 bit のみ対応です。16 bit は PNG または TIFF を選んでください。",
    "{0}은(는) 8비트만 지원합니다. 16비트는 PNG 또는 TIFF를 선택하세요."
  ],
  "16 bit 保留細緻色階；8 bit 適合一般分享。": [
    "16 bit preserves fine tonal detail; 8 bit is suited for sharing.",
    "16 bit は繊細な階調を保持し、8 bit は一般的な共有に適しています。",
    "16비트는 섬세한 계조를 보존하며, 8비트는 일반 공유에 적합합니다."
  ],
  "請等目前的處理完成後再開啟照片。": [
    "Wait for processing to finish before opening another photo.",
    "処理が完了してから写真を開いてください。",
    "처리가 완료된 후 사진을 여세요."
  ],
  "開啟照片": [
    "Open Photo",
    "写真を開く",
    "사진 열기"
  ],
  "開啟": [
    "Open",
    "開く",
    "열기"
  ],
  "選取模型目錄": [
    "Choose Model Folder",
    "モデルフォルダを選択",
    "모델 폴더 선택"
  ],
  "選取目錄": [
    "Choose Folder",
    "フォルダを選択",
    "폴더 선택"
  ],
  "掃描 GGUF（主模型＋mmproj）與 MLX 視覺模型資料夾，並將新下載的模型儲存於此目錄。": [
    "Scan GGUF (main model + mmproj) and MLX vision folders, and save new downloads here.",
    "GGUF（主モデル＋mmproj）と MLX 視覚モデルを検索し、新しいモデルをこのフォルダに保存します。",
    "GGUF(기본 모델+mmproj)와 MLX 비전 모델을 검색하고 새 다운로드를 이 폴더에 저장합니다."
  ],
  "請等目前的處理完成後再選取模型目錄。": [
    "Wait for processing to finish before choosing a model folder.",
    "処理が完了してからモデルフォルダを選択してください。",
    "처리가 완료된 후 모델 폴더를 선택하세요."
  ],
  "匯入 AI 模型與視覺編碼器": [
    "Import AI Model and Vision Encoder",
    "AI モデルと視覚エンコーダーを読み込む",
    "AI 모델 및 비전 인코더 가져오기"
  ],
  "匯入": [
    "Import",
    "読み込む",
    "가져오기"
  ],
  "請等目前的處理完成後再匯入模型。": [
    "Wait for processing to finish before importing a model.",
    "処理が完了してからモデルを読み込んでください。",
    "처리가 완료된 후 모델을 가져오세요."
  ],
  "App 已關閉。": [
    "The app is closed.",
    "アプリは終了しています。",
    "앱이 종료되었습니다."
  ],
  "App 正在關閉。": [
    "The app is closing.",
    "アプリを終了中です。",
    "앱 종료 중입니다."
  ],
  "尚未開啟照片。": [
    "No photo is open.",
    "写真が開かれていません。",
    "열린 사진이 없습니다."
  ],
  "目前有照片處理或檔案對話框進行中，請稍後再試。": [
    "Photo processing or a file dialog is active. Try again later.",
    "写真処理またはファイルダイアログが進行中です。後でお試しください。",
    "사진 처리 또는 파일 대화상자가 진행 중입니다. 나중에 다시 시도하세요."
  ],
  "請先選取照片。": [
    "Select a photo first.",
    "先に写真を選択してください。",
    "먼저 사진을 선택하세요."
  ],
  "請先開啟照片並安裝可用的 AI 模型。": [
    "Open a photo and install a usable AI model first.",
    "先に写真を開き、使用可能な AI モデルをインストールしてください。",
    "먼저 사진을 열고 사용 가능한 AI 모델을 설치하세요."
  ],
  "不支援的工具。": [
    "Unsupported tool.",
    "対応していないツールです。",
    "지원하지 않는 도구입니다."
  ],
  "請提供絕對檔案路徑。": [
    "Provide an absolute file path.",
    "絶対ファイルパスを指定してください。",
    "절대 파일 경로를 입력하세요."
  ],
  "MCP 正在更新照片，請稍候。": [
    "MCP is updating the photo. Please wait.",
    "MCP が写真を更新中です。お待ちください。",
    "MCP가 사진을 업데이트 중입니다. 기다려 주세요."
  ],
  "請等目前的處理完成後再操作。": [
    "Wait for processing to finish.",
    "処理の完了をお待ちください。",
    "처리가 완료될 때까지 기다려 주세요."
  ],
  "已複製 MCP 連線設定（包含存取權杖）。": [
    "MCP connection settings copied (including access token).",
    "MCP 接続設定をコピーしました（アクセストークンを含む）。",
    "MCP 연결 설정을 복사했습니다(접근 토큰 포함)."
  ],
  "請輸入模型名稱或 Hugging Face repository。": [
    "Enter a model name or Hugging Face repository.",
    "モデル名または Hugging Face リポジトリを入力してください。",
    "모델 이름 또는 Hugging Face 저장소를 입력하세요."
  ],
  "正在取消，等待目前運算結束": [
    "Cancelling; waiting for current computation",
    "キャンセル中・現在の計算の終了を待機",
    "취소 중, 현재 계산 종료 대기"
  ],
  "偵測主體並準備預覽": [
    "Detecting subject and preparing preview",
    "被写体を検出してプレビューを準備中",
    "피사체 감지 및 미리보기 준비 중"
  ],
  "計算完成": [
    "Calculation complete",
    "計算完了",
    "계산 완료"
  ],
  "AI 分析完成。": [
    "AI analysis complete.",
    "AI 解析が完了しました。",
    "AI 분석 완료."
  ],
  "已取消 AI 分析，照片未變更。": [
    "AI analysis cancelled. Photo unchanged.",
    "AI 解析をキャンセルしました。写真は変更されていません。",
    "AI 분석을 취소했습니다. 사진은 변경되지 않았습니다."
  ],
  "無法編碼輸出圖片。": [
    "Cannot encode output image.",
    "出力画像をエンコードできません。",
    "출력 이미지를 인코딩할 수 없습니다."
  ],
  "儲存自訂底片": [
    "Save Custom Film",
    "カスタムフィルムを保存",
    "사용자 필름 저장"
  ],
  "為目前的調整參數命名，之後即可從底片庫套用。": [
    "Name these adjustments to apply them later from the film library.",
    "調整に名前を付けて、後でフィルムライブラリから適用できます。",
    "이 조정에 이름을 지정하면 나중에 필름 라이브러리에서 적용할 수 있습니다."
  ],
  "底片名稱": [
    "Film name",
    "フィルム名",
    "필름 이름"
  ],
  "儲存": [
    "Save",
    "保存",
    "저장"
  ],
  "取消": [
    "Cancel",
    "キャンセル",
    "취소"
  ],
  "已儲存「{0}」。": [
    "Saved “{0}”.",
    "「{0}」を保存しました。",
    "“{0}” 저장 완료."
  ],
  "請使用彩色照片取樣白平衡。": [
    "Use a color photo to sample white balance.",
    "ホワイトバランスのサンプリングにはカラー写真を使用してください。",
    "화이트 밸런스 샘플링에는 컬러 사진을 사용하세요."
  ],
  "請先提高風格強度，再取樣白平衡。": [
    "Increase style strength before sampling white balance.",
    "スタイル強度を上げてからホワイトバランスを採取してください。",
    "스타일 강도를 높인 후 화이트 밸런스를 샘플링하세요."
  ],
  "此處過暗或已過曝，請改選灰色或白色區域。": [
    "This area is too dark or overexposed. Choose a gray or white area.",
    "この部分は暗すぎるか白飛びしています。グレーまたは白の部分を選んでください。",
    "이 영역은 너무 어둡거나 과노출되었습니다. 회색 또는 흰색 영역을 선택하세요."
  ],
  "{0} 已恢復預設值。": [
    "{0} reset to defaults.",
    "{0} を既定値に戻しました。",
    "{0} 기본값 복원 완료."
  ],
  "Prompt 已更新。": [
    "Prompt updated.",
    "Prompt を更新しました。",
    "프롬프트 업데이트 완료."
  ],
  "Prompt 已還原。": [
    "Prompt restored.",
    "Prompt を復元しました。",
    "프롬프트 복원 완료."
  ],
  "匯入目前照片／風格的線性色彩校準 JSON": [
    "Import linear color calibration JSON for this photo/style",
    "この写真／スタイルの線形色校正 JSON を読み込む",
    "이 사진/스타일의 선형 색상 보정 JSON 가져오기"
  ],
  "校準檔不得超過 64 KB。": [
    "Calibration file must not exceed 64 KB.",
    "校正ファイルは 64 KB 以下にしてください。",
    "보정 파일은 64KB 이하여야 합니다."
  ],
  "無法記住這張照片。": [
    "Cannot remember this photo.",
    "この写真を記憶できません。",
    "이 사진을 기억할 수 없습니다."
  ],
  "無法記住這張照片：{0}": [
    "Cannot remember this photo: {0}",
    "この写真を記憶できません：{0}",
    "이 사진을 기억할 수 없습니다: {0}"
  ],
  "尚未安裝可用 AI 核心。模型目錄：{0}": [
    "No usable AI engine installed. Model folder: {0}",
    "使用できる AI エンジンがありません。モデルフォルダ：{0}",
    "사용 가능한 AI 엔진이 없습니다. 모델 폴더: {0}"
  ],
  "無法載入 AI 核心：{0}。{1}": [
    "Cannot load AI engine: {0}. {1}",
    "AI エンジンを読み込めません：{0}。{1}",
    "AI 엔진을 불러올 수 없습니다: {0}. {1}"
  ],
  "缺少對應的 mmproj：{0}": [
    "Matching mmproj missing: {0}",
    "対応する mmproj がありません：{0}",
    "일치하는 mmproj 누락: {0}"
  ],
  "無法載入 mmproj：{0}": [
    "Cannot load mmproj: {0}",
    "mmproj を読み込めません：{0}",
    "mmproj를 불러올 수 없습니다: {0}"
  ],
  "無法建立 LLM 推論環境": [
    "Cannot create LLM inference context",
    "LLM 推論環境を作成できません",
    "LLM 추론 환경을 만들 수 없습니다"
  ],
  "無法準備圖片給 LLM": [
    "Cannot prepare image for LLM",
    "LLM 用の画像を準備できません",
    "LLM용 이미지를 준비할 수 없습니다"
  ],
  "LLM 無法解讀圖片": [
    "LLM cannot interpret the image",
    "LLM が画像を解釈できません",
    "LLM이 이미지를 해석할 수 없습니다"
  ],
  "圖片 tokenization 失敗：{0}": [
    "Image tokenization failed: {0}",
    "画像のトークン化に失敗しました：{0}",
    "이미지 토큰화 실패: {0}"
  ],
  "LLM 產生參數失敗": [
    "LLM failed to generate parameters",
    "LLM のパラメータ生成に失敗しました",
    "LLM 매개변수 생성 실패"
  ],
  "無法建立 AI 參數輸出格式，照片未變更。": [
    "Cannot create AI output format. Photo unchanged.",
    "AI 出力形式を作成できません。写真は変更されていません。",
    "AI 출력 형식을 만들 수 없습니다. 사진은 변경되지 않았습니다."
  ],
  "提示詞含有 NUL 控制字元，無法完整傳送給 AI。請移除該字元後再試，照片未變更。": [
    "The prompt contains a NUL character. Remove it and retry. Photo unchanged.",
    "Prompt に NUL 文字が含まれています。削除して再試行してください。写真は変更されていません。",
    "프롬프트에 NUL 문자가 있습니다. 제거 후 다시 시도하세요. 사진은 변경되지 않았습니다."
  ],
  "提示詞與圖片需要 {0} 個 token，超過可用的 {1} 個 token。請縮短自訂提示詞。": [
    "Prompt and image need {0} tokens; only {1} available. Shorten the prompt.",
    "Prompt と画像に {0} トークン必要ですが、使用可能なのは {1} です。Prompt を短くしてください。",
    "프롬프트와 이미지에 {0}개 토큰이 필요하지만 {1}개만 사용 가능합니다. 프롬프트를 줄이세요."
  ],
  "AI 回傳內容不是可解析的風格參數，照片未變更。請重試或調整提示詞。\n{0}": [
    "AI returned invalid adjustment parameters. Photo unchanged. Retry or edit the prompt.\n{0}",
    "AI の調整パラメータを解析できません。写真は変更されていません。再試行するか Prompt を修正してください。\n{0}",
    "AI 조정 매개변수를 해석할 수 없습니다. 사진은 변경되지 않았습니다. 다시 시도하거나 프롬프트를 수정하세요.\n{0}"
  ],
  "已嘗試 GPU、CPU 與 non-mmap 載入仍失敗；可能是模型架構不受目前 llama.cpp 支援、檔案不完整，或裝置記憶體不足。": [
    "GPU, CPU and non-mmap loading failed. The model may be unsupported, incomplete, or too large for available memory.",
    "GPU・CPU・non-mmap の読み込みに失敗しました。未対応モデル、不完全なファイル、メモリ不足の可能性があります。",
    "GPU, CPU, non-mmap 불러오기가 실패했습니다. 미지원 모델, 불완전한 파일 또는 메모리 부족일 수 있습니다."
  ],
  "尚未選擇模型目錄。": [
    "No model folder selected.",
    "モデルフォルダが選択されていません。",
    "선택된 모델 폴더가 없습니다."
  ],
  "無法讀取選擇的模型目錄。請重新選擇可讀取的資料夾。": [
    "Cannot read model folder. Select a readable folder.",
    "モデルフォルダを読み込めません。読み取り可能なフォルダを選択してください。",
    "모델 폴더를 읽을 수 없습니다. 읽기 가능한 폴더를 선택하세요."
  ],
  "模型目錄掃描已取消。": [
    "Model folder scan cancelled.",
    "モデルフォルダの検索をキャンセルしました。",
    "모델 폴더 검색을 취소했습니다."
  ],
  "這個模型不在目前的模型清單中，請重新掃描目錄。": [
    "Model not in the current list. Scan the folder again.",
    "モデルが現在の一覧にありません。フォルダを再検索してください。",
    "현재 목록에 모델이 없습니다. 폴더를 다시 검색하세요."
  ],
  "同資料夾有多個 mmproj，無法確定配對。請保留單一 mmproj 或使用與主模型相同的名稱。": [
    "Multiple mmproj files found. Keep one or use the same base name as the main model.",
    "複数の mmproj があります。1 つにするか主モデルと同じ名前にしてください。",
    "mmproj 파일이 여러 개입니다. 하나만 남기거나 기본 모델과 같은 이름을 사용하세요."
  ],
  "目錄中的模型由原資料夾管理，App 不會刪除這些檔案。": [
    "These models are managed in their source folder; the app does not delete them.",
    "これらのモデルは元フォルダで管理され、アプリからは削除されません。",
    "이 모델은 원본 폴더에서 관리되며 앱에서 삭제하지 않습니다."
  ],
  "可直接使用": [
    "Ready to use",
    "使用可能",
    "사용 가능"
  ],
  "MLX 視覺模型，可直接使用": [
    "MLX vision model, ready to use",
    "MLX 視覚モデル・使用可能",
    "MLX 비전 모델, 사용 가능"
  ],
  "尚未選取可用的 MLX 視覺模型。": [
    "No usable MLX vision model selected.",
    "使用可能な MLX 視覚モデルが選択されていません。",
    "사용 가능한 MLX 비전 모델이 선택되지 않았습니다."
  ],
  "MLX Metal 函式庫缺失，請重新建置執行核心。": [
    "MLX Metal library missing. Rebuild the runtime.",
    "MLX Metal ライブラリがありません。実行環境を再ビルドしてください。",
    "MLX Metal 라이브러리가 없습니다. 런타임을 다시 빌드하세요."
  ],
  "MLX 分析失敗，照片未變更。{0}": [
    "MLX analysis failed. Photo unchanged. {0}",
    "MLX 解析に失敗しました。写真は変更されていません。{0}",
    "MLX 분석 실패. 사진은 변경되지 않았습니다. {0}"
  ],
  "MLX 分析超過 5 分鐘，已停止運算，照片未變更。": [
    "MLX analysis exceeded 5 minutes and was stopped. Photo unchanged.",
    "MLX 解析が 5 分を超えたため停止しました。写真は変更されていません。",
    "MLX 분석이 5분을 초과해 중지되었습니다. 사진은 변경되지 않았습니다."
  ],
  "MLX 回傳內容超過安全長度，已停止運算，照片未變更。": [
    "MLX output exceeded the safety limit and was stopped. Photo unchanged.",
    "MLX 出力が安全上限を超えたため停止しました。写真は変更されていません。",
    "MLX 출력이 안전 한도를 초과해 중지되었습니다. 사진은 변경되지 않았습니다."
  ],
  "本機執行核心未回傳有效結果。": [
    "Local runtime returned no valid result.",
    "ローカル実行環境から有効な結果が返されませんでした。",
    "로컬 런타임에서 유효한 결과를 반환하지 않았습니다."
  ],
  "MLX 已就緒": [
    "MLX ready",
    "MLX 準備完了",
    "MLX 준비 완료"
  ],
  "尚未建置 MLX 執行環境；請以 run.command 啟動專案完成安裝。": [
    "MLX runtime not built. Launch with run.command to install it.",
    "MLX 実行環境がありません。run.command で起動してインストールしてください。",
    "MLX 런타임이 없습니다. run.command로 실행하여 설치하세요."
  ],
  "搜尋模型名稱，或貼上 Hugging Face 的 owner/repository。": [
    "Search models or paste a Hugging Face owner/repository.",
    "モデルを検索するか Hugging Face の owner/repository を貼り付けてください。",
    "모델을 검색하거나 Hugging Face owner/repository를 붙여 넣으세요."
  ],
  "沒有找到模型；可直接輸入 repository 位址。": [
    "No models found. Enter a repository URL directly.",
    "モデルがありません。リポジトリ URL を直接入力できます。",
    "모델을 찾지 못했습니다. 저장소 URL을 직접 입력하세요."
  ],
  "選擇一個模型以查看下載檔案。": [
    "Select a model to view its files.",
    "モデルを選択してファイルを表示します。",
    "모델을 선택하여 파일을 확인하세요."
  ],
  "將下載完整 MLX 模型與影像處理、分詞設定。": [
    "Downloads the complete MLX model, image processor and tokenizer configuration.",
    "MLX モデル、画像処理、トークナイザー設定を一式ダウンロードします。",
    "MLX 모델, 이미지 처리기 및 토크나이저 설정을 모두 다운로드합니다."
  ],
  "請選擇 GGUF 主模型及相容的 mmproj。": [
    "Select a GGUF main model and compatible mmproj.",
    "GGUF 主モデルと対応する mmproj を選択してください。",
    "GGUF 기본 모델과 호환되는 mmproj를 선택하세요."
  ],
  "已取消查詢。": [
    "Query cancelled.",
    "検索をキャンセルしました。",
    "검색 취소됨."
  ],
  "正在查詢 Hugging Face…": [
    "Querying Hugging Face…",
    "Hugging Face を検索中…",
    "Hugging Face 검색 중…"
  ],
  "請先查詢模型 repository": [
    "Look up a model repository first",
    "先にモデルリポジトリを検索してください",
    "먼저 모델 저장소를 검색하세요"
  ],
  "請輸入 owner/model，或 https://huggingface.co/owner/model。": [
    "Enter owner/model or https://huggingface.co/owner/model.",
    "owner/model または https://huggingface.co/owner/model を入力してください。",
    "owner/model 또는 https://huggingface.co/owner/model을 입력하세요."
  ],
  "模型檔案路徑無效：{0}": [
    "Invalid model file path: {0}",
    "モデルファイルのパスが無効です：{0}",
    "잘못된 모델 파일 경로: {0}"
  ],
  "Hugging Face 回應無效：{0}": [
    "Invalid Hugging Face response: {0}",
    "Hugging Face の応答が無効です：{0}",
    "잘못된 Hugging Face 응답: {0}"
  ],
  "Hugging Face 下載失敗（HTTP {0}）。": [
    "Hugging Face download failed (HTTP {0}).",
    "Hugging Face ダウンロードに失敗しました（HTTP {0}）。",
    "Hugging Face 다운로드 실패(HTTP {0})."
  ],
  "模型檔案不完整：{0}": [
    "Incomplete model file: {0}",
    "モデルファイルが不完全です：{0}",
    "불완전한 모델 파일: {0}"
  ],
  "目的模型資料夾已存在，請選擇新的下載位置。": [
    "Destination folder already exists. Choose another location.",
    "保存先フォルダが存在します。別の場所を選択してください。",
    "대상 폴더가 이미 있습니다. 다른 위치를 선택하세요."
  ],
  "模型下載已取消。": [
    "Model download cancelled.",
    "モデルのダウンロードをキャンセルしました。",
    "모델 다운로드를 취소했습니다."
  ],
  "缺少固定版本或檔案清單": [
    "Missing revision or file list",
    "固定リビジョンまたはファイル一覧がありません",
    "고정 리비전 또는 파일 목록 누락"
  ],
  "重複檔案": [
    "Duplicate file",
    "ファイルが重複しています",
    "중복 파일"
  ],
  "檔案大小無效": [
    "Invalid file size",
    "ファイルサイズが無効です",
    "잘못된 파일 크기"
  ],
  "缺少根目錄 config.json": [
    "Missing root config.json",
    "ルートの config.json がありません",
    "루트 config.json 누락"
  ],
  "照片分析需要含 vision_config 的視覺模型": [
    "Photo analysis requires a vision model with vision_config",
    "写真解析には vision_config を持つ視覚モデルが必要です",
    "사진 분석에는 vision_config가 있는 비전 모델이 필요합니다"
  ],
  "safetensors index 無效": [
    "Invalid safetensors index",
    "safetensors インデックスが無効です",
    "잘못된 safetensors 인덱스"
  ],
  "缺少 model.safetensors 或完整分片 index": [
    "Missing model.safetensors or complete shard index",
    "model.safetensors または完全な分割インデックスがありません",
    "model.safetensors 또는 전체 분할 인덱스 누락"
  ],
  "缺少 tokenizer 與 tokenizer_config.json": [
    "Missing tokenizer or tokenizer_config.json",
    "tokenizer または tokenizer_config.json がありません",
    "tokenizer 또는 tokenizer_config.json 누락"
  ],
  "缺少視覺 processor 設定": [
    "Missing vision processor configuration",
    "視覚 processor 設定がありません",
    "비전 processor 설정 누락"
  ],
  "請選擇 GGUF 主模型": [
    "Select a GGUF main model",
    "GGUF 主モデルを選択してください",
    "GGUF 기본 모델을 선택하세요"
  ],
  "指定的 mmproj 不存在": [
    "Selected mmproj does not exist",
    "指定した mmproj がありません",
    "선택한 mmproj가 없습니다"
  ],
  "找不到視覺 mmproj": [
    "Vision mmproj not found",
    "視覚 mmproj がありません",
    "비전 mmproj를 찾을 수 없습니다"
  ],
  "有多個 mmproj，請明確選擇配對檔案": [
    "Multiple mmproj files; select the matching file",
    "mmproj が複数あります。対応ファイルを選択してください",
    "mmproj가 여러 개입니다. 일치하는 파일을 선택하세요"
  ],
  "GGUF 分片數量無效": [
    "Invalid GGUF shard count",
    "GGUF 分割数が無効です",
    "잘못된 GGUF 분할 수"
  ],
  "非 HTTP 回應": [
    "Non-HTTP response",
    "HTTP 応答ではありません",
    "HTTP 응답이 아님"
  ],
  "檔案清單過大": [
    "File list too large",
    "ファイル一覧が大きすぎます",
    "파일 목록이 너무 큼"
  ],
  "無法讀取 MLX 模型：{0}": [
    "Cannot read MLX model: {0}",
    "MLX モデルを読み込めません：{0}",
    "MLX 모델을 읽을 수 없습니다: {0}"
  ],
  "此模型不是目前支援的 MLX 視覺語言模型。": [
    "This MLX vision-language model is unsupported.",
    "この MLX 視覚言語モデルには対応していません。",
    "이 MLX 시각 언어 모델은 지원하지 않습니다."
  ],
  "模型缺少 vision_config，純文字模型無法分析照片。": [
    "Missing vision_config. Text-only models cannot analyze photos.",
    "vision_config がありません。テキスト専用モデルでは写真を解析できません。",
    "vision_config가 없습니다. 텍스트 전용 모델은 사진을 분석할 수 없습니다."
  ],
  "{0} 缺少影像處理器設定。": [
    "{0} is missing image processor configuration.",
    "{0} に画像処理器の設定がありません。",
    "{0}에 이미지 처리기 설정이 없습니다."
  ],
  "影像處理器 {0} 與 {1} 模型不相容。": [
    "Image processor {0} is incompatible with model {1}.",
    "画像処理器 {0} はモデル {1} と互換性がありません。",
    "이미지 처리기 {0}은(는) 모델 {1}과 호환되지 않습니다."
  ],
  "tokenizer_config.json 是空的。": [
    "tokenizer_config.json is empty.",
    "tokenizer_config.json が空です。",
    "tokenizer_config.json이 비어 있습니다."
  ],
  "tokenizer.json 缺少有效的分詞器或詞彙表。": [
    "tokenizer.json lacks a valid tokenizer or vocabulary.",
    "tokenizer.json に有効なトークナイザーまたは語彙がありません。",
    "tokenizer.json에 유효한 토크나이저 또는 어휘가 없습니다."
  ],
  "找不到 MLX safetensors 權重檔。": [
    "MLX safetensors weights not found.",
    "MLX safetensors の重みがありません。",
    "MLX safetensors 가중치를 찾을 수 없습니다."
  ],
  "模型分片索引缺少有效的 weight_map。": [
    "Shard index lacks a valid weight_map.",
    "分割インデックスに有効な weight_map がありません。",
    "분할 인덱스에 유효한 weight_map이 없습니다."
  ],
  "索引包含非 safetensors 權重：{0}": [
    "Index contains non-safetensors weights: {0}",
    "インデックスに safetensors 以外の重みがあります：{0}",
    "인덱스에 safetensors가 아닌 가중치가 있습니다: {0}"
  ],
  "MLX 權重分片與索引不一致，請確認所有分片已完整下載，且未混入其他模型。": [
    "MLX shards do not match the index. Download all shards and remove weights from other models.",
    "MLX 分割ファイルとインデックスが一致しません。全分割ファイルを揃え、他モデルの重みを除いてください。",
    "MLX 분할 파일과 인덱스가 일치하지 않습니다. 모든 분할 파일을 받고 다른 모델의 가중치를 제거하세요."
  ],
  "分片模型缺少 model.safetensors.index.json，無法確認下載完整性。": [
    "Missing model.safetensors.index.json; download completeness cannot be verified.",
    "model.safetensors.index.json がなく、ダウンロードの完全性を確認できません。",
    "model.safetensors.index.json이 없어 다운로드 완전성을 확인할 수 없습니다."
  ],
  "模型分片含有重複權重。": [
    "Duplicate weights in model shards.",
    "分割ファイルに重みの重複があります。",
    "모델 분할 파일에 중복 가중치가 있습니다."
  ],
  "{0} 的權重內容與分片索引不符。": [
    "{0} weights do not match the shard index.",
    "{0} の重みが分割インデックスと一致しません。",
    "{0} 가중치가 분할 인덱스와 일치하지 않습니다."
  ],
  "分片索引列出的部分權重不存在，模型下載不完整。": [
    "Indexed weights are missing. Model download is incomplete.",
    "インデックスにある重みが欠けています。モデルのダウンロードが不完全です。",
    "인덱스의 가중치가 누락되었습니다. 모델 다운로드가 불완전합니다."
  ],
  "模型沒有視覺編碼器權重，無法分析照片。": [
    "No vision encoder weights; cannot analyze photos.",
    "視覚エンコーダーの重みがなく、写真を解析できません。",
    "비전 인코더 가중치가 없어 사진을 분석할 수 없습니다."
  ],
  "請選擇本機 MLX 模型目錄。": [
    "Select a local MLX model folder.",
    "ローカルの MLX モデルフォルダを選択してください。",
    "로컬 MLX 모델 폴더를 선택하세요."
  ],
  "MLX 模型路徑不是目錄。": [
    "MLX model path is not a directory.",
    "MLX モデルのパスがフォルダではありません。",
    "MLX 모델 경로가 폴더가 아닙니다."
  ],
  "模型包含不合法的檔案路徑：{0}": [
    "Invalid path in model: {0}",
    "モデルに無効なパスがあります：{0}",
    "모델 내 잘못된 경로: {0}"
  ],
  "模型檔案的符號連結超出所選目錄：{0}": [
    "Model symlink points outside the selected folder: {0}",
    "モデルのリンクが選択フォルダ外を指しています：{0}",
    "모델 심볼릭 링크가 선택한 폴더 밖을 가리킵니다: {0}"
  ],
  "模型缺少必要檔案：{0}": [
    "Required model file missing: {0}",
    "必要なモデルファイルがありません：{0}",
    "필수 모델 파일 누락: {0}"
  ],
  "{0} 超過合理的設定檔大小。": [
    "{0} exceeds the configuration size limit.",
    "{0} が設定ファイルのサイズ上限を超えています。",
    "{0}이(가) 설정 파일 크기 제한을 초과합니다."
  ],
  "{0} 不是有效的 JSON 設定檔，可能尚未下載完成。": [
    "{0} is not valid JSON; the download may be incomplete.",
    "{0} は有効な JSON ではありません。ダウンロード未完了の可能性があります。",
    "{0}은(는) 유효한 JSON이 아닙니다. 다운로드가 불완전할 수 있습니다."
  ],
  "無法讀取 MLX 模型目錄。": [
    "Cannot read MLX model folder.",
    "MLX モデルフォルダを読み込めません。",
    "MLX 모델 폴더를 읽을 수 없습니다."
  ],
  "權重檔超出所選模型目錄。": [
    "Weights file is outside the selected model folder.",
    "重みファイルが選択モデルフォルダの外にあります。",
    "가중치 파일이 선택한 모델 폴더 밖에 있습니다."
  ],
  "模型目錄包含過多檔案，請直接選擇單一模型目錄。": [
    "Too many files. Select a single model folder.",
    "ファイルが多すぎます。単一のモデルフォルダを選択してください。",
    "파일이 너무 많습니다. 단일 모델 폴더를 선택하세요."
  ],
  "模型含有超出所選目錄的符號連結：{0}": [
    "Model contains a symlink outside the selected folder: {0}",
    "モデルに選択フォルダ外へのリンクがあります：{0}",
    "모델에 선택한 폴더 외부로의 심볼릭 링크가 있습니다: {0}"
  ],
  "{0} 權重檔頭不完整。": [
    "{0} weights header is incomplete.",
    "{0} の重みヘッダーが不完全です。",
    "{0} 가중치 헤더가 불완전합니다."
  ],
  "{0} 不是有效的 safetensors 權重，或下載尚未完成。": [
    "{0} is not valid safetensors or has not finished downloading.",
    "{0} は有効な safetensors ではないか、ダウンロード未完了です。",
    "{0}은(는) 유효한 safetensors가 아니거나 다운로드가 완료되지 않았습니다."
  ],
  "{0} 的權重欄位或資料範圍不完整。": [
    "{0} has incomplete weight fields or data ranges.",
    "{0} の重みフィールドまたはデータ範囲が不完全です。",
    "{0}의 가중치 필드 또는 데이터 범위가 불완전합니다."
  ],
  "{0} 的權重維度無效。": [
    "{0} has invalid weight dimensions.",
    "{0} の重みの次元が無効です。",
    "{0}의 가중치 차원이 잘못되었습니다."
  ],
  "{0} 的權重維度過大。": [
    "{0} weight dimensions are too large.",
    "{0} の重みの次元が大きすぎます。",
    "{0}의 가중치 차원이 너무 큽니다."
  ],
  "{0} 的權重大小與維度不符。": [
    "{0} weight size does not match its dimensions.",
    "{0} の重みサイズと次元が一致しません。",
    "{0}의 가중치 크기와 차원이 일치하지 않습니다."
  ],
  "{0} 沒有任何權重資料。": [
    "{0} contains no weight data.",
    "{0} に重みデータがありません。",
    "{0}에 가중치 데이터가 없습니다."
  ],
  "{0} 的權重資料重疊或缺漏。": [
    "{0} has overlapping or missing weight data.",
    "{0} の重みデータが重複または欠落しています。",
    "{0}의 가중치 데이터가 겹치거나 누락되었습니다."
  ],
  "{0} 的權重檔案大小不符，請重新下載。": [
    "{0} weights file size is incorrect. Download again.",
    "{0} の重みファイルサイズが不正です。再ダウンロードしてください。",
    "{0} 가중치 파일 크기가 잘못되었습니다. 다시 다운로드하세요."
  ],
  "單次下載不可混合 GGUF 與 MLX 權重": [
    "Cannot mix GGUF and MLX weights in one download",
    "1 回のダウンロードで GGUF と MLX の重みは混在できません",
    "한 번에 GGUF와 MLX 가중치를 함께 다운로드할 수 없습니다"
  ],
  "照片模型需要一個 GGUF 主模型與一個 mmproj": [
    "Photo models require one GGUF main model and one mmproj",
    "写真モデルには GGUF 主モデルと mmproj が 1 つずつ必要です",
    "사진 모델에는 GGUF 기본 모델과 mmproj가 각각 하나씩 필요합니다"
  ],
  "重複目的檔案：{0}": [
    "Duplicate destination file: {0}",
    "保存先ファイルが重複しています：{0}",
    "중복 대상 파일: {0}"
  ],
  "下載目錄不存在或無法寫入，請確認磁碟已連接並重新選擇目錄": [
    "Download folder is missing or not writable. Connect the disk and choose the folder again.",
    "保存先がないか書き込めません。ディスクを接続してフォルダを再選択してください。",
    "다운로드 폴더가 없거나 쓸 수 없습니다. 디스크를 연결하고 폴더를 다시 선택하세요."
  ],
  "{0} 大小超出清單": [
    "{0} exceeds the listed size",
    "{0} が一覧のサイズを超えています",
    "{0}이(가) 표시된 크기를 초과합니다"
  ],
  "{0} 大小不符": [
    "{0} size mismatch",
    "{0} のサイズが一致しません",
    "{0} 크기 불일치"
  ],
  "缺少暫存目錄": [
    "Temporary folder missing",
    "一時フォルダがありません",
    "임시 폴더 누락"
  ],
  "自訂底片資料無法讀取。": [
    "Cannot read custom film data.",
    "カスタムフィルムのデータを読み込めません。",
    "사용자 필름 데이터를 읽을 수 없습니다."
  ],
  "請輸入 1～80 個字的底片名稱。": [
    "Enter a film name of 1–80 characters.",
    "フィルム名を 1～80 文字で入力してください。",
    "필름 이름을 1~80자로 입력하세요."
  ],
  "已有同名的自訂底片，請使用其他名稱。": [
    "A custom film with this name exists. Choose another name.",
    "同名のカスタムフィルムがあります。別の名前を入力してください。",
    "같은 이름의 사용자 필름이 있습니다. 다른 이름을 사용하세요."
  ],
  "GitHub 最新版本的版本號格式不符，請使用 v1.YY.MMdd-build-HHmm。": [
    "Invalid GitHub release version. Use v1.YY.MMdd-build-HHmm.",
    "GitHub Release のバージョン形式が不正です。v1.YY.MMdd-build-HHmm を使用してください。",
    "GitHub 릴리스 버전 형식이 잘못되었습니다. v1.YY.MMdd-build-HHmm을 사용하세요."
  ],
  "新版尚未提供完整的 Apple Silicon 安裝檔，請稍後再試。": [
    "A complete Apple Silicon installer is not available yet. Try later.",
    "Apple Silicon 用の完全なインストーラーはまだありません。後でお試しください。",
    "완전한 Apple Silicon 설치 파일이 아직 없습니다. 나중에 다시 시도하세요."
  ],
  "請先將 App 移到可寫入的「應用程式」資料夾，再從那裡開啟並更新。": [
    "Move the app to a writable Applications folder, then open it there to update.",
    "書き込み可能なアプリケーションフォルダに移動し、そこから起動して更新してください。",
    "앱을 쓰기 가능한 응용 프로그램 폴더로 옮긴 후 실행하여 업데이트하세요."
  ],
  "安裝檔驗證失敗，請重新下載。": [
    "Installer verification failed. Download again.",
    "インストーラーの検証に失敗しました。再ダウンロードしてください。",
    "설치 파일 검증에 실패했습니다. 다시 다운로드하세요."
  ],
  "照片沖洗.app": [
    "照片沖洗.app",
    "照片沖洗.app",
    "照片沖洗.app"
  ],
  "無法辨識目前 App。": [
    "Cannot identify the current app.",
    "現在のアプリを識別できません。",
    "현재 앱을 식별할 수 없습니다."
  ],
  "新版 App 的開發者簽章不符，已停止更新。": [
    "Developer signatures do not match. Update stopped.",
    "開発者の署名が一致しないため、更新を停止しました。",
    "개발자 서명이 일치하지 않아 업데이트를 중지했습니다."
  ],
  "安裝檔的 App 格式不正確。": [
    "Invalid app format in installer.",
    "インストーラー内のアプリ形式が不正です。",
    "설치 파일의 앱 형식이 잘못되었습니다."
  ],
  "安裝檔的 App 或版本與 Release 不符。": [
    "Installer app or version does not match the release.",
    "インストーラーのアプリまたはバージョンが Release と一致しません。",
    "설치 파일의 앱 또는 버전이 릴리스와 일치하지 않습니다."
  ],
  "此版本需要 macOS {0} 或更新版本。": [
    "Requires macOS {0} or later.",
    "macOS {0} 以降が必要です。",
    "macOS {0} 이상이 필요합니다."
  ],
  "此安裝檔不支援 Apple Silicon。": [
    "This installer does not support Apple Silicon.",
    "このインストーラーは Apple Silicon に対応していません。",
    "이 설치 파일은 Apple Silicon을 지원하지 않습니다."
  ],
  "無法讀取安裝檔資訊。": [
    "Cannot read installer information.",
    "インストーラー情報を読み込めません。",
    "설치 파일 정보를 읽을 수 없습니다."
  ],
  "更新準備失敗，原本的 App 保持不變。請重新下載或手動安裝。": [
    "Update preparation failed. Original app unchanged. Download again or install manually.",
    "更新準備に失敗しました。元のアプリは変更されていません。再ダウンロードするか手動でインストールしてください。",
    "업데이트 준비에 실패했습니다. 원래 앱은 유지됩니다. 다시 다운로드하거나 수동 설치하세요."
  ],
  "正在檢查更新": [
    "Checking for updates",
    "更新を確認中",
    "업데이트 확인 중"
  ],
  "正在連線至 GitHub…": [
    "Connecting to GitHub…",
    "GitHub に接続中…",
    "GitHub 연결 중…"
  ],
  "無法辨識目前版本，請先安裝正式版本。": [
    "Cannot identify current version. Install an official build first.",
    "現在のバージョンを識別できません。正式版をインストールしてください。",
    "현재 버전을 식별할 수 없습니다. 먼저 정식 버전을 설치하세요."
  ],
  "目前尚無可下載的公開版本。請確認 GitHub 儲存庫已公開，並已發布 Release。": [
    "No public release available. Check that the repository and release are public.",
    "公開版がありません。リポジトリと Release が公開されているか確認してください。",
    "공개 릴리스가 없습니다. 저장소와 릴리스가 공개되어 있는지 확인하세요."
  ],
  "GitHub 暫時限制查詢次數，請稍後再試。": [
    "GitHub rate limit reached. Try again later.",
    "GitHub のリクエスト制限に達しました。後でお試しください。",
    "GitHub 요청 한도에 도달했습니다. 나중에 다시 시도하세요."
  ],
  "無法取得 GitHub 最新版本，請稍後再試。": [
    "Cannot fetch the latest GitHub release. Try again later.",
    "GitHub の最新 Release を取得できません。後でお試しください。",
    "최신 GitHub 릴리스를 가져올 수 없습니다. 나중에 다시 시도하세요."
  ],
  "已是最新版本": [
    "You're up to date",
    "最新バージョンです",
    "최신 버전입니다"
  ],
  "目前版本：{0}": [
    "Current version: {0}",
    "現在のバージョン：{0}",
    "현재 버전: {0}"
  ],
  "好": [
    "OK",
    "OK",
    "확인"
  ],
  "有新版本可更新": [
    "An update is available",
    "更新があります",
    "업데이트가 있습니다"
  ],
  "目前：{0}\n新版：{1}\n\n下載完成後會保存照片調整、更新 App 並重新開啟。": [
    "Current: {0}\nNew: {1}\n\nAfter download, your edits will be saved and the app will update and reopen.",
    "現在：{0}\n新版：{1}\n\nダウンロード後、写真の調整を保存し、アプリを更新して再起動します。",
    "현재: {0}\n새 버전: {1}\n\n다운로드 후 사진 조정을 저장하고 앱을 업데이트하여 다시 엽니다."
  ],
  "下載並更新": [
    "Download and Update",
    "ダウンロードして更新",
    "다운로드 및 업데이트"
  ],
  "稍後": [
    "Later",
    "後で",
    "나중에"
  ],
  "無法完成更新，請檢查網路連線後再試一次。": [
    "Update failed. Check your connection and retry.",
    "更新できません。ネットワーク接続を確認して再試行してください。",
    "업데이트하지 못했습니다. 네트워크 연결을 확인하고 다시 시도하세요."
  ],
  "更新未完成": [
    "Update incomplete",
    "アップデート未完了",
    "업데이트 미완료"
  ],
  "無法連線至 GitHub，請稍後再試。": [
    "Cannot connect to GitHub. Try again later.",
    "GitHub に接続できません。後でお試しください。",
    "GitHub에 연결할 수 없습니다. 나중에 다시 시도하세요."
  ],
  "找不到更新工具，請重新安裝 App。": [
    "Update helper missing. Reinstall the app.",
    "更新ツールがありません。アプリを再インストールしてください。",
    "업데이트 도구가 없습니다. 앱을 다시 설치하세요."
  ],
  "正在下載更新": [
    "Downloading update",
    "更新をダウンロード中",
    "업데이트 다운로드 중"
  ],
  "正在準備更新": [
    "Preparing update",
    "更新を準備中",
    "업데이트 준비 중"
  ],
  "正在驗證安裝檔，完成後會重新開啟 App…": [
    "Verifying installer. The app will reopen when finished…",
    "インストーラーを検証中です。完了後にアプリを再起動します…",
    "설치 파일 확인 중입니다. 완료 후 앱을 다시 엽니다…"
  ],
  "照片仍在處理中，請完成後再更新。": [
    "Photo processing is in progress. Update after it finishes.",
    "写真を処理中です。完了後に更新してください。",
    "사진 처리 중입니다. 완료 후 업데이트하세요."
  ],
  "請保持網路連線。": [
    "Keep your internet connection active.",
    "ネットワーク接続を維持してください。",
    "인터넷 연결을 유지하세요."
  ],
  "正在讀取照片目錄…": [
    "Reading photo folder…",
    "写真フォルダを読み込み中…",
    "사진 폴더 읽는 중…"
  ],
  "此目錄沒有可讀取的照片或 RAW 檔案。": [
    "No readable photos or RAW files in this folder.",
    "このフォルダに読み取り可能な写真や RAW ファイルがありません。",
    "이 폴더에 읽을 수 있는 사진 또는 RAW 파일이 없습니다."
  ],
  "無法讀取照片目錄：{0}": [
    "Cannot read photo folder: {0}",
    "写真フォルダを読み込めません：{0}",
    "사진 폴더를 읽을 수 없습니다: {0}"
  ],
  "選取的路徑不是資料夾。": [
    "Selected path is not a folder.",
    "選択したパスはフォルダではありません。",
    "선택한 경로는 폴더가 아닙니다."
  ],
  "選取照片目錄": [
    "Choose Photo Folder",
    "写真フォルダを選択",
    "사진 폴더 선택"
  ],
  "在預覽下方瀏覽此目錄的照片與 RAW 檔案。": [
    "Browse this folder's photos and RAW files below the preview.",
    "プレビュー下でフォルダ内の写真や RAW ファイルを閲覧できます。",
    "미리보기 아래에서 이 폴더의 사진과 RAW 파일을 탐색합니다."
  ],
  "請等目前的處理完成後再選取照片目錄。": [
    "Wait for processing to finish before choosing a photo folder.",
    "処理が完了してから写真フォルダを選択してください。",
    "처리가 완료된 후 사진 폴더를 선택하세요."
  ],
  "上一步": [
    "Undo",
    "取り消す",
    "실행 취소"
  ],
  "下一步": [
    "Redo",
    "やり直す",
    "다시 실행"
  ],
  "恢復預設值": [
    "Reset to Defaults",
    "既定値に戻す",
    "기본값 복원"
  ],
  "顯示直方圖": [
    "Show Histogram",
    "ヒストグラムを表示",
    "히스토그램 표시"
  ],
  "[裁切] 原始比例": [
    "[Crop] Original Ratio",
    "［切り抜き］元の比率",
    "[자르기] 원본 비율"
  ],
  "[裁切] 自由調整": [
    "[Crop] Freeform",
    "［切り抜き］自由",
    "[자르기] 자유 조정"
  ],
  "匯出檔案": [
    "Export File",
    "ファイルを書き出す",
    "파일 내보내기"
  ],
  "顯示在 Finder": [
    "Show in Finder",
    "Finder に表示",
    "Finder에서 보기"
  ],
  "刪除檔案": [
    "Delete File",
    "ファイルを削除",
    "파일 삭제"
  ],
  "將「{0}」移到垃圾桶？": [
    "Move “{0}” to Trash?",
    "「{0}」をゴミ箱に移動しますか？",
    "“{0}”을(를) 휴지통으로 이동할까요?"
  ],
  "可從 Finder 的垃圾桶還原檔案。": [
    "You can restore the file from the Finder Trash.",
    "Finder のゴミ箱から復元できます。",
    "Finder 휴지통에서 파일을 복원할 수 있습니다."
  ],
  "移到垃圾桶": [
    "Move to Trash",
    "ゴミ箱に入れる",
    "휴지통으로 이동"
  ],
  "無法刪除檔案：{0}": [
    "Cannot delete file: {0}",
    "ファイルを削除できません：{0}",
    "파일을 삭제할 수 없습니다: {0}"
  ],
  "黑體 {0} K": [
    "Blackbody {0} K",
    "黒体 {0} K",
    "흑체 {0} K"
  ],
  "原始參考": [
    "Original Reference",
    "元の基準",
    "원본 기준"
  ],
  "彩色負片": [
    "Color Negative",
    "カラーネガ",
    "컬러 네거티브"
  ],
  "電影負片": [
    "Cinema Negative",
    "映画用ネガ",
    "영화용 네거티브"
  ],
  "彩色反轉片": [
    "Color Reversal",
    "カラーリバーサル",
    "컬러 리버설"
  ],
  "黑白底片": [
    "Black & White",
    "白黒フィルム",
    "흑백 필름"
  ],
  "即影即有": [
    "Instant",
    "インスタント",
    "즉석 필름"
  ],
  "特殊底片／製程": [
    "Special Film / Process",
    "特殊フィルム／プロセス",
    "특수 필름/공정"
  ],
  "暖黃感色層偏移、較鮮明的中調，搭配日常負片顆粒；與 Portra 的柔和膚色方向區隔。": [
    "Warm yellow color shifts, vivid midtones and everyday negative-film grain, distinct from Portra's soft skin tones.",
    "暖かな黄色、鮮やかな中間調と日常的なネガ粒子。Portra の柔らかな肌色とは異なります。",
    "따뜻한 노란색, 선명한 중간톤과 일상적인 네거티브 입자로 Portra의 부드러운 피부색과 구별됩니다."
  ],
  "以已白平衡影像為基準保留鎢絲片階調，預設開啟亮部紅暈；色溫可依光源調整。": [
    "Tungsten-film tones for white-balanced images, with highlight halation enabled. Adjust temperature for the light source.",
    "ホワイトバランス調整済み画像を基準にタングステンフィルムの階調と赤いハレーションを再現。色温度は光源に合わせて調整できます。",
    "화이트 밸런스가 맞춰진 사진을 기준으로 텅스텐 필름 계조와 밝은 영역의 붉은 할레이션을 적용합니다. 색온도는 광원에 맞게 조절하세요."
  ],
  "即影即有靈感的暖色、較低印相密度與柔光；使用共用光譜核心作藝術近似，未重建 SX-70 的完整化學製程。": [
    "Instant-film warmth, lower print density and bloom. An artistic spectral approximation, not a full SX-70 chemistry simulation.",
    "インスタント風の暖かさ、低いプリント濃度と柔光。光谱による表現で、SX-70 の化学反応の完全再現ではありません。",
    "즉석 필름의 따뜻함, 낮은 인화 농도와 부드러운 빛을 공통 스펙트럼으로 표현하며 SX-70 화학 공정의 완전한 재현은 아닙니다."
  ],
  "高感度黑白靈感的大尺寸顆粒、柔展階調與顯影局部反差；與 HP5 的中等顆粒區隔。": [
    "High-speed B&W with larger grain, gentle tones and local development contrast, distinct from HP5's moderate grain.",
    "高感度白黒の大きな粒子、柔らかな階調と局所的な現像コントラスト。HP5 の中程度の粒子とは異なります。",
    "고감도 흑백의 큰 입자, 부드러운 계조와 국부 현상 대비로 HP5의 중간 크기 입자와 구별됩니다."
  ],
  "保留紅色並重新配置感色層響應，讓綠色轉紫、黃色轉粉、藍色轉綠。": [
    "Preserves reds while remapping green to purple, yellow to pink and blue to green.",
    "赤を保ちながら、緑を紫、黄をピンク、青を緑へ変換します。",
    "빨강을 유지하면서 초록은 보라, 노랑은 분홍, 파랑은 초록으로 변환합니다."
  ],
  "藍綠感光、抑制紅色響應，再經銀鹽與印相雙曲線。": [
    "Blue-green sensitivity with reduced red response, followed by silver and print tone curves.",
    "青緑への感度と抑えた赤の応答に、銀とプリントの階調曲線を適用します。",
    "청록색 감도와 억제된 빨강 반응에 은염 및 인화 계조 곡선을 적용합니다."
  ],
  "加重紅色感光的黑白雙曲線；延伸紅感以 RGB 近似。": [
    "B&W tone curves with stronger red sensitivity; extended red response approximated in RGB.",
    "赤への感度を強めた白黒曲線。拡張赤感度を RGB で近似します。",
    "빨강 감도를 높인 흑백 곡선으로 확장 빨강 반응을 RGB로 근사합니다."
  ],
  "綠葉提亮、藍天壓暗的 RGB 創意近似，無法還原真實紅外線。": [
    "Creative RGB approximation with brighter foliage and darker skies; does not recover infrared information.",
    "葉を明るく空を暗くする RGB 表現。実際の赤外線情報は再現できません。",
    "잎을 밝게, 하늘을 어둡게 하는 창의적 RGB 근사이며 실제 적외선 정보를 복원하지 않습니다."
  ],
  "印片端加入保留銀密度，產生深黑與更強反差。": [
    "Retained silver density in printing creates deeper blacks and stronger contrast.",
    "プリント側に残留銀の濃度を加え、深い黒と強いコントラストを作ります。",
    "인화 단계의 잔류 은 농도로 깊은 검정과 강한 대비를 만듭니다."
  ],
  "正片改用負片藥水沖洗：反差與彩度高於正常沖洗，三個感色層曝光不同，暗部與中間調偏綠、亮部偏黃。": ["Slide film developed in color negative chemistry: higher contrast and chroma than normal processing, with the three layers exposed differently so shadows and midtones lean green and highlights lean yellow.", "ポジフィルムをネガ用の薬品で現像します。通常の現像より高コントラスト・高彩度になり、3つの感色層の露光の違いで暗部と中間調は緑、ハイライトは黄色に寄ります。", "슬라이드 필름을 네거티브용 약품으로 현상합니다. 일반 현상보다 대비와 채도가 높고, 세 감색층의 노광이 달라 어두운 영역과 중간 톤은 녹색, 밝은 영역은 노란색으로 기웁니다."],
  "先計算全色感光，再經銀鹽負片與印相雙曲線。": [
    "Panchromatic exposure followed by silver-negative and print curves.",
    "全色感光の後に、銀ネガとプリントの曲線を適用します。",
    "전색 감광 후 은염 네거티브와 인화 곡선을 적용합니다."
  ],
  "反轉片下降密度曲線、染料重疊與指數透射。": [
    "Reversal-film descending density curves, dye overlap and exponential transmission.",
    "リバーサルの下降濃度曲線、染料の重なりと指数透過。",
    "리버설 필름의 하강 농도 곡선, 염료 중첩 및 지수 투과."
  ],
  "對數曝光、底片密度與印相雙曲線，使用 LHTSS 光譜重建、多波段染料透射與獨立印片。": [
    "Log exposure, negative and print curves with LHTSS spectral reconstruction, multiband dye transmission and separate printing.",
    "対数露出、ネガとプリントの曲線に LHTSS 光谱再構成、多波長染料透過、独立プリントを使用します。",
    "로그 노출, 네거티브 및 인화 곡선에 LHTSS 스펙트럼 복원, 다중 파장 염료 투과와 독립 인화를 사용합니다."
  ],
  "柔和膚色・細緻日光負片": [
    "Soft skin tones · Fine daylight negative",
    "柔らかな肌色・繊細な昼光ネガ",
    "부드러운 피부색 · 섬세한 주광 네거티브"
  ],
  "自然人像・均衡階調": [
    "Natural portraits · Balanced tones",
    "自然なポートレート・均衡した階調",
    "자연스러운 인물 · 균형 잡힌 계조"
  ],
  "低光氛圍・柔暖顆粒": [
    "Low-light mood · Warm soft grain",
    "暗所の雰囲気・暖かな柔粒子",
    "저조도 분위기 · 따뜻하고 부드러운 입자"
  ],
  "鮮明色彩・細緻風景": [
    "Vivid colors · Fine landscapes",
    "鮮やかな色・繊細な風景",
    "선명한 색상 · 섬세한 풍경"
  ],
  "日光電影・細膩高光": [
    "Daylight cinema · Fine highlights",
    "昼光映画・繊細なハイライト",
    "주광 영화 · 섬세한 밝은 영역"
  ],
  "日光電影・寬容層次": [
    "Daylight cinema · Wide latitude",
    "昼光映画・広い階調",
    "주광 영화 · 넓은 계조"
  ],
  "鎢光電影・冷暖分離": [
    "Tungsten cinema · Warm/cool separation",
    "タングステン映画・暖冷分離",
    "텅스텐 영화 · 따뜻함과 차가움 분리"
  ],
  "鎢光夜景・豐富暗部": [
    "Tungsten night · Rich shadows",
    "タングステン夜景・豊かなシャドウ",
    "텅스텐 야경 · 풍부한 어두운 영역"
  ],
  "中性反轉・清透層次": [
    "Neutral reversal · Clear tones",
    "中性リバーサル・澄んだ階調",
    "중립 리버설 · 맑은 계조"
  ],
  "濃郁反轉・深邃風景": [
    "Rich reversal · Deep landscapes",
    "濃厚なリバーサル・深い風景",
    "풍부한 리버설 · 깊은 풍경"
  ],
  "自然反轉・平衡色階": [
    "Natural reversal · Balanced tones",
    "自然なリバーサル・均衡した階調",
    "자연스러운 리버설 · 균형 잡힌 계조"
  ],
  "全色黑白・紀實顆粒": [
    "Panchromatic B&W · Documentary grain",
    "全色白黒・記録的な粒子",
    "전색 흑백 · 다큐멘터리 입자"
  ],
  "全色黑白・精細層次": [
    "Panchromatic B&W · Fine tones",
    "全色白黒・繊細な階調",
    "전색 흑백 · 섬세한 계조"
  ],
  "正色黑白・紅色深沉": [
    "Orthochromatic B&W · Deep reds",
    "オルソ白黒・深い赤",
    "정색 흑백 · 깊은 빨강"
  ],
  "延伸紅感・RGB 近似": [
    "Extended red · RGB approximation",
    "拡張赤感度・RGB 近似",
    "확장 빨강 감도 · RGB 근사"
  ],
  "紅外線意象・RGB 近似": [
    "Infrared-inspired · RGB approximation",
    "赤外線風・RGB 近似",
    "적외선 감성 · RGB 근사"
  ],
  "保留銀・深黑強反差": [
    "Silver retention · Deep contrast",
    "銀残し・深いコントラスト",
    "은 잔류 · 깊고 강한 대비"
  ],
  "交叉沖洗・色彩交錯": [
    "Cross processing · Shifted colors",
    "クロス現像・交差する色",
    "크로스 현상 · 교차하는 색상"
  ],
  "暖金日常・鮮明懷舊": [
    "Warm gold · Vivid nostalgia",
    "暖かな金色・鮮やかな懐かしさ",
    "따뜻한 금빛 · 선명한 향수"
  ],
  "鎢光夜景・亮部紅暈": [
    "Tungsten nights · Highlight halation",
    "タングステン夜景・光のハレーション",
    "텅스텐 야경 · 밝은 영역 할레이션"
  ],
  "即影即有・暖色柔階": [
    "Instant · Warm gentle tones",
    "インスタント・暖かな柔階調",
    "즉석 필름 · 따뜻하고 부드러운 계조"
  ],
  "高感黑白・粗顆粒柔階": [
    "High-speed B&W · Coarse grain, gentle tones",
    "高感度白黒・粗い粒子と柔階調",
    "고감도 흑백 · 거친 입자와 부드러운 계조"
  ],
  "綠轉紫・超現實變色": [
    "Green to purple · Surreal colors",
    "緑から紫へ・幻想的な変色",
    "초록에서 보라로 · 초현실적 색 변화"
  ],
  "校準檔必須包含線性 sRGB 工作空間、來源、套用階段及有效的 3×6 係數。": [
    "Calibration must specify linear sRGB, source, application stage and valid 3×6 coefficients.",
    "校正には線形 sRGB、出典、適用段階、有効な 3×6 係数が必要です。",
    "보정에는 선형 sRGB, 출처, 적용 단계 및 유효한 3×6 계수가 필요합니다."
  ],
  "沖洗": [
    "Develop",
    "現像",
    "현상"
  ],
  "掃描": [
    "Scan",
    "スキャン",
    "스캔"
  ],
  "外框": [
    "Frame",
    "フレーム",
    "프레임"
  ],
  "整體": [
    "Overall",
    "全体",
    "전체"
  ],
  "亮部": [
    "Highlights",
    "ハイライト",
    "밝은 영역"
  ],
  "中調": [
    "Midtones",
    "中間調",
    "중간 영역"
  ],
  "暗部": [
    "Shadows",
    "シャドウ",
    "어두운 영역"
  ],
  "設定": [
    "Settings",
    "設定",
    "설정"
  ],
  "主要功能": [
    "Main navigation",
    "メインナビゲーション",
    "주요 기능"
  ],
  "底片收藏": [
    "Film collection",
    "フィルムコレクション",
    "필름 컬렉션"
  ],
  "展開底片收藏": [
    "Expand film collection",
    "フィルムコレクションを展開",
    "필름 컬렉션 펼치기"
  ],
  "收合底片收藏": [
    "Collapse film collection",
    "フィルムコレクションを折りたたむ",
    "필름 컬렉션 접기"
  ],
  "底片：": [
    "Film:",
    "フィルム：",
    "필름:"
  ],
  "內建底片": [
    "Built-in films",
    "内蔵フィルム",
    "기본 필름"
  ],
  "照片預覽": [
    "Photo preview",
    "写真プレビュー",
    "사진 미리보기"
  ],
  "選取照片目錄（⇧⌘O）": [
    "Choose photo folder (⇧⌘O)",
    "写真フォルダを選択（⇧⌘O）",
    "사진 폴더 선택 (⇧⌘O)"
  ],
  "編輯歷程": [
    "Edit history",
    "編集履歴",
    "편집 기록"
  ],
  "白平衡滴管": [
    "White balance eyedropper",
    "ホワイトバランスのスポイト",
    "화이트 밸런스 스포이트"
  ],
  "白平衡滴管：點選照片中的灰色或白色區域": [
    "White balance: click a gray or white area in the photo",
    "ホワイトバランス：写真のグレーまたは白い部分をクリック",
    "화이트 밸런스: 사진의 회색 또는 흰색 영역 클릭"
  ],
  "照片預覽區": [
    "Photo preview area",
    "写真プレビュー領域",
    "사진 미리보기 영역"
  ],
  "選取目錄後，從下方縮圖開啟照片；也可以直接拖入照片。支援 JPEG、PNG、HEIC 與 RAW。": [
    "Choose a folder and open a thumbnail below, or drag in a photo. Supports JPEG, PNG, HEIC, and RAW.",
    "フォルダを選び、下のサムネイルから写真を開くか、写真をドラッグしてください。JPEG、PNG、HEIC、RAW に対応。",
    "폴더를 선택하고 아래 썸네일에서 사진을 열거나 사진을 드래그하세요. JPEG, PNG, HEIC, RAW를 지원합니다."
  ],
  "給照片一點底片的溫度": [
    "Give your photos the warmth of film",
    "写真にフィルムのぬくもりを",
    "사진에 필름의 따뜻함을 더하세요"
  ],
  "RGB 三原色直方圖": [
    "RGB histogram",
    "RGB ヒストグラム",
    "RGB 히스토그램"
  ],
  "關閉直方圖": [
    "Close histogram",
    "ヒストグラムを閉じる",
    "히스토그램 닫기"
  ],
  "目前預覽的紅、綠、藍亮度分布": [
    "Red, green, and blue brightness distribution of the current preview",
    "現在のプレビューの赤・緑・青の輝度分布",
    "현재 미리보기의 빨강, 초록, 파랑 밝기 분포"
  ],
  "重新載入預覽": [
    "Reload preview",
    "プレビューを再読み込み",
    "미리보기 다시 불러오기"
  ],
  "滾輪可放大縮小，放大後按住滑鼠左鍵拖曳移動；按「符合視窗」還原。按住空白鍵或右下角的比較按鈕可看原圖。": [
    "Scroll to zoom; drag with the left mouse button to pan. Use Fit to Window to reset. Hold Space or the comparison button at the bottom right to see the original.",
    "ホイールで拡大縮小し、拡大後は左ボタンでドラッグして移動。「ウインドウに合わせる」で戻ります。スペースキーまたは右下の比較ボタンを押している間、元の写真を表示します。",
    "휠로 확대·축소하고 왼쪽 버튼으로 드래그하여 이동하세요. 창에 맞춤으로 초기화합니다. 스페이스 키 또는 오른쪽 아래 비교 버튼을 누르고 있으면 원본이 표시됩니다."
  ],
  "原圖比較": [
    "Compare original",
    "元の写真と比較",
    "원본 비교"
  ],
  "匯出照片（⌘S）": [
    "Export photo (⌘S)",
    "写真を書き出す（⌘S）",
    "사진 내보내기 (⌘S)"
  ],
  "縮小（⌘−）": [
    "Zoom out (⌘−)",
    "縮小（⌘−）",
    "축소 (⌘−)"
  ],
  "符合視窗（⌘0）": [
    "Fit to window (⌘0)",
    "ウインドウに合わせる（⌘0）",
    "창에 맞춤 (⌘0)"
  ],
  "放大（⌘+）": [
    "Zoom in (⌘+)",
    "拡大（⌘+）",
    "확대 (⌘+)"
  ],
  "影像處理皆在這部 Mac 上完成。": [
    "All image processing takes place on this Mac.",
    "すべての画像処理はこの Mac 上で行われます。",
    "모든 이미지 처리는 이 Mac에서 수행됩니다."
  ],
  "本機處理": [
    "On-device processing",
    "デバイス内処理",
    "기기 내 처리"
  ],
  "影像調整": [
    "Image adjustments",
    "画像調整",
    "이미지 조정"
  ],
  "回到原片，並將影像、裁切、外框與日期調整恢復預設。": [
    "Return to Original and reset image, crop, frame, and date adjustments.",
    "オリジナルに戻し、画像、切り抜き、フレーム、日付の調整をリセット。",
    "원본으로 돌아가 이미지, 자르기, 프레임, 날짜 조정을 초기화합니다."
  ],
  "AI 輔助計算（⌘Return）": [
    "AI-assisted adjustments (⌘Return)",
    "AI 補助調整（⌘Return）",
    "AI 보조 조정 (⌘Return)"
  ],
  "正在載入縮圖": [
    "Loading thumbnail",
    "サムネイルを読み込み中",
    "썸네일 불러오는 중"
  ],
  "無法產生縮圖": [
    "Unable to generate thumbnail",
    "サムネイルを生成できません",
    "썸네일을 생성할 수 없습니다"
  ],
  "捲動至此處載入縮圖": [
    "Scroll here to load thumbnail",
    "ここまでスクロールするとサムネイルを読み込みます",
    "여기로 스크롤하여 썸네일 불러오기"
  ],
  "目錄照片縮圖": [
    "Folder thumbnails",
    "フォルダのサムネイル",
    "폴더 썸네일"
  ],
  "照片目錄": [
    "Photo folder",
    "写真フォルダ",
    "사진 폴더"
  ],
  "正在掃描目錄…": [
    "Scanning folder…",
    "フォルダをスキャン中…",
    "폴더 스캔 중…"
  ],
  "張照片": [
    "photos",
    "枚の写真",
    "장의 사진"
  ],
  "· 正在載入縮圖…": [
    "· Loading thumbnails…",
    "· サムネイルを読み込み中…",
    "· 썸네일 불러오는 중…"
  ],
  "縮圖大小": [
    "Thumbnail size",
    "サムネイルのサイズ",
    "썸네일 크기"
  ],
  "縮圖": [
    "Thumbnails",
    "サムネイル",
    "썸네일"
  ],
  "小": [
    "Small",
    "小",
    "작게"
  ],
  "中": [
    "Medium",
    "中",
    "중간"
  ],
  "大": [
    "Large",
    "大",
    "크게"
  ],
  "向左移動一張縮圖": [
    "Move left one thumbnail",
    "サムネイルを一つ左へ",
    "썸네일 하나 왼쪽으로 이동"
  ],
  "向右移動一張縮圖": [
    "Move right one thumbnail",
    "サムネイルを一つ右へ",
    "썸네일 하나 오른쪽으로 이동"
  ],
  "正在尋找照片…": [
    "Finding photos…",
    "写真を検索中…",
    "사진 찾는 중…"
  ],
  "這個目錄沒有可開啟的照片。": [
    "This folder contains no supported photos.",
    "このフォルダには開ける写真がありません。",
    "이 폴더에 열 수 있는 사진이 없습니다."
  ],
  "預覽：": [
    "Preview:",
    "プレビュー：",
    "미리보기:"
  ],
  "正在讀取": [
    "Loading",
    "読み込み中",
    "불러오는 중"
  ],
  "AI 分析中": [
    "AI analyzing",
    "AI 分析中",
    "AI 분석 중"
  ],
  "正在輸出": [
    "Exporting",
    "書き出し中",
    "내보내는 중"
  ],
  "裁切調整中": [
    "Adjusting crop",
    "切り抜きを調整中",
    "자르기 조정 중"
  ],
  "正在更新預覽": [
    "Updating preview",
    "プレビューを更新中",
    "미리보기 업데이트 중"
  ],
  "即時預覽": [
    "Live preview",
    "ライブプレビュー",
    "실시간 미리보기"
  ],
  "等待照片": [
    "Waiting for photo",
    "写真を待機中",
    "사진 대기 중"
  ],
  "裁切": [
    "Crop",
    "切り抜き",
    "자르기"
  ],
  "寫入 EXIF": ["Write EXIF", "EXIF を書き込む", "EXIF 기록"],
  "還原": ["Reset", "リセット", "초기화"],
  "完成": [
    "Done",
    "完了",
    "완료"
  ],
  "調整": [
    "Adjust",
    "調整",
    "조정"
  ],
  "裁切來源照片": [
    "Crop source photo",
    "元の写真を切り抜く",
    "원본 사진 자르기"
  ],
  "拖曳移動裁切範圍": [
    "Drag to move crop area",
    "ドラッグして切り抜き範囲を移動",
    "드래그하여 자르기 영역 이동"
  ],
  "拖曳旋轉照片": [
    "Drag to rotate photo",
    "ドラッグして写真を回転",
    "드래그하여 사진 회전"
  ],
  "調整裁切框": [
    "Resize crop frame",
    "切り抜き枠を調整",
    "자르기 프레임 조정"
  ],
  "框內拖曳移動，角點拉伸裁切；角點外側按住左鍵旋轉。Shift 可對齊 1°，點角度可重設旋轉。": [
    "Drag inside to move; drag corners to resize. Drag outside a corner to rotate. Hold Shift to snap to 1°; click the angle to reset.",
    "枠内をドラッグして移動、角をドラッグしてサイズ変更。角の外側をドラッグして回転。Shift で 1° 単位に合わせ、角度をクリックして回転をリセット。",
    "프레임 안을 드래그하여 이동하고 모서리로 크기를 조정하세요. 모서리 바깥을 드래그하면 회전합니다. Shift로 1° 단위로 맞추고 각도를 클릭하여 초기화하세요."
  ],
  "裁切操作": [
    "Crop controls",
    "切り抜き操作",
    "자르기 조작"
  ],
  "重設旋轉": [
    "Reset rotation",
    "回転をリセット",
    "회전 초기화"
  ],
  "按住顯示原圖": [
    "Hold to show original",
    "押している間、元の写真を表示",
    "누르고 있으면 원본 표시"
  ],
  "亮部調整": [
    "Highlight adjustments",
    "ハイライト調整",
    "밝은 영역 조정"
  ],
  "中調調整": [
    "Midtone adjustments",
    "中間調調整",
    "중간 영역 조정"
  ],
  "暗部調整": [
    "Shadow adjustments",
    "シャドウ調整",
    "어두운 영역 조정"
  ],
  "調整模式": [
    "Adjustment mode",
    "調整モード",
    "조정 모드"
  ],
  "數位": [
    "Digital",
    "デジタル",
    "디지털"
  ],
  "調整區域": [
    "Adjustment region",
    "調整領域",
    "조정 영역"
  ],
  "風格強度": [
    "Style intensity",
    "スタイルの強度",
    "스타일 강도"
  ],
  "選擇風格": [
    "Choose style",
    "スタイルを選択",
    "스타일 선택"
  ],
  "風格": [
    "Style",
    "スタイル",
    "스타일"
  ],
  "目前照片的處理預覽": [
    "Preview of the current photo's processing",
    "現在の写真の処理プレビュー",
    "현재 사진의 처리 미리보기"
  ],
  "可先加入工作台，再開啟照片套用。": [
    "Add to your workspace, then open a photo to apply.",
    "ワークスペースに追加してから写真を開いて適用できます。",
    "작업 공간에 추가한 후 사진을 열어 적용하세요."
  ],
  "選一卷底片": [
    "Choose a film",
    "フィルムを選ぶ",
    "필름 선택"
  ],
  "回到工作台": [
    "Back to workspace",
    "ワークスペースに戻る",
    "작업 공간으로 돌아가기"
  ],
  "感光與顯影特性": [
    "Sensitivity and development characteristics",
    "感光・現像特性",
    "감광 및 현상 특성"
  ],
  "黑白風格": [
    "Monochrome style",
    "モノクロスタイル",
    "흑백 스타일"
  ],
  "彩色風格": [
    "Color style",
    "カラースタイル",
    "컬러 스타일"
  ],
  "已選取": [
    "Selected",
    "選択済み",
    "선택됨"
  ],
  "選取": [
    "Select",
    "選択",
    "선택"
  ],
  "使用中": [
    "In use",
    "使用中",
    "사용 중"
  ],
  "重新套用": [
    "Reapply",
    "再適用",
    "다시 적용"
  ],
  "套用底片": [
    "Apply film",
    "フィルムを適用",
    "필름 적용"
  ],
  "已套用": [
    "Applied",
    "適用済み",
    "적용됨"
  ],
  "套用原片": [
    "Apply original",
    "元の写真を適用",
    "원본 적용"
  ],
  "重套預設": [
    "Reapply preset",
    "プリセットを再適用",
    "프리셋 다시 적용"
  ],
  "套用預設": [
    "Apply preset",
    "プリセットを適用",
    "프리셋 적용"
  ],
  "套用風格": [
    "Apply style",
    "スタイルを適用",
    "스타일 적용"
  ],
  "AI 描述": [
    "AI description",
    "AI の説明",
    "AI 설명"
  ],
  "風格庫": [
    "Style library",
    "スタイルライブラリ",
    "스타일 라이브러리"
  ],
  "複選喜歡的風格加入工作台，按套用切換效果。拖曳卡片可排序常用項目，AI 描述可編輯提示詞。": [
    "Select styles to add to your workspace. Apply to switch effects; drag cards to reorder favorites. Edit prompts in AI Description.",
    "スタイルを複数選択してワークスペースに追加し、適用して効果を切り替えます。カードをドラッグして並べ替え、「AI の説明」でプロンプトを編集できます。",
    "스타일을 선택하여 작업 공간에 추가하고 적용하여 효과를 전환하세요. 카드를 드래그하여 순서를 바꾸고 AI 설명에서 프롬프트를 편집하세요."
  ],
  "款風格 · 已選": [
    "styles · selected",
    "スタイル · 選択済み",
    "개 스타일 · 선택됨"
  ],
  "款加入工作台": [
    "added to workspace",
    "ワークスペースに追加",
    "개 작업 공간에 추가됨"
  ],
  "風格選擇": [
    "Style selection",
    "スタイル選択",
    "스타일 선택"
  ],
  "全部": [
    "All",
    "すべて",
    "전체"
  ],
  "反轉片": [
    "Slide film",
    "リバーサル",
    "슬라이드 필름"
  ],
  "黑白": [
    "Monochrome",
    "モノクロ",
    "흑백"
  ],
  "複選喜歡的底片加入工作台，隨時切換並調整各自的效果。\n\n底片靈感模擬：參數為自行設計，尚未經原廠實測校準。紅外線款使用可見光 RGB 近似，不會還原實際紅外線資訊。": [
    "Select films to add to your workspace, switch between them, and adjust each effect.\n\nFilm-inspired simulation: parameters are independently designed and not calibrated against manufacturer measurements. Infrared films approximate the look using visible RGB and do not recover actual infrared information.",
    "フィルムを複数選択してワークスペースに追加し、切り替えながら個別に効果を調整できます。\n\nフィルムに着想を得たシミュレーションです。パラメータは独自設計で、メーカーの実測値による校正は行っていません。赤外線フィルムは可視 RGB による近似で、実際の赤外線情報は復元しません。",
    "필름을 선택하여 작업 공간에 추가하고 전환하며 각각의 효과를 조정하세요.\n\n필름에서 영감을 얻은 시뮬레이션입니다. 매개변수는 자체 설계되었으며 제조사 실측으로 보정되지 않았습니다. 적외선 필름은 가시광 RGB로 근사하며 실제 적외선 정보를 복원하지 않습니다."
  ],
  "底片分類": [
    "Film categories",
    "フィルム分類",
    "필름 분류"
  ],
  "搜尋底片": [
    "Search films",
    "フィルムを検索",
    "필름 검색"
  ],
  "搜尋底片名稱或特色": [
    "Search film names or characteristics",
    "フィルム名や特徴を検索",
    "필름 이름 또는 특징 검색"
  ],
  "款底片與製程 · 已選": [
    "films and processes · selected",
    "フィルム・プロセス · 選択済み",
    "개 필름 및 프로세스 · 선택됨"
  ],
  "底片選擇": [
    "Film selection",
    "フィルム選択",
    "필름 선택"
  ],
  "沒有符合的底片。試試其他分類或關鍵字。": [
    "No matching films. Try another category or keyword.",
    "一致するフィルムがありません。別の分類やキーワードをお試しください。",
    "일치하는 필름이 없습니다. 다른 분류나 검색어를 사용하세요."
  ],
  "曝光": [
    "Exposure",
    "露出",
    "노출"
  ],
  "色溫": [
    "Temperature",
    "色温度",
    "색온도"
  ],
  "色偏": [
    "Tint",
    "色かぶり",
    "색조"
  ],
  "對比": [
    "Contrast",
    "コントラスト",
    "대비"
  ],
  "降噪": [
    "Denoise",
    "ノイズ除去",
    "노이즈 제거"
  ],
  "模擬鏡頭模糊": [
    "Lens blur",
    "レンズぼかし",
    "렌즈 흐림"
  ],
  "美白": [
    "Skin brightening",
    "美白",
    "피부 밝기"
  ],
  "磨皮": [
    "Skin smoothing",
    "肌補正",
    "피부 보정"
  ],
  "HDR 模擬": [
    "HDR simulation",
    "HDR シミュレーション",
    "HDR 시뮬레이션"
  ],
  "LLM 風格參數採分區套用，詳細數值顯示於亮部、中調與暗部的「LLM 區域語意參數」。": [
    "LLM style parameters apply by region. Details appear under LLM Regional Parameters for highlights, midtones, and shadows.",
    "LLM のスタイルパラメータは領域別に適用されます。詳細はハイライト、中間調、シャドウの「LLM 領域パラメータ」に表示されます。",
    "LLM 스타일 매개변수는 영역별로 적용됩니다. 세부 값은 밝은 영역, 중간 영역, 어두운 영역의 LLM 영역 매개변수에 표시됩니다."
  ],
  "區域風格參數": [
    "Regional style parameters",
    "領域別スタイルパラメータ",
    "영역별 스타일 매개변수"
  ],
  "映射": [
    "Mapping",
    "マッピング",
    "매핑"
  ],
  "此項目暫時停用。": [
    "This control is temporarily disabled.",
    "この項目は一時的に無効です。",
    "이 항목은 일시적으로 비활성화되었습니다."
  ],
  "顆粒": [
    "Grain",
    "粒子",
    "입자"
  ],
  "LLM 區域語意參數": [
    "LLM regional parameters",
    "LLM 領域パラメータ",
    "LLM 영역 매개변수"
  ],
  "飽和基調": [
    "Base saturation",
    "基準彩度",
    "기본 채도"
  ],
  "區域對比": [
    "Regional contrast",
    "領域コントラスト",
    "영역 대비"
  ],
  "高光回收": [
    "Highlight recovery",
    "ハイライト復元",
    "밝은 영역 복원"
  ],
  "陰影調整": [
    "Shadow adjustment",
    "シャドウ調整",
    "어두운 영역 조정"
  ],
  "淡化": [
    "Fade",
    "フェード",
    "페이드"
  ],
  "柔化": [
    "Soften",
    "ソフト化",
    "부드럽게"
  ],
  "範圍與亮部門檻": [
    "Radius and highlight threshold",
    "範囲とハイライトのしきい値",
    "범위 및 밝은 영역 임계값"
  ],
  "以多層晶體捕光呈現顆粒、細節遮蔽與底片返照。": [
    "Multilayer light-sensitive crystals simulate grain, detail masking, and film halation.",
    "多層の感光結晶で粒子、細部の遮蔽、フィルムのハレーションを再現します。",
    "다층 감광 결정으로 입자, 세부 차폐, 필름 할레이션을 표현합니다."
  ],
  "尺寸以長邊 3000 像素為基準，預覽與匯出依原圖比例調整；聚集程度控制晶體聚集，彩色比例控制各色層差異。黑白風格維持中性顆粒。": [
    "Size is based on a 3000-pixel long edge; preview and export scale with the original. Clumping controls crystal clusters, and color ratio controls differences between color layers. Monochrome styles retain neutral grain.",
    "サイズは長辺 3000 ピクセルを基準とし、プレビューと書き出しは元画像に比例します。凝集度は結晶の集まり、カラー比率は色層の差を調整します。モノクロでは中立の粒子を維持します。",
    "크기는 긴 변 3000픽셀 기준이며 미리보기와 내보내기는 원본 비율에 맞춰집니다. 응집도는 결정의 뭉침을, 컬러 비율은 색층 차이를 조절합니다. 흑백 스타일은 중성 입자를 유지합니다."
  ],
  "顆粒量": [
    "Grain amount",
    "粒子量",
    "입자 양"
  ],
  "正片直接觀看，略過印相光源；曝光正值變亮、負值變暗。": [
    "Slide film is viewed directly, bypassing printing light. Positive exposure brightens; negative darkens.",
    "ポジフィルムは印画光源を通さず直接鑑賞します。露出は正で明るく、負で暗くなります。",
    "슬라이드 필름은 인화 광원 없이 직접 감상합니다. 노출은 양수일 때 밝아지고 음수일 때 어두워집니다."
  ],
  "負片成像、印相與觀看分開計算；曝光正值變亮、負值變暗。": [
    "Negative formation, printing, and viewing are calculated separately. Positive exposure brightens; negative darkens.",
    "ネガの形成、印画、鑑賞を個別に計算します。露出は正で明るく、負で暗くなります。",
    "네거티브 형성, 인화, 감상을 별도로 계산합니다. 노출은 양수일 때 밝아지고 음수일 때 어두워집니다."
  ],
  "在目前風格上調整印相與觀看光源、曝光及反差；原始參考、0 EV 與反差 50 保留原有外觀。黑白風格維持灰階。": [
    "Adjust printing and viewing light, exposure, and contrast for the current style. Original reference, 0 EV, and contrast 50 retain its appearance. Monochrome styles remain grayscale.",
    "現在のスタイルの印画・鑑賞光源、露出、コントラストを調整します。元の基準、0 EV、コントラスト 50 で元の外観を保ちます。モノクロはグレースケールを維持します。",
    "현재 스타일의 인화 및 감상 광원, 노출, 대비를 조정합니다. 원본 기준, 0 EV, 대비 50은 기존 모양을 유지합니다. 흑백 스타일은 회색조를 유지합니다."
  ],
  "調整掃描成品的曝光；正值變亮、負值變暗。": [
    "Adjust exposure of the scanned result. Positive brightens; negative darkens.",
    "スキャン結果の露出を調整します。正で明るく、負で暗くなります。",
    "스캔 결과의 노출을 조정합니다. 양수는 밝게, 음수는 어둡게 합니다."
  ],
  "印相光源": [
    "Printing light",
    "印画光源",
    "인화 광원"
  ],
  "觀看曝光": [
    "Viewing exposure",
    "鑑賞露出",
    "감상 노출"
  ],
  "印相曝光補償": [
    "Print exposure compensation",
    "印画露出補正",
    "인화 노출 보정"
  ],
  "觀看反差": [
    "Viewing contrast",
    "鑑賞コントラスト",
    "감상 대비"
  ],
  "印相反差": [
    "Print contrast",
    "印画コントラスト",
    "인화 대비"
  ],
  "50 為目前風格或底片的基準；提高數值增加明暗反差，降低數值讓階調更柔和。": [
    "50 is the baseline for the current style or film. Increase for stronger contrast; decrease for softer tones.",
    "50 が現在のスタイルやフィルムの基準です。上げると明暗差が強まり、下げると階調が柔らかくなります。",
    "50은 현재 스타일 또는 필름의 기준입니다. 높이면 대비가 강해지고 낮추면 계조가 부드러워집니다."
  ],
  "暗角": [
    "Vignette",
    "周辺減光",
    "비네팅"
  ],
  "顆粒尺寸": [
    "Grain size",
    "粒子サイズ",
    "입자 크기"
  ],
  "聚集程度": [
    "Clumping",
    "凝集度",
    "응집도"
  ],
  "彩色比例": [
    "Color ratio",
    "カラー比率",
    "컬러 비율"
  ],
  "模擬顯影液消耗與補充，調整局部反差。效果設為 0 時關閉，時間、擴散與攪拌不會生效；提高效果後，時間與擴散影響局部反差，提高攪拌補充會減弱顯影液耗竭效果。": [
    "Simulate developer depletion and replenishment to adjust local contrast. An effect of 0 disables time, diffusion, and agitation. With the effect enabled, time and diffusion affect local contrast; more agitation reduces depletion.",
    "現像液の消耗と補充を模擬して局所コントラストを調整します。効果 0 では時間・拡散・攪拌は無効です。有効時は時間と拡散が局所コントラストに影響し、攪拌を増やすと消耗効果が弱まります。",
    "현상액 소모와 보충을 시뮬레이션하여 국부 대비를 조정합니다. 효과가 0이면 시간, 확산, 교반이 비활성화됩니다. 효과를 높이면 시간과 확산이 국부 대비에 영향을 주며 교반을 늘리면 소모 효과가 줄어듭니다."
  ],
  "顯影效果": [
    "Development effect",
    "現像効果",
    "현상 효과"
  ],
  "顯影時間": [
    "Development time",
    "現像時間",
    "현상 시간"
  ],
  "擴散範圍": [
    "Diffusion radius",
    "拡散範囲",
    "확산 범위"
  ],
  "攪拌補充": [
    "Agitation replenishment",
    "攪拌による補充",
    "교반 보충"
  ],
  "讓明亮邊緣泛出中性的柔和光暈。強度設為 0 時關閉，提高強度即可啟用。範圍為原圖長邊的百分比，提高範圍會擴大光暈；降低亮部門檻可涵蓋更多亮部，提高門檻則集中於最亮區域。": [
    "Add a neutral soft glow to bright edges. Intensity 0 disables it. Radius is a percentage of the original's long edge. A larger radius spreads the glow; a lower highlight threshold includes more highlights, while a higher threshold isolates the brightest areas.",
    "明るい輪郭に中立の柔らかな光を加えます。強度 0 で無効になります。範囲は元画像の長辺に対する割合です。広げると光が拡散し、しきい値を下げるとより多くの明部、上げると最も明るい部分に限定されます。",
    "밝은 경계에 중성의 부드러운 빛을 더합니다. 강도 0은 비활성화합니다. 범위는 원본 긴 변의 백분율입니다. 범위를 넓히면 빛이 퍼지고 임계값을 낮추면 더 많은 밝은 영역, 높이면 가장 밝은 부분에 집중됩니다."
  ],
  "柔光強度": [
    "Glow intensity",
    "グローの強度",
    "글로우 강도"
  ],
  "柔光範圍": [
    "Glow radius",
    "グローの範囲",
    "글로우 범위"
  ],
  "亮部門檻": [
    "Highlight threshold",
    "ハイライトのしきい値",
    "밝은 영역 임계값"
  ],
  "黑白風格呈現灰階返照光暈，維持純黑白。": [
    "Monochrome styles use grayscale halation to stay purely black and white.",
    "モノクロではグレースケールのハレーションで純粋な白黒を保ちます。",
    "흑백 스타일은 회색조 할레이션으로 순수한 흑백을 유지합니다."
  ],
  "在明暗交界呈現紅橙色的底片返照。": [
    "Add red-orange film halation at light–dark boundaries.",
    "明暗の境界に赤橙色のフィルムハレーションを加えます。",
    "밝고 어두운 경계에 적황색 필름 할레이션을 더합니다."
  ],
  "強度設為 0 時關閉，提高強度即可啟用。範圍為原圖長邊的百分比，提高範圍會擴大返照光暈；降低亮部門檻可讓更多亮部產生返照。": [
    "Intensity 0 disables halation. Radius is a percentage of the original's long edge; increase it to spread the halo. Lower the highlight threshold to include more bright areas.",
    "強度 0 で無効になります。範囲は元画像の長辺に対する割合で、広げるとハレーションが拡散します。しきい値を下げるとより多くの明部に適用されます。",
    "강도 0은 비활성화합니다. 범위는 원본 긴 변의 백분율이며 높이면 빛 번짐이 퍼집니다. 밝은 영역 임계값을 낮추면 더 많은 밝은 부분에 적용됩니다."
  ],
  "紅暈強度": [
    "Halation intensity",
    "ハレーションの強度",
    "할레이션 강도"
  ],
  "紅暈範圍": [
    "Halation radius",
    "ハレーションの範囲",
    "할레이션 범위"
  ],
  "調整原圖各色轉為灰階的明暗關係，選用黑白風格或黑白底片時生效。先選擇濾鏡色彩，再調整濃度；無濾鏡或濃度 0 時不套用。": [
    "Adjust how source colors convert to grayscale in monochrome styles or films. Choose a filter color and density. No Filter or density 0 applies no filter.",
    "モノクロスタイルやフィルムで、元の色からグレーへの明暗関係を調整します。フィルター色と濃度を選択してください。フィルターなし、または濃度 0 では適用しません。",
    "흑백 스타일이나 필름에서 원본 색상이 회색조로 변환되는 밝기를 조정합니다. 필터 색상과 농도를 선택하세요. 필터 없음 또는 농도 0이면 적용되지 않습니다."
  ],
  "濾鏡色彩": [
    "Filter color",
    "フィルター色",
    "필터 색상"
  ],
  "無濾鏡": [
    "No filter",
    "フィルターなし",
    "필터 없음"
  ],
  "黃色 · 柔和對比": [
    "Yellow · soft contrast",
    "黄 · 柔らかなコントラスト",
    "노랑 · 부드러운 대비"
  ],
  "橙色 · 加深天空": [
    "Orange · darker skies",
    "橙 · 空を暗く",
    "주황 · 하늘 어둡게"
  ],
  "紅色 · 強烈對比": [
    "Red · strong contrast",
    "赤 · 強いコントラスト",
    "빨강 · 강한 대비"
  ],
  "綠色 · 提亮綠葉": [
    "Green · brighter foliage",
    "緑 · 葉を明るく",
    "초록 · 잎 밝게"
  ],
  "濾鏡濃度": [
    "Filter density",
    "フィルター濃度",
    "필터 농도"
  ],
  "底片掃描": [
    "Film scanning",
    "フィルムスキャン",
    "필름 스캔"
  ],
  "掃描風格": [
    "Scan style",
    "スキャンスタイル",
    "스캔 스타일"
  ],
  "控制目前風格的套用程度；數值越高效果越強，預設為 50。": ["Controls the strength of the selected look; default 50.", "現在のスタイルの強さを調整。既定は 50。", "선택한 스타일의 강도입니다. 기본값은 50입니다."],
  "調整整體明暗；正值變亮，負值變暗，0 不補償。": ["Adjusts overall brightness; positive brightens, negative darkens.", "全体の明るさを調整。正で明るく、負で暗くします。", "전체 밝기를 조절합니다. 양수는 밝게, 음수는 어둡게 합니다."],
  "調整整體色溫；正值偏暖，負值偏冷，0 保留目前白平衡。": ["Positive warms the image; negative cools it. Zero keeps the current white balance.", "正で暖色、負で寒色。0 は現在のホワイトバランスを維持。", "양수는 따뜻하게, 음수는 차갑게 합니다. 0은 현재 화이트 밸런스를 유지합니다."],
  "調整白平衡的綠色與洋紅色偏移，協助修正光源偏色；0 不偏移。": ["Adjusts green–magenta white balance to correct lighting casts; zero adds no shift.", "緑とマゼンタの色かぶりを調整。0 は補正なし。", "광원의 녹색·마젠타 색조를 보정합니다. 0은 보정하지 않습니다."],
  "調整整體明暗反差；正值加強，負值柔化，0 保留基準。": ["Positive increases overall contrast; negative softens it; zero keeps the baseline.", "正で全体のコントラストを強め、負で弱めます。0 は基準を維持。", "양수는 전체 대비를 높이고 음수는 낮춥니다. 0은 기준을 유지합니다."],
  "降低影像雜訊；提高數值會增加平滑程度，也可能減少細節，0 關閉。": ["Reduces noise; higher values smooth more and may reduce detail. Zero disables it.", "ノイズを低減。強めると細部も滑らかになります。0 で無効。", "노이즈를 줄입니다. 높이면 세부 묘사도 부드러워질 수 있습니다. 0은 끕니다."],
  "模擬背景失焦，突出主體；數值越高模糊越強，0 關閉。": ["Simulates background defocus to emphasize the subject; zero disables it.", "背景のぼけを模擬して被写体を強調。0 で無効。", "배경 흐림으로 피사체를 강조합니다. 0은 끕니다."],
  "提亮偵測到的膚色區域；提高數值加強效果，0 關閉。": ["Brightens detected skin tones; zero disables it.", "検出した肌色を明るくします。0 で無効。", "감지된 피부색을 밝게 합니다. 0은 끕니다."],
  "柔化偵測到的膚色細節；提高數值增加平滑程度，0 關閉。": ["Softens detected skin detail; higher values smooth more. Zero disables it.", "検出した肌の細部を滑らかにします。0 で無効。", "감지된 피부 디테일을 부드럽게 합니다. 0은 끕니다."],
  "調整 HDR 模擬的明暗層次與局部反差；0 關閉，不是多張曝光合成。": ["Adjusts simulated HDR tones and local contrast; zero disables it. No exposure merging.", "HDR 風の階調と局所コントラストを調整。複数露光の合成ではありません。0 で無効。", "HDR 계조와 국부 대비를 조절합니다. 다중 노출 합성은 아닙니다. 0은 끕니다."],
  "正值壓暗畫面邊緣，負值提亮邊緣，0 不增加暗角補償。": ["Positive darkens the edges; negative brightens them; zero adds no correction.", "正で周辺を暗く、負で明るくします。0 は補正なし。", "양수는 가장자리를 어둡게, 음수는 밝게 합니다. 0은 보정하지 않습니다."],
  "調整顆粒尺寸，以長邊 3000 像素為基準；數值越高顆粒越大。": ["Grain size relative to a 3000-pixel long edge; higher values make larger grains.", "長辺 3000 ピクセルを基準に粒子サイズを調整。高いほど大きくなります。", "긴 변 3000픽셀 기준 입자 크기입니다. 높을수록 커집니다."],
  "調整顆粒聚集程度；提高數值讓顆粒較集中成團。": ["Higher values make grains cluster more strongly.", "高いほど粒子がまとまって見えます。", "높을수록 입자가 더 뭉칩니다."],
  "調整顆粒中的彩色成分；0 為中性顆粒，黑白底片停用此項。": ["Controls colored grain; zero is neutral grain. Disabled for monochrome film.", "粒子の色成分を調整。0 は無彩色。白黒フィルムでは無効。", "입자의 색 성분을 조절합니다. 0은 무채색이며 흑백 필름에서는 비활성화됩니다."],
  "調整模擬顯影的作用時間，影響局部階調；需先提高顯影效果。": ["Controls simulated development time and local tones; requires development amount above zero.", "模擬現像時間と局所階調を調整。現像効果を有効にしてください。", "모의 현상 시간과 국부 계조를 조절합니다. 현상 효과를 먼저 높이세요."],
  "調整顯影影響的擴散範圍，以原圖長邊百分比表示；需啟用顯影效果。": ["Development diffusion radius as a percentage of the image long edge; requires development.", "現像の拡散範囲を原画像長辺の割合で調整。現像効果が必要です。", "현상 확산 범위를 원본 긴 변의 비율로 조절합니다. 현상 효과가 필요합니다."],
  "攪拌越勤，顯影越充分，反差越高，顯影液耗竭造成的局部差異也越小；0 接近靜置顯影，反差柔和。需啟用顯影效果。": ["More agitation develops the film further, raising contrast and reducing local developer exhaustion. 0 is close to stand development with soft contrast. Requires development.", "撹拌が多いほど現像が進んでコントラストが上がり、現像液の消耗による局所差は小さくなります。0 は静止現像に近く、柔らかな階調です。現像効果を有効にしてください。", "교반이 많을수록 현상이 더 진행되어 대비가 높아지고 현상액 소진에 따른 국부 차이는 줄어듭니다. 0은 정지 현상에 가까워 대비가 부드럽습니다. 현상 효과를 먼저 켜세요."],
  "調整柔光擴散範圍，以原圖長邊百分比表示；需先提高柔光強度。": ["Bloom radius as a percentage of the image long edge; requires bloom strength above zero.", "柔光の広がりを原画像長辺の割合で調整。柔光強度が必要です。", "부드러운 광채 범위를 원본 긴 변의 비율로 조절합니다. 광채 강도를 먼저 높이세요."],
  "控制哪些亮部產生柔光；降低可涵蓋更多區域，提高則集中於更亮的部分。": ["Lower thresholds include more areas in bloom; higher values restrict it to brighter highlights.", "下げると柔光の対象が広がり、上げると明るい部分に限定。", "낮추면 광채 영역이 넓어지고 높이면 더 밝은 부분에 제한됩니다."],
  "調整紅暈擴散範圍，以原圖長邊百分比表示；開啟紅暈光環時，光環的大小也一起改變。需先提高紅暈強度。": ["Red halation radius relative to the image long edge; it also scales the halation ring when that is on. Requires halation strength above zero.", "赤いハレーションの範囲を原画像長辺の割合で調整します。光輪を使う場合は、その大きさも変わります。先に強度を上げてください。", "붉은 할레이션 범위를 원본 긴 변의 비율로 조절합니다. 할레이션 고리를 켜면 고리의 크기도 함께 바뀝니다. 강도를 먼저 높이세요."],
  "控制哪些亮部產生紅暈；降低可涵蓋更多亮部，提高則集中於最亮區域。": ["Lower thresholds include more highlights in halation; higher values select the brightest areas.", "下げると赤いハレーションの対象が広がり、上げると最も明るい部分に限定。", "낮추면 붉은 할레이션 영역이 넓어지고 높이면 가장 밝은 부분에 제한됩니다."],
  "調整黑白濾鏡對各種原色明暗的影響；0 不套用，需先選擇濾鏡色彩。": ["Controls how the selected monochrome filter changes original colors into tones; zero disables it.", "選択した白黒フィルターによる色別の明暗変化を調整。0 で無効。", "선택한 흑백 필터의 색상별 명암 변화를 조절합니다. 0은 끕니다."],
  "在輸出照片周圍加入外框；關閉後不加入外框。": ["Adds a border around the output photo.", "出力写真の周囲に枠を追加します。", "출력 사진 주위에 테두리를 추가합니다."],
  "選擇外框的外觀；需先開啟外框。": ["Selects the border appearance; enable the border first.", "枠の外観を選択。先に枠を有効にしてください。", "테두리 모양을 선택합니다. 테두리를 먼저 켜세요."],
  "在照片上加入日期印字；關閉後不顯示日期。": ["Adds a date stamp to the photo.", "写真に日付を印字します。", "사진에 날짜를 표시합니다."],
  "調整目前亮部、中調或暗部分區的明暗；正值提亮，負值壓暗。": ["Adjusts brightness in the current tonal region; positive brightens, negative darkens.", "現在の明部・中間調・暗部の明るさを調整。正で明るく、負で暗くします。", "현재 밝은 영역·중간톤·어두운 영역의 밝기를 조절합니다."],
  "調整目前明暗分區的冷暖；正值偏暖，負值偏冷。": ["Warms or cools the current tonal region; positive is warmer.", "現在の階調領域の色温度を調整。正で暖かく、負で涼しく。", "현재 계조 영역의 색온도를 조절합니다. 양수는 따뜻하게 합니다."],
  "調整目前明暗分區的顆粒量；提高數值加強該區顆粒。": ["Adjusts grain amount in the current tonal region.", "現在の階調領域の粒子量を調整します。", "현재 계조 영역의 입자 양을 조절합니다."],
  "調整此分區語意配方的飽和基調；0 不增加此項調整。": ["Adjusts the saturation basis of this region’s semantic recipe; zero adds no adjustment.", "この領域の語意レシピの彩度基調を調整。0 は追加補正なし。", "이 영역의 의미 기반 레시피 채도 바탕을 조절합니다. 0은 추가 보정하지 않습니다."],
  "調整此分區語意配方的反差；正值加強，負值柔化。": ["Adjusts contrast in this region’s semantic recipe; positive strengthens it, negative softens it.", "この領域のコントラストを調整。正で強め、負で弱めます。", "이 영역의 대비를 조절합니다. 양수는 높이고 음수는 낮춥니다."],
  "調整此分區語意配方的色偏；0 不增加色偏。": ["Adjusts the color tint of this region’s semantic recipe; zero adds no tint.", "この領域の色かぶりを調整。0 は追加なし。", "이 영역의 색조를 조절합니다. 0은 추가하지 않습니다."],
  "調整此分區語意配方的高光層次；無法還原已完全剪裁的細節。": ["Adjusts highlight tones in this region; fully clipped detail cannot be recovered.", "この領域のハイライト階調を調整。完全に失われた細部は復元できません。", "이 영역의 하이라이트 계조를 조절합니다. 완전히 잘린 디테일은 복원할 수 없습니다."],
  "調整此分區語意配方的陰影層次，影響暗部細節呈現。": ["Adjusts shadow tones and detail in this region’s semantic recipe.", "この領域のシャドウ階調と細部を調整します。", "이 영역의 그림자 계조와 디테일을 조절합니다."],
  "提高數值可增加此分區語意配方的褪色感，柔化深色層次。": ["Adds fading to this region’s semantic recipe, softening dark tones.", "この領域の褪色感を増し、暗い階調を柔らかくします。", "이 영역에 빛바랜 느낌을 더하고 어두운 계조를 부드럽게 합니다."],
  "調整此分區語意配方的柔化程度；0 不增加柔化。": ["Controls softness in this region’s semantic recipe; zero adds no softening.", "この領域の柔らかさを調整。0 は追加なし。", "이 영역의 부드러움을 조절합니다. 0은 추가하지 않습니다."],
  "選擇介面語言；自動偵測會依系統語言決定。": ["Selects the interface language; automatic follows the system language.", "表示言語を選択。自動はシステム言語に従います。", "인터페이스 언어를 선택합니다. 자동은 시스템 언어를 따릅니다."],
  "選擇介面明暗與配色，不影響匯出照片。": ["Changes interface appearance without affecting exported photos.", "画面の配色を変更。出力写真には影響しません。", "인터페이스 색상을 바꾸며 출력 사진에는 영향을 주지 않습니다."],
  "控制滑鼠停留時的自動提示；關閉後仍可左鍵點擊有底線的標籤查看說明。": ["Controls automatic hover help; clicking underlined labels still opens help when off.", "マウスを置いた際の自動説明を設定。オフでも下線付きラベルをクリックできます。", "마우스 자동 설명을 설정합니다. 꺼도 밑줄 라벨을 클릭하면 설명이 열립니다."],
  "中性掃描": [
    "Neutral scan",
    "ニュートラルスキャン",
    "중성 스캔"
  ],
  "暖調掃描": [
    "Warm scan",
    "暖色スキャン",
    "따뜻한 스캔"
  ],
  "柔和人像": ["Soft portrait", "ソフトポートレート", "부드러운 인물"],
  "鮮明掃描": ["Vivid scan", "鮮やかスキャン", "선명한 스캔"],
  "冷色清透": ["Cool clean", "クリア寒色", "맑은 쿨톤"],
  "復古褪色": ["Faded vintage", "褪色ヴィンテージ", "빛바랜 빈티지"],
  "中性保留原色；暖調帶暖中調與冷亮部；柔和人像降低彩度與反差；鮮明增加色彩與反差；冷色清透偏冷；復古褪色提亮黑位。皆為藝術風格。": ["Neutral retains color; warm adds warm midtones and cool highlights; soft portrait lowers saturation and contrast; vivid boosts both; cool clean adds cool tones; faded vintage lifts blacks. Artistic styles.", "ニュートラルは原色を維持。暖色は暖かな中間調と涼しいハイライト。人像は低彩度・低コントラスト、鮮やかは両方を強調。寒色は涼しく、褪色は黒を持ち上げます。創作スタイルです。", "중성은 원색 유지, 따뜻한 스타일은 따뜻한 중간톤과 차가운 밝은 영역, 인물은 낮은 채도와 대비, 선명은 높은 채도와 대비, 쿨톤은 차가운 색감, 빈티지는 블랙을 밝힙니다. 예술적 스타일입니다."],
  "數位模擬不使用底片掃描；此區已關閉並停用。選擇底片或原片後可使用。": [
    "Film scanning is off and disabled for digital simulations. Select a film or the original to use it.",
    "デジタルシミュレーションではフィルムスキャンはオフで無効です。フィルムまたはオリジナルを選ぶと使用できます。",
    "디지털 시뮬레이션에서는 필름 스캔이 꺼지고 비활성화됩니다. 필름 또는 원본을 선택하면 사용할 수 있습니다."
  ],
  "選擇一款底片後即可使用掃描。": [
    "Choose a film to enable scanning.",
    "フィルムを選択するとスキャンを使用できます。",
    "필름을 선택하면 스캔을 사용할 수 있습니다."
  ],
  "色彩濃度": [
    "Color density",
    "色の濃度",
    "색 농도"
  ],
  "50 保留原色彩，0 轉為灰階。": [
    "50 retains original colors; 0 converts to grayscale.",
    "50 で元の色を保持し、0 でグレースケールにします。",
    "50은 원래 색상을 유지하고 0은 회색조로 변환합니다."
  ],
  "色層分離": [
    "Color layer separation",
    "色層分離",
    "색층 분리"
  ],
  "校正負片染料在掃描時互相混入的色彩；降低可保留較多混色。": [
    "Correct dye color mixing during negative scanning. Lower values retain more mixing.",
    "ネガのスキャン時の染料の混色を補正します。低い値では混色を多く残します。",
    "네거티브 스캔 시 염료의 혼색을 보정합니다. 낮은 값은 혼색을 더 많이 유지합니다."
  ],
  "掃描雜散光": [
    "Scanner flare",
    "スキャナーの迷光",
    "스캐너 플레어"
  ],
  "模擬掃描器內部漏入的光，改變高密度區的層次與反差；0 關閉。": [
    "Simulate light leaking inside the scanner, changing tonal detail and contrast in dense areas. 0 disables it.",
    "スキャナー内部の迷光を模擬し、高濃度領域の階調とコントラストを変えます。0 で無効です。",
    "스캐너 내부의 누설광을 시뮬레이션하여 고밀도 영역의 계조와 대비를 바꿉니다. 0은 비활성화합니다."
  ],
  "中調冷暖": [
    "Midtone warmth",
    "中間調の色温度",
    "중간 영역 온도"
  ],
  "正值偏暖黃，負值偏冷藍；在目前掃描風格上微調。": [
    "Positive values add warm yellow; negative add cool blue. Fine-tunes the current scan style.",
    "正で暖かい黄、負で涼しい青にします。現在のスキャンスタイルを微調整します。",
    "양수는 따뜻한 노랑, 음수는 차가운 파랑을 더합니다. 현재 스캔 스타일을 미세 조정합니다."
  ],
  "亮部冷暖": [
    "Highlight warmth",
    "ハイライトの色温度",
    "밝은 영역 온도"
  ],
  "正值偏暖黃，負值偏冷藍；接近純白時逐漸減弱染色。": [
    "Positive adds warm yellow; negative adds cool blue. Tint fades near pure white.",
    "正で暖かい黄、負で涼しい青にします。純白に近づくほど着色が弱まります。",
    "양수는 따뜻한 노랑, 음수는 차가운 파랑을 더합니다. 순백에 가까울수록 색조가 약해집니다."
  ],
  "外框與浮水印": [
    "Frame and watermark",
    "フレームと透かし",
    "프레임 및 워터마크"
  ],
  "外框樣式": [
    "Frame style",
    "フレームのスタイル",
    "프레임 스타일"
  ],
  "日期": [
    "Date",
    "日付",
    "날짜"
  ],
  "日期格式": [
    "Date format",
    "日付形式",
    "날짜 형식"
  ],
  "日期來源": ["Date source", "日付の種類", "날짜 기준"],
  "拍攝日期": ["Date taken", "撮影日", "촬영 날짜"],
  "今天": ["Today", "今日", "오늘"],
  "拍攝日期取自照片的拍攝資料；照片沒有紀錄時改印今天。": ["Date taken comes from the photo's capture data. If none is recorded, today's date is used.", "撮影日は写真の撮影情報から読み取ります。記録がない写真には今日の日付を写し込みます。", "촬영 날짜는 사진의 촬영 정보에서 가져옵니다. 기록이 없으면 오늘 날짜를 찍습니다."],
  "以日期背相機的橘紅色數位印字與柔和光暈，把日期印在照片右下角。": ["Stamps the date in the lower right corner in the orange-red digits and soft glow of a camera date back.", "デート機能付きカメラの赤橙色の数字と柔らかな光で、写真の右下に日付を写し込みます。", "날짜 기능 카메라의 적황색 숫자와 부드러운 빛으로 사진 오른쪽 아래에 날짜를 찍습니다."],
  "所有影像分析都在裝置端執行，模型與照片不離開你的裝置。": [
    "All image analysis runs on-device. Models and photos stay on your device.",
    "すべての画像分析はデバイス内で実行されます。モデルと写真は外部に送信されません。",
    "모든 이미지 분석은 기기에서 실행됩니다. 모델과 사진은 기기 밖으로 전송되지 않습니다."
  ],
  "大小待下載時確認": [
    "Size confirmed at download",
    "サイズはダウンロード時に確認",
    "다운로드 시 크기 확인"
  ],
  "請選擇檔案": [
    "Choose a file",
    "ファイルを選択",
    "파일 선택"
  ],
  "從 Hugging Face 搜尋或輸入模型網址。MLX 會下載完整資料夾；GGUF 請搭配對應的視覺編碼器。": [
    "Search Hugging Face or enter a model URL. MLX downloads the full folder; GGUF requires a matching vision encoder.",
    "Hugging Face を検索するかモデル URL を入力してください。MLX はフォルダ全体をダウンロードし、GGUF は対応する視覚エンコーダーが必要です。",
    "Hugging Face를 검색하거나 모델 URL을 입력하세요. MLX는 전체 폴더를 다운로드하며 GGUF는 호환되는 비전 인코더가 필요합니다."
  ],
  "模型下載": [
    "Download models",
    "モデルのダウンロード",
    "모델 다운로드"
  ],
  "格式": [
    "Format",
    "形式",
    "형식"
  ],
  "例如 Qwen3.5 或 mlx-community/Qwen3.5-4B-4bit": [
    "For example, Qwen3.5 or mlx-community/Qwen3.5-4B-4bit",
    "例：Qwen3.5 または mlx-community/Qwen3.5-4B-4bit",
    "예: Qwen3.5 또는 mlx-community/Qwen3.5-4B-4bit"
  ],
  "模型名稱或 Repository": [
    "Model name or repository",
    "モデル名またはリポジトリ",
    "모델 이름 또는 저장소"
  ],
  "查詢模型": [
    "Search models",
    "モデルを検索",
    "모델 검색"
  ],
  "僅列出 2026 年起發表、支援照片分析的模型。選項隨上方格式切換，點選可查看檔案與下載大小。": [
    "Only photo-analysis models released in 2026 or later are listed. Options follow the format above; select one to view files and download size.",
    "2026 年以降に公開された写真分析対応モデルのみを表示します。上の形式に応じて候補が切り替わり、選択するとファイルとサイズを確認できます。",
    "2026년 이후 출시된 사진 분석 지원 모델만 표시합니다. 위 형식에 따라 목록이 바뀌며 선택하면 파일과 다운로드 크기를 볼 수 있습니다."
  ],
  "快速查看": [
    "Quick look",
    "クイック確認",
    "빠른 보기"
  ],
  "· 發表於": [
    "· Released",
    "· 公開日",
    "· 출시"
  ],
  "· 4-bit 量化": [
    "· 4-bit quantized",
    "· 4-bit 量子化",
    "· 4비트 양자화"
  ],
  "· 含視覺 mmproj": [
    "· Includes vision mmproj",
    "· 視覚 mmproj を含む",
    "· 비전 mmproj 포함"
  ],
  "搜尋名稱或貼上 Hugging Face repository。": [
    "Search a name or paste a Hugging Face repository.",
    "名前を検索するか Hugging Face リポジトリを貼り付けてください。",
    "이름을 검색하거나 Hugging Face 저장소를 붙여 넣으세요."
  ],
  "按查詢模型以取得此格式的模型。": [
    "Search models to list options for this format.",
    "モデルを検索して、この形式の候補を取得してください。",
    "모델을 검색하여 이 형식의 목록을 가져오세요."
  ],
  "取消查詢": [
    "Cancel search",
    "検索をキャンセル",
    "검색 취소"
  ],
  "搜尋結果": [
    "Search results",
    "検索結果",
    "검색 결과"
  ],
  "選擇模型以查看檔案": [
    "Select a model to view files",
    "モデルを選択してファイルを表示",
    "모델을 선택하여 파일 보기"
  ],
  "固定版本": [
    "Pinned revision",
    "固定リビジョン",
    "고정 버전"
  ],
  "個檔案 ·": [
    "files ·",
    "ファイル ·",
    "개 파일 ·"
  ],
  "GGUF 主模型": [
    "GGUF main model",
    "GGUF メインモデル",
    "GGUF 기본 모델"
  ],
  "對應的 mmproj": [
    "Matching mmproj",
    "対応する mmproj",
    "호환되는 mmproj"
  ],
  "下載並使用模型": [
    "Download and use model",
    "モデルをダウンロードして使用",
    "모델 다운로드 및 사용"
  ],
  "（無法使用）": [
    "(Unavailable)",
    "（使用不可）",
    "(사용 불가)"
  ],
  "支援 GGUF（主模型＋mmproj）與 MLX 視覺模型。選取上層目錄後，可直接切換其中的模型。": [
    "Supports GGUF (main model + mmproj) and MLX vision models. Choose a parent folder to switch between its models.",
    "GGUF（メインモデル＋mmproj）と MLX 視覚モデルに対応。親フォルダを選択すると、その中のモデルを切り替えられます。",
    "GGUF(기본 모델 + mmproj)와 MLX 비전 모델을 지원합니다. 상위 폴더를 선택하면 내부 모델을 전환할 수 있습니다."
  ],
  "本機模型": [
    "Local models",
    "ローカルモデル",
    "로컬 모델"
  ],
  "匯入模型檔案": [
    "Import model files",
    "モデルファイルを読み込む",
    "모델 파일 가져오기"
  ],
  "尚未選取目錄；也可以從下方切換已匯入或下載的模型。": [
    "No folder selected. You can also switch between imported or downloaded models below.",
    "フォルダが未選択です。下から読み込み済み・ダウンロード済みのモデルを切り替えることもできます。",
    "선택한 폴더가 없습니다. 아래에서 가져오거나 다운로드한 모델을 전환할 수도 있습니다."
  ],
  "目錄中的模型會直接使用原始檔案，不會複製。": [
    "Models in this folder use their original files without copying.",
    "フォルダ内のモデルはコピーせず、元のファイルを直接使用します。",
    "이 폴더의 모델은 복사하지 않고 원본 파일을 직접 사용합니다."
  ],
  "取消掃描": [
    "Cancel scan",
    "スキャンをキャンセル",
    "스캔 취소"
  ],
  "使用的模型": [
    "Active model",
    "使用するモデル",
    "사용할 모델"
  ],
  "模型已就緒。": [
    "Model ready.",
    "モデルの準備ができました。",
    "모델이 준비되었습니다."
  ],
  "請選擇可用的 GGUF 或 MLX 視覺模型。": [
    "Select an available GGUF or MLX vision model.",
    "使用可能な GGUF または MLX 視覚モデルを選択してください。",
    "사용 가능한 GGUF 또는 MLX 비전 모델을 선택하세요."
  ],
  "模型或 mmproj 不完整，無法使用。": [
    "The model or mmproj is incomplete and cannot be used.",
    "モデルまたは mmproj が不完全で使用できません。",
    "모델 또는 mmproj가 불완전하여 사용할 수 없습니다."
  ],
  "此目錄沒有可列出的 GGUF 或 MLX 視覺模型。請確認檔案位置與格式。": [
    "No GGUF or MLX vision models found in this folder. Check file locations and formats.",
    "このフォルダに GGUF または MLX 視覚モデルがありません。ファイルの場所と形式を確認してください。",
    "이 폴더에 GGUF 또는 MLX 비전 모델이 없습니다. 파일 위치와 형식을 확인하세요."
  ],
  "正在取消匯入": [
    "Cancelling import",
    "読み込みをキャンセル中",
    "가져오기 취소 중"
  ],
  "正在匯入模型": [
    "Importing model",
    "モデルを読み込み中",
    "모델 가져오는 중"
  ],
  "取消匯入": [
    "Cancel import",
    "読み込みをキャンセル",
    "가져오기 취소"
  ],
  "正在下載": [
    "Downloading",
    "ダウンロード中",
    "다운로드 중"
  ],
  "模型下載進度": [
    "Model download progress",
    "モデルのダウンロード進行状況",
    "모델 다운로드 진행률"
  ],
  "取消下載": [
    "Cancel download",
    "ダウンロードをキャンセル",
    "다운로드 취소"
  ],
  "預設關閉，使用最長邊 2048 px 的處理縮圖；開啟後使用原檔。若設備效能不足，建議關閉以加快操作。": [
    "Off by default, using a processing thumbnail with a 2048 px long edge. Enable to edit the original. Leave off for faster operation on less powerful devices.",
    "初期設定ではオフで、長辺 2048 px の処理用画像を使用します。オンにすると元画像を使用します。処理性能が低い機器ではオフにすると操作が速くなります。",
    "기본적으로 꺼져 있으며 긴 변 2048px의 처리용 이미지를 사용합니다. 켜면 원본을 사용합니다. 성능이 낮은 기기에서는 끄면 더 빠르게 작업할 수 있습니다."
  ],
  "依照你的工作方式調整語言、外觀與影像功能。": [
    "Customize language, appearance, and image features for your workflow.",
    "作業に合わせて言語、外観、画像機能を調整できます。",
    "작업 방식에 맞게 언어, 모양, 이미지 기능을 조정하세요."
  ],
  "檢查更新": [
    "Check for updates",
    "アップデートを確認",
    "업데이트 확인"
  ],
  "語言": [
    "Language",
    "言語",
    "언어"
  ],
  "自動偵測": [
    "Automatic",
    "自動検出",
    "자동 감지"
  ],
  "繁體中文": [
    "繁體中文",
    "繁體中文",
    "繁體中文"
  ],
  "英文": [
    "English",
    "English",
    "English"
  ],
  "日文": [
    "日本語",
    "日本語",
    "日本語"
  ],
  "韓語": [
    "한국어",
    "한국어",
    "한국어"
  ],
  "外觀": [
    "Appearance",
    "外観",
    "모양"
  ],
  "舒適": [
    "Comfort",
    "コンフォート",
    "편안함"
  ],
  "明亮": [
    "Light",
    "ライト",
    "밝게"
  ],
  "暗色": [
    "Dark",
    "ダーク",
    "어둡게"
  ],
  "自動顯示功能說明": [
    "Show help automatically",
    "機能説明を自動表示",
    "기능 설명 자동 표시"
  ],
  "使用原檔編輯": [
    "Edit at original resolution",
    "元の解像度で編集",
    "원본 해상도로 편집"
  ],
  "一般": ["General", "一般", "일반"],
  "顯影": ["Develop", "現像", "현상"],
  "關於": ["About", "このアプリについて", "정보"],
  "使用曝光拓展": ["Extended exposure", "露出範囲を拡張", "노출 범위 확장"],
  "顯示所有底片": ["Show all films", "すべてのフィルムを表示", "모든 필름 표시"],
  "· 效果相近的": ["· Similar looks hidden:", "· 似た仕上がりのため非表示：", "· 비슷한 효과라 숨긴 필름:"],
  "款已收起，可在設定開啟「顯示所有底片」": ["(turn on “Show all films” in Settings to see them)", "本（設定の「すべてのフィルムを表示」で表示）", "종 (설정의 ‘모든 필름 표시’에서 볼 수 있음)"],
  "使用更強的高光抑制並保留色彩；EV 值過高時，容易使畫面扁平、缺乏層次。": ["Applies stronger highlight protection while preserving color. Excessively high EV values can make the image look flat and reduce tonal depth.", "より強いハイライト抑制で色を保ちます。EV 値が高すぎると、画像が平坦になり、階調感が失われやすくなります。", "더 강한 하이라이트 억제로 색을 유지합니다. EV 값이 너무 높으면 이미지가 평평해 보이고 명암의 깊이가 줄어들 수 있습니다."],
  "使用新式底片曝光": ["Use new film exposure", "新しいフィルム露出を使用", "새 필름 노출 사용"],
  "使用高光抑制": ["Enable highlight protection", "ハイライト保護を使用", "하이라이트 보호 사용"],
  "啟用 HDR 模擬": [
    "Enable HDR simulation",
    "HDR シミュレーションを有効化",
    "HDR 시뮬레이션 활성화"
  ],
  "本機 MCP 伺服器": [
    "Local MCP server",
    "ローカル MCP サーバー",
    "로컬 MCP 서버"
  ],
  "MCP 狀態": [
    "MCP status",
    "MCP 状態",
    "MCP 상태"
  ],
  "MCP 位址": [
    "MCP address",
    "MCP アドレス",
    "MCP 주소"
  ],
  "用戶端連線設定": [
    "Client connection settings",
    "クライアント接続設定",
    "클라이언트 연결 설정"
  ],
  "複製 MCP 設定": [
    "Copy MCP settings",
    "MCP 設定をコピー",
    "MCP 설정 복사"
  ],
  "設定檔": [
    "Configuration file",
    "設定ファイル",
    "설정 파일"
  ],
  "版本": [
    "Version",
    "バージョン",
    "버전"
  ],
  "無法顯示照片預覽": [
    "Unable to display photo preview",
    "写真プレビューを表示できません",
    "사진 미리보기를 표시할 수 없습니다"
  ],
  "正在載入照片": [
    "Loading photo",
    "写真を読み込み中",
    "사진 불러오는 중"
  ],
  "正在處理原始照片": [
    "Processing original photo",
    "元の写真を処理中",
    "원본 사진 처리 중"
  ],
  "正在顯示照片": [
    "Displaying photo",
    "写真を表示中",
    "사진 표시 중"
  ],
  "請重新載入預覽。": [
    "Please reload the preview.",
    "プレビューを再読み込みしてください。",
    "미리보기를 다시 불러오세요."
  ],
  "原始解析度處理需要一些時間，請稍候。": [
    "Full-resolution processing takes some time. Please wait.",
    "元の解像度での処理には時間がかかります。お待ちください。",
    "원본 해상도 처리에는 시간이 걸립니다. 잠시 기다려 주세요."
  ],
  "請稍候…": [
    "Please wait…",
    "お待ちください…",
    "잠시 기다려 주세요…"
  ],
  "預覽顯示失敗": [
    "Preview failed",
    "プレビューの表示に失敗",
    "미리보기 실패"
  ],
  "正在讀取圖片": [
    "Loading image",
    "画像を読み込み中",
    "이미지 불러오는 중"
  ],
  "正在取消 AI 分析": [
    "Cancelling AI analysis",
    "AI 分析をキャンセル中",
    "AI 분석 취소 중"
  ],
  "AI 正在重新計算中": [
    "AI is recalculating",
    "AI が再計算中",
    "AI 재계산 중"
  ],
  "分析照片並規劃調整參數": [
    "Analyzing photo and planning adjustments",
    "写真を分析して調整パラメータを計画",
    "사진 분석 및 조정 매개변수 계획 중"
  ],
  "正在取消…": [
    "Cancelling…",
    "キャンセル中…",
    "취소 중…"
  ],
  "取消分析": [
    "Cancel analysis",
    "分析をキャンセル",
    "분석 취소"
  ],
  "正在輸出照片": [
    "Exporting photo",
    "写真を書き出し中",
    "사진 내보내는 중"
  ],
  "準備輸出": [
    "Preparing export",
    "書き出しを準備中",
    "내보내기 준비 중"
  ],
  "正在偵測主體遮罩": [
    "Detecting subject mask",
    "被写体マスクを検出中",
    "피사체 마스크 감지 중"
  ],
  "取消偵測": [
    "Cancel detection",
    "検出をキャンセル",
    "감지 취소"
  ],
  "已匯出：": [
    "Exported:",
    "書き出し完了：",
    "내보내기 완료:"
  ],
  "影像正在慢慢顯現": [
    "Your image is slowly developing",
    "画像がゆっくりと浮かび上がっています",
    "이미지가 천천히 나타나고 있습니다"
  ],
  "正在保留色彩與細節": [
    "Preserving color and detail",
    "色と細部を保持しています",
    "색상과 세부 정보를 보존하는 중"
  ],
  "正在儲存照片": [
    "Saving photo",
    "写真を保存中",
    "사진 저장 중"
  ],
  "輸出完成": [
    "Export complete",
    "書き出し完了",
    "내보내기 완료"
  ],
  "定影完成": [
    "Fixing complete",
    "定着完了",
    "정착 완료"
  ],
  "正在定影": [
    "Fixing",
    "定着中",
    "정착 중"
  ],
  "將 ": [
    "Add ",
    "追加：",
    "추가: "
  ],
  " 加入工作台": [
    " to workspace",
    " をワークスペースへ",
    " 작업 공간에"
  ],
  "編輯 ": [
    "Edit ",
    "編集：",
    "편집: "
  ],
  " 的 AI 提示詞": [
    " AI prompt",
    " の AI プロンプト",
    " AI 프롬프트"
  ],
  "AI 計算項目": [
    "AI processing steps",
    "AI 処理項目",
    "AI 처리 단계"
  ],
  "秒": [
    "seconds",
    "秒",
    "초"
  ],
  "匯出照片顯影預覽": [
    "Photo export development preview",
    "写真書き出しの現像プレビュー",
    "사진 내보내기 현상 미리보기"
  ],
  "PHOTO WORKSPACE": [
    "PHOTO WORKSPACE",
    "写真ワークスペース",
    "사진 작업 공간"
  ],
  "FILM COLLECTION": [
    "FILM COLLECTION",
    "フィルムコレクション",
    "필름 컬렉션"
  ],
  "LOCAL AI": [
    "LOCAL AI",
    "ローカル AI",
    "로컬 AI"
  ],
  "SETTINGS": [
    "SETTINGS",
    "設定",
    "설정"
  ],
  "STYLE LIBRARY": [
    "STYLE LIBRARY",
    "スタイルライブラリ",
    "스타일 라이브러리"
  ],
  "AI CORE": [
    "AI CORE",
    "AI コア",
    "AI 코어"
  ],
  "找不到 Web 資源：": [
    "Web resources not found:",
    "Web リソースが見つかりません：",
    "웹 리소스를 찾을 수 없습니다:"
  ],
  "PNG 不含透明度；8 bit 適合分享，16 bit 保留細緻色階。": [
    "PNG has no transparency; 8 bit suits sharing, while 16 bit preserves subtle tones.",
    "PNG は透明度を含みません。8 bit は共有向け、16 bit は細かな階調を保持します。",
    "PNG는 투명도를 포함하지 않습니다. 8비트는 공유에 적합하며 16비트는 섬세한 계조를 유지합니다."
  ],
  "目前風格": [
    "CURRENT LOOK",
    "現在のスタイル",
    "현재 스타일"
  ],
  "目前底片": [
    "CURRENT FILM",
    "現在のフィルム",
    "현재 필름"
  ],
  "偏好設定": [
    "PREFERENCES",
    "環境設定",
    "환경설정"
  ],
  "照片工作台": [
    "PHOTO WORKSPACE",
    "写真ワークスペース",
    "사진 작업 공간"
  ],
  "本機智慧分析": [
    "LOCAL INTELLIGENCE",
    "ローカル AI 分析",
    "로컬 AI 분석"
  ],
  "8 bit RGB PNG，不含透明度，適合一般分享。": [
    "8-bit RGB PNG without transparency, suitable for sharing.",
    "透明度なしの 8 bit RGB PNG。一般的な共有に適しています。",
    "투명도가 없는 8비트 RGB PNG로 일반적인 공유에 적합합니다."
  ],
  "已保留原本的 App，請重新開啟後再試一次。": [
    "Your original app has been preserved. Reopen it and try again.",
    "元の App は保持されています。開き直して再試行してください。",
    "기존 앱이 보존되었습니다. 다시 열고 시도하세요."
  ],
  "更新已安裝": [
    "Update installed",
    "アップデートをインストールしました",
    "업데이트 설치됨"
  ],
  "尚未確認新版已開啟。請手動開啟 App；舊版備份仍保留。": [
    "The new version has not confirmed launch. Open the app manually; the previous version is still backed up.",
    "新バージョンの起動が未確認です。App を手動で開いてください。旧バージョンのバックアップは保持されています。",
    "새 버전 실행이 아직 확인되지 않았습니다. 앱을 직접 여세요. 이전 버전 백업은 유지됩니다."
  ],
  "安裝 RAW 解碼器": ["Install RAW decoder", "RAW デコーダーをインストール", "RAW 디코더 설치"],
  "此 RAW 需要補充解碼器": ["This RAW needs an additional decoder", "この RAW には追加デコーダーが必要です", "이 RAW에는 추가 디코더가 필요합니다"],
  "補充 RAW 解碼器": ["Additional RAW decoder", "追加 RAW デコーダー", "추가 RAW 디코더"],
  "Adobe 官方下載": ["Download from Adobe", "Adobe 公式ダウンロード", "Adobe 공식 다운로드"],
  "重新偵測": ["Check again", "再検出", "다시 검색"],
  "此 RAW 需要補充解碼器。請從 Adobe 官方下載並安裝 DNG Converter，再按「重試」。": ["This RAW needs an additional decoder. Download and install DNG Converter from Adobe, then retry.", "この RAW には追加デコーダーが必要です。Adobe 公式サイトから DNG Converter をインストールして再試行してください。", "이 RAW에는 추가 디코더가 필요합니다. Adobe에서 DNG Converter를 다운로드하여 설치한 다음 다시 시도하세요."],
  "此 RAW 需要另外安裝 Adobe DNG Converter。按「Adobe 官方下載」後，會用預設瀏覽器開啟 Adobe 下載頁面。\n請下載適合系統的版本，完成授權與安裝後，回到照片下方按「重新載入預覽」。原始照片與拍攝 EXIF 會保留。": ["This RAW requires Adobe DNG Converter to be installed separately. Choose “Download from Adobe” to open Adobe’s download page in your default browser.\nDownload the version for your system and complete its license and installation steps. Then choose “Reload preview” below the photo. The original photo and capture EXIF will be preserved.", "この RAW には Adobe DNG Converter の別途インストールが必要です。「Adobe 公式ダウンロード」を押すと、既定のブラウザーで Adobe のダウンロードページが開きます。\n対応する版をダウンロードし、使用許諾とインストールを完了してから、写真の下の「プレビューを再読み込み」を押してください。元の写真と撮影 EXIF は保持されます。", "이 RAW에는 Adobe DNG Converter를 별도로 설치해야 합니다. “Adobe 공식 다운로드”를 누르면 기본 브라우저에서 Adobe 다운로드 페이지가 열립니다.\n시스템에 맞는 버전을 다운로드하고 라이선스 및 설치 절차를 완료한 다음 사진 아래의 “미리보기 다시 불러오기”를 누르세요. 원본 사진과 촬영 EXIF는 보존됩니다."],
  "關閉視窗": ["Close", "閉じる", "닫기"],
  "資料移轉紀錄": ["Migration report", "移行レポート", "데이터 이전 기록"],
  "確認資料移轉": ["Confirm data migration", "データ移行の確認", "데이터 이전 확인"],
  "套用移轉": ["Apply migration", "移行を適用", "이전 적용"],
  "刪除自訂底片": ["Delete custom film", "カスタムフィルムを削除", "사용자 필름 삭제"],
  "刪除已下載模型": ["Delete downloaded model", "ダウンロード済みモデルを削除", "다운로드한 모델 삭제"],
  "刪除模型": ["Delete model", "モデルを削除", "모델 삭제"],
  "複製底片": ["Duplicate film", "フィルムを複製", "필름 복제"],
  "重新命名底片": ["Rename film", "フィルム名を変更", "필름 이름 변경"],
  "重新命名": ["Rename", "名前を変更", "이름 변경"],
  "保留沖洗參數；照片的裁切與修復不會存入底片。": ["Keeps development settings; photo cropping and repairs are not saved in the film.", "現像設定を保存します。写真のトリミングと修復はフィルムに保存されません。", "현상 설정을 저장합니다. 사진의 자르기와 복구 내용은 필름에 저장되지 않습니다."],
  "為選取的照片加入分類。": ["Add a category to the selected photos.", "選択した写真にカテゴリを追加します。", "선택한 사진에 분류를 추가합니다."],
  "刪除「{0}」？目前照片的調整會保留。": ["Delete “{0}”? Adjustments to the current photo will be kept.", "「{0}」を削除しますか？現在の写真の調整は保持されます。", "“{0}”을(를) 삭제할까요? 현재 사진의 조정은 유지됩니다."],
  "將選取的 {0} 張原始照片移到系統垃圾桶？": ["Move the {0} selected original photos to the system trash?", "選択した {0} 枚の元の写真をシステムのゴミ箱に移動しますか？", "선택한 원본 사진 {0}장을 시스템 휴지통으로 이동할까요?"],
  "目前：{0}\n新版：{1} build {2}\n\n將下載並驗證 {3}，保存照片調整後更新 App。": ["Current: {0}\nNew: {1} build {2}\n\nDownloads and verifies {3}, then saves photo adjustments and updates the app.", "現在：{0}\n新バージョン：{1} build {2}\n\n{3} をダウンロードして検証し、写真の調整を保存してからアプリを更新します。", "현재: {0}\n새 버전: {1} build {2}\n\n{3}을(를) 다운로드하고 검증한 후 사진 조정을 저장하고 앱을 업데이트합니다."],
  "正在驗證安裝包與平台引擎…": ["Verifying package and platform engine…", "パッケージとプラットフォームエンジンを検証中…", "패키지와 플랫폼 엔진 검증 중…"],
  "新版已保存的值優先；已移轉項目刪除後不再回灌。移轉前的設定備份保存在 recovery。": ["Values already saved in this version take priority. Deleted migrated items are not imported again. Settings from before migration are backed up in recovery.", "このバージョンで保存済みの値を優先します。移行後に削除した項目は再取り込みしません。移行前の設定は recovery にバックアップされています。", "현재 버전에 저장된 값을 우선합니다. 이전 후 삭제한 항목은 다시 가져오지 않습니다. 이전 전 설정은 recovery에 백업되어 있습니다."],
  "移轉收據：已匯入 {0} 項、保留新版 {1} 項。": ["Migration record: {0} items imported; {1} current-version items retained.", "移行記録：{0} 項目を取り込み、現行バージョンの {1} 項目を保持しました。", "이전 기록: {0}개 항목을 가져왔고 현재 버전의 {1}개 항목을 유지했습니다."],
  "已保存舊照片資產 {0} 份。": ["Saved {0} legacy photo assets.", "旧バージョンの写真アセットを {0} 件保存しました。", "이전 버전의 사진 자료 {0}개를 저장했습니다."],
  "離線原圖可透過「匯入並重新定位」重新對應；完整舊檔保存在 legacy，匯入資料包保存在 imports。": ["Use “Import and relocate” to reconnect offline originals. Complete legacy files are stored in legacy, and imported archives in imports.", "オフラインの元の写真は「取り込みと再配置」で再接続できます。旧ファイル全体は legacy に、取り込んだアーカイブは imports に保存されています。", "“가져오기 및 경로 재지정”으로 오프라인 원본을 다시 연결할 수 있습니다. 이전 파일 전체는 legacy에, 가져온 자료는 imports에 저장됩니다."],
  "目前沒有已記錄的移轉問題。": ["No migration issues are currently recorded.", "現在、移行の問題は記録されていません。", "현재 기록된 이전 문제가 없습니다."],
  "保留原檔：{0}": ["Original retained: {0}", "保持した元のファイル：{0}", "보존된 원본: {0}"],
  "可移入 {0} 張照片；保留新版衝突 {1} 張；未定位 {2} 筆。": ["{0} photos can be imported; {1} current-version conflicts will be retained; {2} entries are unresolved.", "{0} 枚の写真を取り込めます。競合する現行版の {1} 枚を保持し、{2} 件の場所が未解決です。", "사진 {0}장을 가져올 수 있습니다. 충돌하는 현재 버전 {1}장은 유지되며, {2}개 항목의 위치가 확인되지 않았습니다."],
  "原始照片不會改寫。": ["Original photos will not be modified.", "元の写真は変更されません。", "원본 사진은 변경되지 않습니다."],
  "正在準備 FilmDevelop": ["Preparing FilmDevelop", "FilmDevelop を準備中", "FilmDevelop 준비 중"],
  "正在移轉舊版資料": ["Migrating data from the previous version", "旧バージョンのデータを移行中", "이전 버전 데이터 이전 중"],
  "正在匯入 FilmYourPhoto 的設定與照片紀錄。原始照片與舊版資料會保留，完成後即可操作。": ["Importing FilmYourPhoto settings and photo records. Original photos and legacy data are preserved. You can use the app when this finishes.", "FilmYourPhoto の設定と写真の記録を取り込み中です。元の写真と旧データは保持されます。完了後に操作できます。", "FilmYourPhoto 설정과 사진 기록을 가져오는 중입니다. 원본 사진과 이전 데이터는 보존됩니다. 완료되면 앱을 사용할 수 있습니다."],
  "正在載入設定與照片，完成後即可操作。": ["Loading settings and photos. You can use the app when this finishes.", "設定と写真を読み込み中です。完了後に操作できます。", "설정과 사진을 불러오는 중입니다. 완료되면 앱을 사용할 수 있습니다."],
  "載入底片與分類": ["Loading films and categories", "フィルムと分類を読み込み中", "필름과 분류 불러오는 중"],
  "偵測影像處理能力": ["Detecting image processing capabilities", "画像処理機能を確認中", "이미지 처리 기능 확인 중"],
  "移轉舊版設定": ["Migrating previous settings", "旧バージョンの設定を移行中", "이전 버전 설정 이전 중"],
  "保存舊版照片紀錄": ["Preserving previous photo records", "旧バージョンの写真記録を保存中", "이전 버전 사진 기록 보존 중"],
  "掃描舊版照片目錄": ["Scanning previous photo folders", "旧バージョンの写真フォルダを確認中", "이전 사진 폴더 검색 중"],
  "移轉照片調整與分類": ["Migrating photo adjustments and categories", "写真の調整と分類を移行中", "사진 조정 및 분류 이전 중"],
  "儲存移轉結果": ["Saving migration results", "移行結果を保存中", "이전 결과 저장 중"],
  "載入模型與更新設定": ["Loading models and update settings", "モデルと更新設定を読み込み中", "모델 및 업데이트 설정 불러오는 중"],
  "還原上次照片": ["Restoring the previous photo", "前回の写真を復元中", "이전 사진 복원 중"],
  "此階段已處理 {0} / {1} 項": ["This stage: {0} / {1} items processed", "この段階：{0} / {1} 件を処理済み", "현재 단계: {0} / {1}개 처리됨"],
  "已經過 {0} 秒": ["Elapsed: {0} seconds", "経過時間：{0} 秒", "경과 시간: {0}초"],
  "增減感與階調": ["Push, pull & tone", "増感・減感と階調", "증감·감감과 계조"],
  "顆粒與邊緣": ["Grain & edges", "粒子と輪郭", "입자와 윤곽"],
  "色層反差": ["Layer contrast", "色層コントラスト", "색층 대비"],
  "顯影過程": ["Development process", "現像工程", "현상 과정"],
  "印相與影調": ["Printing & tone", "プリントと階調", "인화와 톤"],
  "底片顆粒": ["Film grain", "フィルム粒子", "필름 입자"],
  "清晰度": ["Sharpness", "シャープネス", "선명도"],
  "感光層與色彩": ["Emulsion layers & color", "感光層と色", "감광층과 색"],
  "拍攝條件": ["Shooting conditions", "撮影条件", "촬영 조건"],
  "過期與褪色": ["Expired & faded", "期限切れと退色", "유통기한 경과와 퇴색"],
  "柔光與紅暈": ["Glow & halation", "グローとハレーション", "글로우와 할레이션"],
  "黑白濾鏡": ["Black-and-white filter", "モノクロフィルター", "흑백 필터"],
  "黑白調色與染色": ["Black-and-white toning & tinting", "モノクロの調色と染色", "흑백 조색과 염색"],
  "掃描方式": ["Scanning method", "スキャン方式", "스캔 방식"],
  "相片印製": ["Photo print", "写真プリント", "사진 인화"],
  "掃描色彩與層次": ["Scan color & tone", "スキャンの色と階調", "스캔 색과 계조"],
  "不支援此運算或解析後端": ["Unsupported processing or decoding backend", "対応していない演算またはデコードのバックエンドです", "지원하지 않는 연산 또는 디코딩 백엔드입니다"],
  "此電腦無法使用選取的運算後端": ["This computer can't use the selected processing backend", "このコンピュータでは選択した演算バックエンドを使用できません", "이 컴퓨터에서는 선택한 연산 백엔드를 사용할 수 없습니다"],
  "不支援此 RAW 解析後端": ["Unsupported RAW decoding backend", "対応していない RAW デコードのバックエンドです", "지원하지 않는 RAW 디코딩 백엔드입니다"],
  "系統未提供選取的 RAW 解析器": ["The system doesn't provide the selected RAW decoder", "選択した RAW デコーダーはシステムから提供されていません", "시스템에서 선택한 RAW 디코더를 제공하지 않습니다"],
  "照片已切換，舊調整已取消": ["Photo changed; the previous adjustment was cancelled", "写真が切り替わったため、以前の調整はキャンセルされました", "사진이 전환되어 이전 조정이 취소되었습니다"],
  "底片已切換，舊調整已取消": ["Film changed; the previous adjustment was cancelled", "フィルムが切り替わったため、以前の調整はキャンセルされました", "필름이 전환되어 이전 조정이 취소되었습니다"],
  "拖曳工作已失效": ["The drag operation has expired", "ドラッグ操作は無効になりました", "드래그 작업이 만료되었습니다"],
  "主體遮罩保存": ["Saving subject mask", "被写体マスクの保存", "피사체 마스크 저장"],
  "目前沒有可匯出的照片": ["No photo available to export", "書き出せる写真がありません", "내보낼 수 있는 사진이 없습니다"],
  "輸出副檔名與匯出格式不同，請修正檔名或匯出設定": ["The output extension doesn't match the export format. Correct the filename or export settings", "出力ファイルの拡張子が書き出し形式と異なります。ファイル名または書き出し設定を修正してください", "출력 확장자가 내보내기 형식과 다릅니다. 파일 이름 또는 내보내기 설정을 수정하세요"],
  "請選取照片目錄，以瀏覽下方的照片列表。": ["Select a photo folder to browse the photo list below.", "写真フォルダを選択すると、下の写真一覧を閲覧できます。", "사진 폴더를 선택하면 아래의 사진 목록을 볼 수 있습니다."],
  "舊版設定": ["Previous version settings", "旧バージョンの設定", "이전 버전 설정"],
  "舊照片資產": ["Previous photo assets", "旧写真アセット", "이전 사진 자산"],
  "加速設定": ["Acceleration settings", "高速化設定", "가속 설정"],
  "模型設定": ["Model settings", "モデル設定", "모델 설정"],
  "更新設定": ["Update settings", "更新設定", "업데이트 설정"],
  "影像引擎無法啟動；共用設定與資料管理仍可使用：{0}": ["The image engine couldn't start; shared settings and data management are still available: {0}", "画像エンジンを起動できません。共通設定とデータ管理は引き続き使用できます：{0}", "이미지 엔진을 시작할 수 없습니다. 공유 설정과 데이터 관리는 계속 사용할 수 있습니다: {0}"],
  "影像引擎能力資料不完整": ["Image engine capability data is incomplete", "画像エンジンの機能データが不完全です", "이미지 엔진 기능 데이터가 불완전합니다"],
  "影像引擎解析能力資料不完整": ["Image engine decoding capability data is incomplete", "画像エンジンのデコード機能データが不完全です", "이미지 엔진 디코딩 기능 데이터가 불완전합니다"],
  "共用底片目錄格式錯誤": ["Invalid shared film catalog format", "共通フィルムカタログの形式が正しくありません", "공유 필름 카탈로그 형식이 잘못되었습니다"],
  "底片識別重複": ["Duplicate film identifier", "フィルムの識別子が重複しています", "필름 식별자가 중복됩니다"],
  "共用目錄缺少原片配方": ["The shared catalog is missing the Original recipe", "共通カタログにオリジナルのレシピがありません", "공유 카탈로그에 원본 레시피가 없습니다"],
  "宿主資料尚未就緒：{0}": ["Host data isn't ready yet: {0}", "ホストのデータがまだ準備できていません：{0}", "호스트 데이터가 아직 준비되지 않았습니다: {0}"],
  "請等待目前處理完成": ["Please wait for the current processing to finish", "現在の処理が完了するまでお待ちください", "현재 처리가 끝날 때까지 기다려 주세요"],
  "原生開檔要求已失效": ["The native open-file request has expired", "ネイティブのファイルを開く要求は無効になりました", "네이티브 파일 열기 요청이 만료되었습니다"],
  "選取照片": ["Choose photo", "写真を選択", "사진 선택"],
  "影像": ["Images", "画像", "이미지"],
  "照片已不在目前目錄中": ["The photo is no longer in the current folder", "写真は現在のフォルダにありません", "사진이 현재 폴더에 더 이상 없습니다"],
  "縮圖清單格式不符": ["Invalid thumbnail list format", "サムネイル一覧の形式が正しくありません", "썸네일 목록 형식이 잘못되었습니다"],
  "無法辨識介面操作：{0}": ["Unrecognized interface action: {0}", "認識できない画面操作です：{0}", "인식할 수 없는 인터페이스 작업입니다: {0}"],
  "請選擇一般影像檔案": ["Please choose a regular image file", "通常の画像ファイルを選択してください", "일반 이미지 파일을 선택하세요"],
  "調整紀錄的底片識別不符": ["The film identifier in the adjustment record doesn't match", "調整記録のフィルム識別子が一致しません", "조정 기록의 필름 식별자가 일치하지 않습니다"],
  "請等待匯出完成": ["Please wait for the export to finish", "書き出しが完了するまでお待ちください", "내보내기가 끝날 때까지 기다려 주세요"],
  "資料包底片庫格式錯誤": ["Invalid package film library format", "データパッケージのフィルムライブラリの形式が正しくありません", "데이터 패키지 필름 라이브러리 형식이 잘못되었습니다"],
  "資料包底片識別不符": ["Package film identifier doesn't match", "データパッケージのフィルム識別子が一致しません", "데이터 패키지 필름 식별자가 일치하지 않습니다"],
  "資料包提示詞格式錯誤": ["Invalid package prompt format", "データパッケージのプロンプト形式が正しくありません", "데이터 패키지 프롬프트 형식이 잘못되었습니다"],
  "資料包提示詞底片不存在": ["The film for a package prompt doesn't exist", "データパッケージのプロンプトに対応するフィルムがありません", "데이터 패키지 프롬프트의 필름이 없습니다"],
  "資料包提示詞語言或大小不符": ["Package prompt language or size is invalid", "データパッケージのプロンプトの言語またはサイズが正しくありません", "데이터 패키지 프롬프트의 언어 또는 크기가 올바르지 않습니다"],
  "資料包装飾底片不存在": ["The film for a package decoration doesn't exist", "データパッケージの装飾に対応するフィルムがありません", "데이터 패키지 장식의 필름이 없습니다"],
  "資料包装飾格式錯誤": ["Invalid package decoration format", "データパッケージの装飾の形式が正しくありません", "데이터 패키지 장식 형식이 잘못되었습니다"],
  "資料包装飾包含照片專屬欄位": ["A package decoration contains photo-specific fields", "データパッケージの装飾に写真固有の項目が含まれています", "데이터 패키지 장식에 사진 전용 필드가 포함되어 있습니다"],
  "資料包介面偏好不符": ["Package interface preferences are invalid", "データパッケージの画面設定が正しくありません", "데이터 패키지 인터페이스 환경설정이 올바르지 않습니다"],
  "此對話框已失效": ["This dialog has expired", "このダイアログは無効になりました", "이 대화상자는 만료되었습니다"],
  "照片已切換，操作已取消": ["Photo changed; the operation was cancelled", "写真が切り替わったため、操作はキャンセルされました", "사진이 전환되어 작업이 취소되었습니다"],
  "選項不符": ["Invalid option", "選択肢が正しくありません", "잘못된 선택 항목입니다"],
  "白平衡取樣格式不符": ["Invalid white balance sample format", "ホワイトバランスのサンプル形式が正しくありません", "화이트 밸런스 샘플 형식이 잘못되었습니다"],
  "白平衡取樣超出範圍": ["White balance sample is out of range", "ホワイトバランスのサンプルが範囲外です", "화이트 밸런스 샘플이 범위를 벗어났습니다"],
  "匯入線性色彩校準 JSON": ["Import linear color calibration JSON", "リニア色校正 JSON を読み込む", "선형 색 보정 JSON 가져오기"],
  "請先選取照片": ["Please select a photo first", "先に写真を選択してください", "먼저 사진을 선택하세요"],
  "檔案格式或大小不符": ["Invalid file format or size", "ファイルの形式またはサイズが正しくありません", "파일 형식 또는 크기가 올바르지 않습니다"],
  "檔案超過大小限制": ["File exceeds the size limit", "ファイルがサイズ制限を超えています", "파일이 크기 제한을 초과했습니다"],
  "未知的匯出設定": ["Unknown export setting", "不明な書き出し設定です", "알 수 없는 내보내기 설정입니다"],
  "匯出設定型別錯誤": ["Invalid export setting type", "書き出し設定の型が正しくありません", "내보내기 설정 유형이 잘못되었습니다"],
  "匯出設定超出支援範圍": ["Export setting is outside the supported range", "書き出し設定がサポート範囲外です", "내보내기 설정이 지원 범위를 벗어났습니다"],
  "不得覆寫來源照片": ["The source photo can't be overwritten", "元の写真は上書きできません", "원본 사진은 덮어쓸 수 없습니다"],
  "輸出已存在": ["The output already exists", "出力先はすでに存在します", "출력이 이미 있습니다"],
  "取代匯出檔案失敗：{0}": ["Could not replace the export file: {0}", "書き出しファイルを置き換えられませんでした：{0}", "내보내기 파일을 교체하지 못했습니다: {0}"],
  "輸出不是一般檔案": ["The output isn't a regular file", "出力先が通常のファイルではありません", "출력이 일반 파일이 아닙니다"],
  "目的檔案已被其他操作修改": ["The destination file was modified by another operation", "出力先ファイルは別の操作で変更されています", "대상 파일이 다른 작업에 의해 수정되었습니다"],
  "本機模型正在分析照片": ["A local model is analyzing the photo", "ローカルモデルが写真を分析中です", "로컬 모델이 사진을 분석하고 있습니다"],
  "請先選取照片、底片與可用的本機視覺模型": ["Please first select a photo, a film and an available local vision model", "先に写真、フィルム、使用可能なローカル視覚モデルを選択してください", "먼저 사진, 필름, 사용 가능한 로컬 비전 모델을 선택하세요"],
  "舊照片調整版本不符": ["Unsupported previous photo adjustment version", "旧写真の調整バージョンが対応していません", "이전 사진 조정 버전이 지원되지 않습니다"],
  "舊照片底片不存在": ["The film for a previous photo doesn't exist", "旧写真のフィルムがありません", "이전 사진의 필름이 없습니다"],
  "照片目錄尚未定位：{0}": ["Photo folder not yet located: {0}", "写真フォルダの場所がまだ指定されていません：{0}", "사진 폴더 위치가 아직 지정되지 않았습니다: {0}"],
  "私有原圖不在舊版資料目錄": ["The private original isn't in the previous version's data folder", "非公開の元画像が旧バージョンのデータフォルダにありません", "비공개 원본이 이전 버전 데이터 폴더에 없습니다"],
  "私有原圖與儲存的內容指紋不同": ["The private original doesn't match the stored content fingerprint", "非公開の元画像が保存された内容の指紋と異なります", "비공개 원본이 저장된 콘텐츠 지문과 다릅니다"],
  "舊底片装飾偏好格式錯誤": ["Invalid previous film decoration preference format", "旧フィルム装飾設定の形式が正しくありません", "이전 필름 장식 환경설정 형식이 잘못되었습니다"],
  "移轉紀錄版本不符": ["Mismatched migration record version", "移行記録のバージョンが一致しません", "이전 기록 버전이 일치하지 않습니다"],
  "保留新版": ["Keep current version", "現行バージョンを保持", "현재 버전 유지"],
  "已匯入": ["Imported", "読み込み済み", "가져옴"],
  "找不到指定底片": ["The specified film wasn't found", "指定されたフィルムが見つかりません", "지정한 필름을 찾을 수 없습니다"],
  "名稱需要 1～{0} 個字，且不可含控制字元": ["The name must be 1–{0} characters and can't contain control characters", "名前は 1～{0} 文字で、制御文字は使用できません", "이름은 1~{0}자여야 하며 제어 문자를 포함할 수 없습니다"],
  "已有同名自訂底片": ["A custom film with this name already exists", "同じ名前のカスタムフィルムがすでにあります", "같은 이름의 사용자 필름이 이미 있습니다"],
  "底片勾選設定格式不符": ["Invalid film selection settings format", "フィルムの選択設定の形式が正しくありません", "필름 선택 설정 형식이 잘못되었습니다"],
  "提示詞過長": ["The prompt is too long", "プロンプトが長すぎます", "프롬프트가 너무 깁니다"],
  "底片不存在": ["The film doesn't exist", "フィルムがありません", "필름이 없습니다"],
  "照片調整已變更，請重新儲存底片": ["Photo adjustments have changed. Please save the film again", "写真の調整が変更されました。フィルムを保存し直してください", "사진 조정이 변경되었습니다. 필름을 다시 저장하세요"],
  "底片 JSON": ["Film JSON", "フィルム JSON", "필름 JSON"],
  "請先選取自訂底片": ["Please select a custom film first", "先にカスタムフィルムを選択してください", "먼저 사용자 필름을 선택하세요"],
  "自訂底片不存在": ["The custom film doesn't exist", "カスタムフィルムがありません", "사용자 필름이 없습니다"],
  "匯出底片": ["Export film", "フィルムを書き出す", "필름 내보내기"],
  "刪除底片": ["Delete film", "フィルムを削除", "필름 삭제"],
  "未知底片操作": ["Unknown film operation", "不明なフィルム操作です", "알 수 없는 필름 작업입니다"],
  "底片格式或版本不符": ["Invalid film format or version", "フィルムの形式またはバージョンが正しくありません", "필름 형식 또는 버전이 올바르지 않습니다"],
  "自訂底片識別重複或格式錯誤": ["Duplicate or invalid custom film identifier", "カスタムフィルムの識別子が重複しているか、形式が正しくありません", "사용자 필름 식별자가 중복되었거나 형식이 잘못되었습니다"],
  "資料包項目過多": ["The package has too many items", "データパッケージの項目が多すぎます", "데이터 패키지 항목이 너무 많습니다"],
  "資料包路徑不符": ["Invalid package path", "データパッケージのパスが正しくありません", "데이터 패키지 경로가 올바르지 않습니다"],
  "資料包有未知檔案": ["The package contains unknown files", "データパッケージに不明なファイルがあります", "데이터 패키지에 알 수 없는 파일이 있습니다"],
  "資料包有重複路徑": ["The package contains duplicate paths", "データパッケージに重複するパスがあります", "데이터 패키지에 중복된 경로가 있습니다"],
  "資料包超過大小限制": ["The package exceeds the size limit", "データパッケージがサイズ制限を超えています", "데이터 패키지가 크기 제한을 초과했습니다"],
  "資料包檔案過大": ["A package file is too large", "データパッケージのファイルが大きすぎます", "데이터 패키지 파일이 너무 큽니다"],
  "資料包格式或版本不符": ["Invalid package format or version", "データパッケージの形式またはバージョンが正しくありません", "데이터 패키지 형식 또는 버전이 올바르지 않습니다"],
  "照片相對路徑不符": ["Invalid photo relative path", "写真の相対パスが正しくありません", "사진 상대 경로가 올바르지 않습니다"],
  "重新定位的照片超出指定目錄": ["A relocated photo is outside the specified folder", "再指定した写真が指定フォルダの外にあります", "다시 지정한 사진이 지정한 폴더를 벗어났습니다"],
  "照片文件不完整": ["The photo document is incomplete", "写真のドキュメントが不完全です", "사진 문서가 불완전합니다"],
  "兩筆舊照片對應到同一個新位置，請分開指定目錄": ["Two previous photos map to the same new location. Please specify separate folders", "2 件の旧写真が同じ新しい場所に対応しています。フォルダを別々に指定してください", "이전 사진 두 개가 같은 새 위치에 연결됩니다. 폴더를 따로 지정하세요"],
  "共用修復紀錄衝突": ["Shared repair record conflict", "共通の修復記録が競合しています", "공유 복구 기록 충돌"],
  "共用液化網格紀錄衝突": ["Shared liquify mesh record conflict", "共通のゆがみメッシュ記録が競合しています", "공유 유동화 메시 기록 충돌"],
  "照片配方識別不符": ["Photo recipe identifier doesn't match", "写真レシピの識別子が一致しません", "사진 레시피 식별자가 일치하지 않습니다"],
  "照片所選底片不存在": ["The film selected for the photo doesn't exist", "写真で選択されたフィルムがありません", "사진에서 선택한 필름이 없습니다"],
  "資料包缺少主體遮罩": ["The package is missing a subject mask", "データパッケージに被写体マスクがありません", "데이터 패키지에 피사체 마스크가 없습니다"],
  "資料包主體遮罩完整性檢查失敗": ["Package subject mask failed the integrity check", "データパッケージの被写体マスクが整合性チェックに失敗しました", "데이터 패키지 피사체 마스크의 무결성 검사에 실패했습니다"],
  "資料包分級不符": ["Package ratings are invalid", "データパッケージの評価が正しくありません", "데이터 패키지 평점이 올바르지 않습니다"],
  "照片來源資訊不完整": ["Photo source information is incomplete", "写真の元情報が不完全です", "사진 원본 정보가 불완전합니다"],
  "照片在預覽後已變更，請重新匯入": ["The photo has changed since the preview. Please import again", "プレビュー後に写真が変更されました。もう一度読み込んでください", "미리보기 이후 사진이 변경되었습니다. 다시 가져오세요"],
  "預览後已有新的編輯紀錄，請重新匯入確認衝突": ["There are new edits since the preview. Please import again to confirm the conflicts", "プレビュー後に新しい編集記録があります。もう一度読み込んで競合を確認してください", "미리보기 이후 새 편집 기록이 생겼습니다. 다시 가져와 충돌을 확인하세요"],
  "資料包設定名稱不符": ["Package settings name doesn't match", "データパッケージの設定名が一致しません", "데이터 패키지 설정 이름이 일치하지 않습니다"],
  "資料包設定格式錯誤": ["Invalid package settings format", "データパッケージの設定形式が正しくありません", "데이터 패키지 설정 형식이 잘못되었습니다"],
  "匯出照片資料庫": ["Export photo library", "写真ライブラリを書き出す", "사진 라이브러리 내보내기"],
  "照片資料庫": ["Photo library", "写真ライブラリ", "사진 라이브러리"],
  "資料庫已匯出；原始照片請另行複製。": ["Library exported. Copy the original photos separately.", "ライブラリを書き出しました。元の写真は別途コピーしてください。", "라이브러리를 내보냈습니다. 원본 사진은 따로 복사하세요."],
  "選取照片資料庫": ["Choose photo library", "写真ライブラリを選択", "사진 라이브러리 선택"],
  "液化筆畫識別格式不符": ["Invalid liquify stroke identifier format", "ゆがみストロークの識別子の形式が正しくありません", "유동화 획 식별자 형식이 잘못되었습니다"],
  "液化筆畫缺少網格；清除時請明確傳入 null": ["The liquify stroke is missing a mesh; pass null explicitly to clear it", "ゆがみストロークにメッシュがありません。消去する場合は null を明示的に指定してください", "유동화 획에 메시가 없습니다. 지우려면 null을 명시적으로 전달하세요"],
  "液化筆刷資料格式不符": ["Invalid liquify brush data format", "ゆがみブラシのデータ形式が正しくありません", "유동화 브러시 데이터 형식이 잘못되었습니다"],
  "液化已套用，但無法保存：{0}": ["Liquify was applied but couldn't be saved: {0}", "ゆがみは適用されましたが、保存できませんでした：{0}", "유동화를 적용했지만 저장할 수 없습니다: {0}"],
  "尚無預覽": ["No preview yet", "プレビューはまだありません", "아직 미리보기가 없습니다"],
  "目前有照片處理或對話框進行中": ["A photo is being processed or a dialog is open", "写真の処理中か、ダイアログが開いています", "사진 처리 또는 대화상자가 진행 중입니다"],
  "舊 MCP 設定格式錯誤，請重新複製連線設定": ["Invalid previous MCP settings format. Please copy the connection settings again", "旧 MCP 設定の形式が正しくありません。接続設定をもう一度コピーしてください", "이전 MCP 설정 형식이 잘못되었습니다. 연결 설정을 다시 복사하세요"],
  "舊 MCP 設定無法安全沿用，請重新複製連線設定": ["Previous MCP settings can't be reused safely. Please copy the connection settings again", "旧 MCP 設定は安全に引き継げません。接続設定をもう一度コピーしてください", "이전 MCP 설정을 안전하게 계속 사용할 수 없습니다. 연결 설정을 다시 복사하세요"],
  "模型目錄掃描完成。": ["Model folder scan complete.", "モデルフォルダのスキャンが完了しました。", "모델 폴더 검색을 완료했습니다."],
  "AI 已關閉；選取模型即可啟用。": ["AI is off; select a model to turn it on.", "AI はオフです。モデルを選択すると有効になります。", "AI가 꺼져 있습니다. 모델을 선택하면 사용할 수 있습니다."],
  "請選取完整的本機視覺模型。": ["Please select a complete local vision model.", "完全なローカル視覚モデルを選択してください。", "완전한 로컬 비전 모델을 선택하세요."],
  "MLX 由 Apple Silicon 原生核心執行。": ["MLX runs on the native Apple Silicon core.", "MLX は Apple Silicon ネイティブコアで実行されます。", "MLX는 Apple Silicon 네이티브 코어에서 실행됩니다."],
  "模型管理或推論正在進行中": ["Model management or inference is in progress", "モデルの管理または推論を実行中です", "모델 관리 또는 추론이 진행 중입니다"],
  "已找到 {0} 個模型。": ["Found {0} models.", "{0} 個のモデルが見つかりました。", "모델 {0}개를 찾았습니다."],
  "請等待模型作業完成": ["Please wait for the model operation to finish", "モデルの処理が完了するまでお待ちください", "모델 작업이 끝날 때까지 기다려 주세요"],
  "請選取完整且可使用的模型": ["Please select a complete, usable model", "完全で使用可能なモデルを選択してください", "완전하고 사용 가능한 모델을 선택하세요"],
  "此平台無法使用 MLX，請選取 GGUF": ["MLX isn't available on this platform. Please choose GGUF", "このプラットフォームでは MLX を使用できません。GGUF を選択してください", "이 플랫폼에서는 MLX를 사용할 수 없습니다. GGUF를 선택하세요"],
  "匯入 GGUF 主模型與 mmproj": ["Import GGUF main model and mmproj", "GGUF メインモデルと mmproj を読み込む", "GGUF 주 모델 및 mmproj 가져오기"],
  "請同時選取主模型及對應的 mmproj": ["Please select both the main model and its mmproj", "メインモデルと対応する mmproj を両方選択してください", "주 모델과 해당 mmproj를 함께 선택하세요"],
  "模型預設不存在": ["The model preset doesn't exist", "モデルのプリセットがありません", "모델 프리셋이 없습니다"],
  "模型預設網址不符": ["Invalid model preset URL", "モデルプリセットの URL が正しくありません", "모델 프리셋 URL이 올바르지 않습니다"],
  "模型檔案不存在：{0}": ["Model file doesn't exist: {0}", "モデルファイルがありません：{0}", "모델 파일이 없습니다: {0}"],
  "此模型由外部目錄管理，請使用檔案管理員移除": ["This model is managed in an external folder. Remove it with your file manager", "このモデルは外部フォルダで管理されています。ファイルマネージャーで削除してください", "이 모델은 외부 폴더에서 관리됩니다. 파일 관리자에서 삭제하세요"],
  "模型不在應用程式管理範圍": ["The model is outside the app's managed area", "モデルはアプリの管理範囲外です", "모델이 앱의 관리 범위에 없습니다"],
  "未知模型操作": ["Unknown model operation", "不明なモデル操作です", "알 수 없는 모델 작업입니다"],
  "下載中沒有視覺模型": ["No vision model in the download", "ダウンロード内に視覚モデルがありません", "다운로드에 비전 모델이 없습니다"],
  "模型格式不符": ["Invalid model format", "モデルの形式が正しくありません", "모델 형식이 잘못되었습니다"],
  "選取模型以查看檔案。": ["Select a model to view its files.", "モデルを選択するとファイルを確認できます。", "모델을 선택하면 파일을 볼 수 있습니다."],
  "確認模型檔案後可下載並使用。": ["Review the model files, then download and use it.", "モデルファイルを確認すると、ダウンロードして使用できます。", "모델 파일을 확인한 후 다운로드하여 사용할 수 있습니다."],
  "模型設定版本不符": ["Unsupported model settings version", "モデル設定のバージョンが対応していません", "지원하지 않는 모델 설정 버전입니다"],
  "照片分類資料版本不符": ["Unsupported photo category data version", "写真の分類データのバージョンが対応していません", "지원하지 않는 사진 분류 데이터 버전입니다"],
  "照片分類資料不符": ["Invalid photo category data", "写真の分類データが正しくありません", "사진 분류 데이터가 올바르지 않습니다"],
  "照片分級資料不符": ["Invalid photo rating data", "写真の評価データが正しくありません", "사진 평점 데이터가 올바르지 않습니다"],
  "最近開啟的目錄": ["Recent folders", "最近開いたフォルダ", "최근 연 폴더"],
  "照片已不在目前目錄": ["The photo is no longer in the current folder", "写真は現在のフォルダにありません", "사진이 현재 폴더에 더 이상 없습니다"],
  "顯示於檔案管理員": ["Show in file manager", "ファイルマネージャーで表示", "파일 관리자에서 보기"],
  "照片操作": ["Photo actions", "写真の操作", "사진 작업"],
  "選取批次匯出目錄": ["Choose batch export folder", "一括書き出し先フォルダを選択", "일괄 내보내기 폴더 선택"],
  "清除照片分類": ["Clear photo categories", "写真の分類を解除", "사진 분류 지우기"],
  "移除未使用的分類…": ["Remove unused categories…", "未使用の分類を削除…", "사용하지 않는 분류 삭제…"],
  "此分類仍有照片，請先移除照片的分類標記": ["This category still has photos. Remove the category from those photos first", "この分類にはまだ写真があります。先に写真の分類を解除してください", "이 분류에 아직 사진이 있습니다. 먼저 사진의 분류 표시를 제거하세요"],
  "已有作業進行中": ["An operation is already in progress", "すでに処理を実行中です", "이미 진행 중인 작업이 있습니다"],
  "尚未複製調整參數": ["No adjustments copied yet", "調整パラメータはまだコピーされていません", "아직 조정 매개변수를 복사하지 않았습니다"],
  "照片批次處理": ["Batch photo processing", "写真の一括処理", "사진 일괄 처리"],
  "正在處理": ["Processing", "処理中", "처리 중"],
  "處理完成": ["Processing complete", "処理完了", "처리 완료"],
  "已完成 {0}／{1} 張照片。{2}": ["Completed {0} of {1} photos. {2}", "{1} 枚中 {0} 枚の写真が完了しました。{2}", "사진 {1}장 중 {0}장을 완료했습니다. {2}"],
  "舊照片分類資料不完整": ["Previous photo category data is incomplete", "旧写真の分類データが不完全です", "이전 사진 분류 데이터가 불완전합니다"],
  "請拖入一張可讀取的照片或 RAW 檔案": ["Drop in a readable photo or RAW file", "読み取り可能な写真または RAW ファイルをドラッグしてください", "읽을 수 있는 사진 또는 RAW 파일을 끌어다 놓으세요"],
  "請拖入照片檔案": ["Please drop in a photo file", "写真ファイルをドラッグしてください", "사진 파일을 끌어다 놓으세요"],
  "單次縮圖請求不可超過 48 張": ["A single thumbnail request can't exceed 48 images", "一度のサムネイル要求は 48 枚までです", "썸네일 요청 한 번에 48장을 초과할 수 없습니다"],
  "無法恢復上次目錄，原紀錄已保留：{0}": ["Could not restore the last folder; the record has been kept: {0}", "前回のフォルダを復元できません。記録は保持されています：{0}", "마지막 폴더를 복원할 수 없습니다. 기존 기록은 유지됩니다: {0}"],
  "照片目錄紀錄版本不符": ["Unsupported photo folder record version", "写真フォルダ記録のバージョンが対応していません", "지원하지 않는 사진 폴더 기록 버전입니다"],
  "語言設定不符": ["Invalid language setting", "言語設定が正しくありません", "언어 설정이 올바르지 않습니다"],
  "設定必須是布林值": ["The setting must be a Boolean", "設定はブール値である必要があります", "설정은 부울 값이어야 합니다"],
  "未知設定": ["Unknown setting", "不明な設定です", "알 수 없는 설정입니다"],
  "選取預設匯出目錄": ["Choose default export folder", "既定の書き出しフォルダを選択", "기본 내보내기 폴더 선택"],
  "設定版本不支援，原檔已保留": ["Unsupported settings version; the original file has been kept", "設定のバージョンに対応していません。元のファイルは保持されています", "지원하지 않는 설정 버전입니다. 원본 파일은 유지됩니다"],
  "請等待目前照片處理完成": ["Please wait for the current photo to finish processing", "現在の写真の処理が完了するまでお待ちください", "현재 사진 처리가 끝날 때까지 기다려 주세요"],
  "修復筆刷資料無效或過大": ["Repair brush data is invalid or too large", "修復ブラシのデータが無効か大きすぎます", "복구 브러시 데이터가 잘못되었거나 너무 큽니다"],
  "正在準備本機修復工具": ["Preparing the local repair tool", "ローカル修復ツールを準備中", "로컬 복구 도구 준비 중"],
  "正在修復塗抹區域": ["Repairing the painted area", "塗った範囲を修復中", "칠한 영역 복구 중"],
  "修復引擎回覆不完整": ["Incomplete response from the repair engine", "修復エンジンの応答が不完全です", "복구 엔진의 응답이 불완전합니다"],
  "修復紀錄過大，請先匯出成品再繼續": ["The repair record is too large. Export the result before continuing", "修復記録が大きすぎます。書き出してから続けてください", "복구 기록이 너무 큽니다. 결과물을 내보낸 후 계속하세요"],
  "首次使用：正在下載修復模型": ["First use: downloading the repair model", "初回使用：修復モデルをダウンロード中", "처음 사용: 복구 모델 다운로드 중"],
  "舊分類文件格式或版本不符": ["Invalid previous category document format or version", "旧分類ドキュメントの形式またはバージョンが正しくありません", "이전 분류 문서의 형식 또는 버전이 올바르지 않습니다"],
  "可用分類暫時未能保存：{0}": ["Available categories couldn't be saved for now: {0}", "使用可能な分類を一時的に保存できませんでした：{0}", "사용 가능한 분류를 일시적으로 저장하지 못했습니다: {0}"],
  "設定不能是空值": ["The setting can't be empty", "設定を空にすることはできません", "설정은 비어 있을 수 없습니다"],
  "匯出設定格式錯誤": ["Invalid export settings format", "書き出し設定の形式が正しくありません", "내보내기 설정 형식이 잘못되었습니다"],
  "介面語言不符": ["Invalid interface language", "画面の言語が正しくありません", "인터페이스 언어가 올바르지 않습니다"],
  "提示詞語言不符": ["Invalid prompt language", "プロンプトの言語が正しくありません", "프롬프트 언어가 올바르지 않습니다"],
  "計算加速設定不符": ["Invalid compute acceleration setting", "計算高速化の設定が正しくありません", "연산 가속 설정이 올바르지 않습니다"],
  "RAW 解析設定不符": ["Invalid RAW decoding setting", "RAW デコード設定が正しくありません", "RAW 디코딩 설정이 올바르지 않습니다"],
  "設定版本不支援": ["Unsupported settings version", "対応していない設定バージョンです", "지원하지 않는 설정 버전입니다"],
  "分類文件格式或版本不符": ["Invalid category document format or version", "分類ドキュメントの形式またはバージョンが正しくありません", "분류 문서의 형식 또는 버전이 올바르지 않습니다"],
  "已隔離不合法的介面偏好": ["Invalid interface preferences have been quarantined", "不正な画面設定を隔離しました", "잘못된 인터페이스 환경설정을 격리했습니다"],
  "介面偏好名稱不符": ["Invalid interface preference name", "画面設定の名前が正しくありません", "인터페이스 환경설정 이름이 올바르지 않습니다"],
  "介面偏好內容不符": ["Invalid interface preference content", "画面設定の内容が正しくありません", "인터페이스 환경설정 내용이 올바르지 않습니다"],
  "目前已是最新版本：{0}": ["You're up to date: {0}", "最新バージョンです：{0}", "이미 최신 버전입니다: {0}"],
  "請先等待目前工作完成": ["Please wait for the current task to finish", "現在の作業が完了するまでお待ちください", "현재 작업이 끝날 때까지 기다려 주세요"],
  "更新通知版本不符": ["Unsupported update notification version", "更新通知のバージョンが対応していません", "지원하지 않는 업데이트 알림 버전입니다"],
  "更新紀錄版本不符": ["Unsupported update record version", "更新記録のバージョンが対応していません", "지원하지 않는 업데이트 기록 버전입니다"],
  "更新未完成，已還原原本的程式；照片與設定均保留。": ["The update didn't finish, so the previous app was restored. Your photos and settings are intact.", "更新が完了しなかったため、元のアプリに戻しました。写真と設定は保持されています。", "업데이트가 완료되지 않아 원래 프로그램을 복원했습니다. 사진과 설정은 그대로 유지됩니다."],
  "更新檢查或下載正在進行": ["An update check or download is in progress", "更新の確認またはダウンロードを実行中です", "업데이트 확인 또는 다운로드가 진행 중입니다"],
  "正在檢查 GitHub 最新版本": ["Checking GitHub for the latest version", "GitHub の最新バージョンを確認中", "GitHub 최신 버전 확인 중"],
  "引擎請求超過大小限制": ["The engine request exceeds the size limit", "エンジンへの要求がサイズ制限を超えています", "엔진 요청이 크기 제한을 초과했습니다"],
  "原生引擎回覆格式、工作 ID 或順序不符": ["Native engine response format, job ID or order doesn't match", "ネイティブエンジンの応答の形式、ジョブ ID または順序が正しくありません", "네이티브 엔진 응답의 형식, 작업 ID 또는 순서가 올바르지 않습니다"],
  "匯出不可覆蓋原始照片": ["The export can't overwrite the original photo", "書き出しで元の写真を上書きすることはできません", "내보내기로 원본 사진을 덮어쓸 수 없습니다"],
  "匯出檔案已存在，請選擇另一個名稱": ["The export file already exists. Please choose another name", "書き出しファイルはすでに存在します。別の名前を指定してください", "내보내기 파일이 이미 있습니다. 다른 이름을 선택하세요"],
  "寫入 EXIF 失敗：{0}": ["Could not write EXIF: {0}", "EXIF の書き込みに失敗しました：{0}", "EXIF 쓰기 실패: {0}"],
  "原生引擎未產生成品：{0}": ["The native engine produced no output: {0}", "ネイティブエンジンが出力ファイルを生成しませんでした：{0}", "네이티브 엔진이 결과물을 생성하지 않았습니다: {0}"],
  "同步匯出檔案失敗：{0}": ["Could not sync the export file: {0}", "書き出しファイルの同期に失敗しました：{0}", "내보내기 파일 동기화 실패: {0}"],
  "原生引擎成品為空或格式不符": ["Native engine output is empty or has an invalid format", "ネイティブエンジンの出力が空か、形式が正しくありません", "네이티브 엔진 결과물이 비어 있거나 형식이 잘못되었습니다"],
  "發布成品失敗：{0}": ["Could not publish the output: {0}", "出力ファイルの確定に失敗しました：{0}", "결과물 게시 실패: {0}"],
  "來源必須為一般影像檔案": ["The source must be a regular image file", "元ファイルは通常の画像ファイルである必要があります", "원본은 일반 이미지 파일이어야 합니다"],
  "來源在讀取時已變更，請重試": ["The source changed while being read. Please try again", "読み込み中に元ファイルが変更されました。再試行してください", "읽는 중에 원본이 변경되었습니다. 다시 시도하세요"],
  "預覽請求未完整結束": ["The preview request didn't finish completely", "プレビュー要求が完全に終了しませんでした", "미리보기 요청이 완전히 끝나지 않았습니다"],
  "請求包含未知欄位": ["The request contains unknown fields", "要求に不明な項目が含まれています", "요청에 알 수 없는 필드가 있습니다"],
  "不支援此引擎契約版本": ["Unsupported engine contract version", "対応していないエンジン契約バージョンです", "지원하지 않는 엔진 계약 버전입니다"],
  "預覽快取只保留目前照片；取消或閒置回收後重新建立": ["The preview cache keeps only the current photo; it is rebuilt after cancellation or idle reclaim", "プレビューキャッシュは現在の写真のみを保持します。キャンセルまたはアイドル回収の後は再作成されます", "미리보기 캐시는 현재 사진만 보관하며, 취소 또는 유휴 회수 후 다시 만듭니다"],
  "無法準備分析照片": ["Could not prepare the photo for analysis", "分析用の写真を準備できません", "분석할 사진을 준비할 수 없습니다"],
  "推論參數無效": ["Invalid inference parameters", "推論パラメータが無効です", "추론 매개변수가 잘못되었습니다"],
  "預覽工作不得用於匯出": ["A preview job can't be used for export", "プレビュー用ジョブは書き出しに使用できません", "미리보기 작업은 내보내기에 사용할 수 없습니다"],
  "無法讀取照片資訊": ["Unable to read photo information", "写真の情報を読み取れません", "사진 정보를 읽을 수 없습니다"],
  "不支援的引擎操作：{0}": ["Unsupported engine operation: {0}", "対応していないエンジン操作です：{0}", "지원하지 않는 엔진 작업입니다: {0}"],
  "主體遮罩含非有限權重": ["The subject mask contains non-finite weights", "被写体マスクに有限でない重みが含まれています", "피사체 마스크에 유한하지 않은 가중치가 있습니다"],
  "RAW 顯影版本不符": ["Unsupported RAW development version", "RAW 現像のバージョンが対応していません", "지원하지 않는 RAW 현상 버전입니다"],
  "此 RAW 壓縮方式需要補充解碼器": ["This RAW compression needs an additional decoder", "この RAW 圧縮方式には追加デコーダーが必要です", "이 RAW 압축 방식에는 추가 디코더가 필요합니다"],
  "無法解碼來源照片": ["Unable to decode the source photo", "元の写真をデコードできません", "원본 사진을 디코딩할 수 없습니다"],
  "縮圖大小不符": ["Invalid thumbnail size", "サムネイルのサイズが正しくありません", "썸네일 크기가 올바르지 않습니다"],
  "縮圖來源必須是一般影像檔案": ["The thumbnail source must be a regular image file", "サムネイルの元ファイルは通常の画像ファイルである必要があります", "썸네일 원본은 일반 이미지 파일이어야 합니다"],
  "無法讀取此照片的縮圖": ["Unable to read this photo's thumbnail", "この写真のサムネイルを読み込めません", "이 사진의 썸네일을 읽을 수 없습니다"],
  "無法產生照片縮圖": ["Unable to create the photo thumbnail", "写真のサムネイルを作成できません", "사진 썸네일을 만들 수 없습니다"],
  "請求缺少必要欄位或包含未知欄位": ["The request is missing required fields or contains unknown fields", "要求に必須項目がないか、不明な項目が含まれています", "요청에 필수 필드가 없거나 알 수 없는 필드가 있습니다"],
  "引擎只接受已正規化的 schema 12 配方": ["The engine accepts only normalized schema 12 recipes", "エンジンは正規化済みの schema 12 レシピのみ受け付けます", "엔진은 정규화된 schema 12 레시피만 허용합니다"],
  "配方缺少欄位、包含未知值或尚未正規化": ["The recipe is missing fields, contains unknown values or isn't normalized", "レシピに項目の不足や不明な値があるか、正規化されていません", "레시피에 필드가 없거나 알 수 없는 값이 있거나 정규화되지 않았습니다"],
  "編輯圖設定不符": ["Invalid edit image settings", "編集画像の設定が正しくありません", "편집 이미지 설정이 올바르지 않습니다"],
  "解析、運算或匯出設定不符": ["Invalid decoding, processing or export settings", "デコード、演算、または書き出しの設定が正しくありません", "디코딩, 연산 또는 내보내기 설정이 올바르지 않습니다"],
  "引擎只接受尚不存在的工作暫存成品": ["The engine accepts only temporary job output that doesn't exist yet", "エンジンはまだ存在しない作業用一時出力のみ受け付けます", "엔진은 아직 존재하지 않는 작업 임시 결과물만 허용합니다"],
  "修復紀錄不完整或影像無法解碼": ["The repair record is incomplete or the image can't be decoded", "修復記録が不完全か、画像をデコードできません", "복구 기록이 불완전하거나 이미지를 디코딩할 수 없습니다"],
  "無法產生原圖比較": ["Unable to create the original comparison", "元画像との比較を作成できません", "원본 비교를 만들 수 없습니다"],
  "主體遮罩尺寸不符": ["Invalid subject mask dimensions", "被写体マスクの寸法が正しくありません", "피사체 마스크 크기가 올바르지 않습니다"],
  "完整渲染或成品編碼未完成": ["Full rendering or output encoding didn't finish", "フルレンダリングまたは出力のエンコードが完了していません", "전체 렌더링 또는 결과물 인코딩이 완료되지 않았습니다"],
  "引擎回覆超過大小限制": ["The engine response exceeds the size limit", "エンジンの応答がサイズ制限を超えています", "엔진 응답이 크기 제한을 초과했습니다"],
  "無法產生來源編輯圖": ["Unable to create the source edit image", "元の編集画像を作成できません", "원본 편집 이미지를 만들 수 없습니다"],
  "工作階段不接受此種工作": ["The session doesn't accept this kind of job", "このセッションはこの種類のジョブを受け付けません", "이 세션은 해당 종류의 작업을 허용하지 않습니다"],
  "MLX 推論參數無效": ["Invalid MLX inference parameters", "MLX の推論パラメータが無効です", "MLX 추론 매개변수가 잘못되었습니다"],
  "MLX 請求過大": ["The MLX request is too large", "MLX の要求が大きすぎます", "MLX 요청이 너무 큽니다"],
  "MLX 輸出過長": ["The MLX output is too long", "MLX の出力が長すぎます", "MLX 출력이 너무 깁니다"],
  "MLX 回覆格式不符：{0}": ["Invalid MLX response format: {0}", "MLX の応答形式が正しくありません：{0}", "MLX 응답 형식이 잘못되었습니다: {0}"],
  "MLX 推論中止：{0}；{1}": ["MLX inference aborted: {0}; {1}", "MLX の推論が中止されました：{0}；{1}", "MLX 추론이 중단되었습니다: {0}; {1}"],
  "MLX 未產生回應": ["MLX produced no response", "MLX が応答を生成しませんでした", "MLX가 응답을 생성하지 않았습니다"],
  "無法啟動原生引擎：{0}": ["Could not start the native engine: {0}", "ネイティブエンジンを起動できません：{0}", "네이티브 엔진을 시작할 수 없습니다: {0}"],
  "原生引擎中止：{0}；{1}": ["The native engine aborted: {0}; {1}", "ネイティブエンジンが中止されました：{0}；{1}", "네이티브 엔진이 중단되었습니다: {0}; {1}"],
  "原生引擎未回傳完成結果": ["The native engine didn't return a completion result", "ネイティブエンジンが完了結果を返しませんでした", "네이티브 엔진이 완료 결과를 반환하지 않았습니다"],
  "原生引擎回覆格式或工作識別不符": ["Native engine response format or job identifier doesn't match", "ネイティブエンジンの応答形式またはジョブ識別子が正しくありません", "네이티브 엔진 응답 형식 또는 작업 식별자가 올바르지 않습니다"],
  "原生引擎進度格式錯誤": ["Invalid native engine progress format", "ネイティブエンジンの進捗形式が正しくありません", "네이티브 엔진 진행률 형식이 잘못되었습니다"],
  "完成回覆不可包含錯誤": ["A completion response can't contain an error", "完了応答にエラーを含めることはできません", "완료 응답에는 오류가 포함될 수 없습니다"],
  "原生引擎錯誤回覆缺少原因": ["The native engine error response has no reason", "ネイティブエンジンのエラー応答に原因がありません", "네이티브 엔진 오류 응답에 원인이 없습니다"],
  "原生引擎回覆類型不支援": ["Unsupported native engine response type", "対応していないネイティブエンジンの応答タイプです", "지원하지 않는 네이티브 엔진 응답 유형입니다"],
  "RAW 來源在讀取時已變更，請重試": ["The RAW source changed while being read. Please try again", "読み込み中に RAW 元ファイルが変更されました。再試行してください", "읽는 중에 RAW 원본이 변경되었습니다. 다시 시도하세요"],
  "DNG Converter 路徑必須是完整路徑": ["The DNG Converter path must be a full path", "DNG Converter のパスはフルパスである必要があります", "DNG Converter 경로는 전체 경로여야 합니다"],
  "此來源不符合補充 RAW 解碼的條件": ["This source doesn't qualify for additional RAW decoding", "この元ファイルは追加 RAW デコードの条件を満たしていません", "이 원본은 추가 RAW 디코딩 조건에 해당하지 않습니다"],
  "補充 RAW 解碼失敗，請確認 Adobe DNG Converter 支援此相機：{0}": ["Additional RAW decoding failed. Check that Adobe DNG Converter supports this camera: {0}", "追加 RAW デコードに失敗しました。Adobe DNG Converter がこのカメラに対応しているか確認してください：{0}", "추가 RAW 디코딩에 실패했습니다. Adobe DNG Converter가 이 카메라를 지원하는지 확인하세요: {0}"],
  "補充解碼未產生有效的 RAW 檔案": ["Additional decoding didn't produce a valid RAW file", "追加デコードで有効な RAW ファイルが生成されませんでした", "추가 디코딩에서 유효한 RAW 파일이 생성되지 않았습니다"],
  "補充解碼未保留完整 RAW 感光資料": ["Additional decoding didn't preserve the complete RAW sensor data", "追加デコードで RAW センサーデータが完全に保持されませんでした", "추가 디코딩에서 RAW 센서 데이터가 완전히 보존되지 않았습니다"],
  "補充解碼的引擎回覆格式不符": ["Invalid engine response format for additional decoding", "追加デコードのエンジン応答形式が正しくありません", "추가 디코딩의 엔진 응답 형식이 잘못되었습니다"],
  "RAW 來源無法讀取或過大": ["The RAW source can't be read or is too large", "RAW 元ファイルを読み込めないか、大きすぎます", "RAW 원본을 읽을 수 없거나 너무 큽니다"],
  "影像尺寸超出可處理範圍": ["Image dimensions are outside the supported range", "画像の寸法が処理可能な範囲を超えています", "이미지 크기가 처리 가능한 범위를 벗어났습니다"],
  "RAW 來源讀取不完整": ["The RAW source wasn't read completely", "RAW 元ファイルを最後まで読み込めませんでした", "RAW 원본을 완전히 읽지 못했습니다"],
  "無法定位 RAW 色彩資料": ["Unable to locate the RAW color data", "RAW の色データの位置を特定できません", "RAW 색상 데이터를 찾을 수 없습니다"],
  "RAW 尺寸或像素不符": ["RAW dimensions or pixels don't match", "RAW の寸法または画素が一致しません", "RAW 크기 또는 픽셀이 일치하지 않습니다"],
  "無法偵測系統解析器": ["Unable to detect the system decoder", "システムのデコーダーを検出できません", "시스템 디코더를 감지할 수 없습니다"],
  "系統自動解析（LibRaw）": ["System automatic decoding (LibRaw)", "システム自動デコード（LibRaw）", "시스템 자동 디코딩(LibRaw)"],
  "系統自動解析": ["System automatic decoding", "システム自動デコード", "시스템 자동 디코딩"],
  "內建軟體解析（LibRaw）": ["Built-in software decoding (LibRaw)", "内蔵ソフトウェアデコード（LibRaw）", "내장 소프트웨어 디코딩(LibRaw)"],
  "RAW 解析選項不符": ["Invalid RAW decoding option", "RAW デコードの選択肢が正しくありません", "RAW 디코딩 옵션이 올바르지 않습니다"],
  "無法識別 RAW 解碼器": ["Unable to identify the RAW decoder", "RAW デコーダーを識別できません", "RAW 디코더를 식별할 수 없습니다"],
  "系統僅能讀取 RAW 容器的預覽，改用內建 RAW 解析。": ["The system can only read the preview in this RAW container, so the built-in RAW decoder is used.", "システムは RAW コンテナのプレビューしか読み取れないため、内蔵 RAW デコーダーを使用します。", "시스템은 RAW 컨테이너의 미리보기만 읽을 수 있어 내장 RAW 디코더를 사용합니다."],
  "影像資料長度不符": ["Image data length doesn't match", "画像データの長さが一致しません", "이미지 데이터 길이가 일치하지 않습니다"],
  "影像貼片無法解碼": ["Unable to decode the image patch", "画像パッチをデコードできません", "이미지 패치를 디코딩할 수 없습니다"],
  "系統解析器未提供 RAW 顯影介面": ["The system decoder doesn't provide a RAW development interface", "システムのデコーダーに RAW 現像インターフェイスがありません", "시스템 디코더가 RAW 현상 인터페이스를 제공하지 않습니다"],
  "路徑不是有效 UTF-8": ["The path isn't valid UTF-8", "パスが有効な UTF-8 ではありません", "경로가 유효한 UTF-8이 아닙니다"],
  "照片 ICC 色彩轉換失敗": ["Photo ICC color conversion failed", "写真の ICC 色変換に失敗しました", "사진 ICC 색상 변환에 실패했습니다"],
  "無法套用 EXIF 方向": ["Unable to apply the EXIF orientation", "EXIF の向きを適用できません", "EXIF 방향을 적용할 수 없습니다"],
  "無法縮放照片": ["Unable to resize the photo", "写真を拡大縮小できません", "사진 크기를 조절할 수 없습니다"],
  "無法轉換照片像素": ["Unable to convert the photo pixels", "写真の画素を変換できません", "사진 픽셀을 변환할 수 없습니다"],
  "無法解析照片像素": ["Unable to decode the photo pixels", "写真の画素を解析できません", "사진 픽셀을 해석할 수 없습니다"],
  "WebP 來源無法讀取或過大": ["The WebP source can't be read or is too large", "WebP 元ファイルを読み込めないか、大きすぎます", "WebP 원본을 읽을 수 없거나 너무 큽니다"],
  "WebP 影像格式或尺寸不符": ["Invalid WebP image format or dimensions", "WebP 画像の形式または寸法が正しくありません", "WebP 이미지 형식 또는 크기가 올바르지 않습니다"],
  "照片編輯尚不支援動畫 WebP": ["Editing animated WebP photos isn't supported yet", "アニメーション WebP の編集にはまだ対応していません", "애니메이션 WebP 편집은 아직 지원하지 않습니다"],
  "WebP 像素解析失敗": ["WebP pixel decoding failed", "WebP の画素の解析に失敗しました", "WebP 픽셀 해석에 실패했습니다"],
  "系統路徑無法轉換為 UTF-8": ["Unable to convert the system path to UTF-8", "システムのパスを UTF-8 に変換できません", "시스템 경로를 UTF-8로 변환할 수 없습니다"],
  "WebP ICC 描述不符": ["Invalid WebP ICC profile", "WebP の ICC プロファイルが正しくありません", "WebP ICC 프로파일이 올바르지 않습니다"],
  "WebP ICC 色彩轉換失敗": ["WebP ICC color conversion failed", "WebP の ICC 色変換に失敗しました", "WebP ICC 색상 변환에 실패했습니다"],
  "無法套用 WebP 方向": ["Unable to apply the WebP orientation", "WebP の向きを適用できません", "WebP 방향을 적용할 수 없습니다"],
  "缺少匯出色彩描述": ["The export color profile is missing", "書き出し用のカラープロファイルがありません", "내보내기 색상 프로파일이 없습니다"],
  "色彩描述路徑不符": ["Invalid color profile path", "カラープロファイルのパスが正しくありません", "색상 프로파일 경로가 올바르지 않습니다"],
  "色彩描述長度不符": ["Invalid color profile length", "カラープロファイルの長さが正しくありません", "색상 프로파일 길이가 올바르지 않습니다"],
  "色彩描述讀取不完整": ["The color profile wasn't read completely", "カラープロファイルを最後まで読み込めませんでした", "색상 프로파일을 완전히 읽지 못했습니다"],
  "不支援此匯出色彩空間": ["Unsupported export color space", "対応していない書き出し色空間です", "지원하지 않는 내보내기 색 공간입니다"],
  "JPEG／WebP 須為 8 bit；PNG／TIFF 可使用 8／16 bit": ["JPEG/WebP must be 8-bit; PNG/TIFF can use 8- or 16-bit", "JPEG／WebP は 8 bit にする必要があります。PNG／TIFF は 8／16 bit を使用できます", "JPEG/WebP는 8 bit여야 하며 PNG/TIFF는 8/16 bit를 사용할 수 있습니다"],
  "輸出參數不符": ["Invalid output parameters", "出力パラメータが正しくありません", "출력 매개변수가 올바르지 않습니다"],
  "成品含非有限色彩數值": ["The output contains non-finite color values", "出力に有限でない色の値が含まれています", "결과물에 유한하지 않은 색상 값이 있습니다"],
  "WebP 編碼失敗": ["WebP encoding failed", "WebP のエンコードに失敗しました", "WebP 인코딩에 실패했습니다"],
  "WebP 色彩描述封裝失敗": ["Could not embed the WebP color profile", "WebP のカラープロファイルの格納に失敗しました", "WebP 색상 프로파일 패키징에 실패했습니다"],
  "影像資料過大": ["Image data is too large", "画像データが大きすぎます", "이미지 데이터가 너무 큽니다"],
  "系統編碼器無法保持 16 bit 成品": ["The system encoder can't keep 16-bit output", "システムのエンコーダーは 16 bit の出力を維持できません", "시스템 인코더가 16 bit 결과물을 유지할 수 없습니다"],
  "影像 Base64 資料不符": ["Invalid image Base64 data", "画像の Base64 データが正しくありません", "이미지 Base64 데이터가 올바르지 않습니다"],
  "無法完成成品影格": ["Unable to finalize the output frame", "出力フレームを完成できません", "결과물 프레임을 완성할 수 없습니다"],
  "無法完成成品檔案": ["Unable to finalize the output file", "出力ファイルを完成できません", "결과물 파일을 완성할 수 없습니다"],
  "成品編碼過大": ["The encoded output is too large", "エンコードした出力が大きすぎます", "인코딩된 결과물이 너무 큽니다"],
  "成品串流不完整": ["The output stream is incomplete", "出力ストリームが不完全です", "결과물 스트림이 불완전합니다"],
  "影像 Base64 解码失敗": ["Image Base64 decoding failed", "画像の Base64 デコードに失敗しました", "이미지 Base64 디코딩에 실패했습니다"],
  "無法定位原生模組": ["Unable to locate the native module", "ネイティブモジュールの位置を特定できません", "네이티브 모듈을 찾을 수 없습니다"],
  "模型無法載入；請確認檔案與可用記憶體": ["Unable to load the model; check the files and available memory", "モデルを読み込めません。ファイルと使用可能なメモリを確認してください", "모델을 불러올 수 없습니다. 파일과 사용 가능한 메모리를 확인하세요"],
  "視覺模型無法載入或與主模型不符": ["The vision model can't be loaded or doesn't match the main model", "視覚モデルを読み込めないか、メインモデルと一致しません", "비전 모델을 불러올 수 없거나 주 모델과 일치하지 않습니다"],
  "無法建立推論工作": ["Unable to create the inference job", "推論ジョブを作成できません", "추론 작업을 만들 수 없습니다"],
  "推論照片無法解析": ["Unable to decode the inference photo", "推論用の写真を解析できません", "추론용 사진을 해석할 수 없습니다"],
  "無法建立照片與提示詞的模型輸入": ["Unable to build the model input from the photo and prompt", "写真とプロンプトからモデル入力を作成できません", "사진과 프롬프트의 모델 입력을 만들 수 없습니다"],
  "提示詞與照片超過模型上下文限制": ["The prompt and photo exceed the model's context limit", "プロンプトと写真がモデルのコンテキスト上限を超えています", "프롬프트와 사진이 모델의 컨텍스트 제한을 초과합니다"],
  "照片編碼或提示詞推論失敗": ["Photo encoding or prompt inference failed", "写真のエンコードまたはプロンプトの推論に失敗しました", "사진 인코딩 또는 프롬프트 추론에 실패했습니다"],
  "模型輸出契約無法建立": ["Unable to create the model output contract", "モデル出力の契約を作成できません", "모델 출력 계약을 만들 수 없습니다"],
  "模型 token 無法解析": ["Unable to decode a model token", "モデルのトークンを解析できません", "모델 토큰을 해석할 수 없습니다"],
  "模型生成失敗": ["Model generation failed", "モデルの生成に失敗しました", "모델 생성에 실패했습니다"],
  "模型未產生完整配方，請調整提示詞後重試": ["The model didn't produce a complete recipe. Adjust the prompt and try again", "モデルが完全なレシピを生成しませんでした。プロンプトを調整して再試行してください", "모델이 완전한 레시피를 생성하지 않았습니다. 프롬프트를 조정한 후 다시 시도하세요"],
  "模型輸出格式不符": ["Invalid model output format", "モデルの出力形式が正しくありません", "모델 출력 형식이 잘못되었습니다"],
  "找不到可用的模型運算核心": ["No usable model compute core was found", "使用できるモデル演算コアが見つかりません", "사용할 수 있는 모델 연산 코어를 찾을 수 없습니다"],
  "Vulkan 實際計算檢查未通過": ["Vulkan failed the actual compute check", "Vulkan の実計算チェックに合格しませんでした", "Vulkan 실제 연산 검사를 통과하지 못했습니다"],
  "無法讀取來源照片資訊": ["Unable to read source photo information", "元の写真の情報を読み取れません", "원본 사진 정보를 읽을 수 없습니다"],
  "來源照片資訊讀取失敗": ["Could not read the source photo information", "元の写真の情報の読み取りに失敗しました", "원본 사진 정보 읽기에 실패했습니다"],
  "無法建立新的工作成品；不會覆寫既有檔案": ["Unable to create new job output; existing files won't be overwritten", "新しい作業出力を作成できません。既存のファイルは上書きしません", "새 작업 결과물을 만들 수 없습니다. 기존 파일은 덮어쓰지 않습니다"],
  "成品寫入不完整": ["The output wasn't written completely", "出力の書き込みが不完全です", "결과물이 완전히 기록되지 않았습니다"],
  "Windows 函式指標大小不符": ["Windows function pointer size doesn't match", "Windows の関数ポインタのサイズが一致しません", "Windows 함수 포인터 크기가 일치하지 않습니다"],
  "系統自動（Vulkan）": ["System automatic (Vulkan)", "システム自動（Vulkan）", "시스템 자동(Vulkan)"],
  "系統自動（CPU）": ["System automatic (CPU)", "システム自動（CPU）", "시스템 자동(CPU)"],
  "LibRaw 本身不支援 Nikon HE／HE*；宿主會偵測補充 RAW 解碼器。": ["LibRaw itself doesn't support Nikon HE/HE*; the host detects an additional RAW decoder.", "LibRaw 自体は Nikon HE／HE* に対応していません。ホストが追加 RAW デコーダーを検出します。", "LibRaw 자체는 Nikon HE/HE*를 지원하지 않으며, 호스트가 추가 RAW 디코더를 감지합니다."],
  "配方版本不符": ["Unsupported recipe version", "レシピのバージョンが対応していません", "지원하지 않는 레시피 버전입니다"],
  "修復貼片格式不符": ["Invalid repair patch format", "修復パッチの形式が正しくありません", "복구 패치 형식이 잘못되었습니다"],
  "運算後端不符": ["Invalid processing backend", "演算バックエンドが正しくありません", "연산 백엔드가 올바르지 않습니다"],
  "影像尺寸設定不符": ["Invalid image size settings", "画像サイズの設定が正しくありません", "이미지 크기 설정이 올바르지 않습니다"],
  "匯出色彩空間不符": ["Invalid export color space", "書き出し色空間が正しくありません", "내보내기 색 공간이 올바르지 않습니다"],
  "成品不得覆寫來源": ["The output can't overwrite the source", "出力で元ファイルを上書きすることはできません", "결과물로 원본을 덮어쓸 수 없습니다"],
  "修復紀錄格式或數量不符": ["Invalid repair record format or count", "修復記録の形式または数が正しくありません", "복구 기록의 형식 또는 개수가 올바르지 않습니다"],
  "無法取得引擎位置": ["Unable to get the engine location", "エンジンの場所を取得できません", "엔진 위치를 가져올 수 없습니다"],
  "修復貼片大小、位置或增益不符": ["Invalid repair patch size, position or gain", "修復パッチのサイズ、位置、またはゲインが正しくありません", "복구 패치의 크기, 위치 또는 게인이 올바르지 않습니다"],
  "無法讀取主體遮罩": ["Unable to read the subject mask", "被写体マスクを読み込めません", "피사체 마스크를 읽을 수 없습니다"],
  "主體遮罩大小不符": ["Invalid subject mask size", "被写体マスクのサイズが正しくありません", "피사체 마스크 크기가 올바르지 않습니다"],
  "無法保存主體遮罩": ["Unable to save the subject mask", "被写体マスクを保存できません", "피사체 마스크를 저장할 수 없습니다"],
  "主體遮罩標頭不符": ["Invalid subject mask header", "被写体マスクのヘッダーが正しくありません", "피사체 마스크 헤더가 올바르지 않습니다"],
  "無法驗證遮罩": ["Unable to verify the mask", "マスクを検証できません", "마스크를 검증할 수 없습니다"],
  "缺少共用原片配方資料": ["Shared Original recipe data is missing", "共通のオリジナルレシピのデータがありません", "공유 원본 레시피 데이터가 없습니다"],
  "缺少共用配方目錄": ["The shared recipe catalog is missing", "共通のレシピカタログがありません", "공유 레시피 카탈로그가 없습니다"],
  "預覽工作階段只接受 preview": ["A preview session accepts only preview", "プレビューセッションは preview のみ受け付けます", "미리보기 세션은 preview만 허용합니다"],
  "主體遮罩權重不符": ["Invalid subject mask weights", "被写体マスクの重みが正しくありません", "피사체 마스크 가중치가 올바르지 않습니다"],
  "preview 工作不得匯出": ["A preview job can't export", "preview ジョブでは書き出せません", "preview 작업은 내보낼 수 없습니다"],
  "無法初始化 Windows 影像環境": ["Unable to initialize the Windows imaging environment", "Windows の画像処理環境を初期化できません", "Windows 이미지 환경을 초기화할 수 없습니다"],
  "未知引擎啟動參數": ["Unknown engine startup argument", "不明なエンジン起動パラメータです", "알 수 없는 엔진 시작 매개변수입니다"],
  "引擎請求未完整結束": ["The engine request didn't finish completely", "エンジンへの要求が完全に終了していません", "엔진 요청이 완전히 끝나지 않았습니다"],
  "未偵測到可用的 Vulkan 執行環境": ["No usable Vulkan runtime was detected", "使用できる Vulkan 実行環境が検出されません", "사용 가능한 Vulkan 실행 환경이 감지되지 않았습니다"],
  "Vulkan 計算介面版本不符": ["Unsupported Vulkan compute interface version", "Vulkan 計算インターフェイスのバージョンが対応していません", "지원하지 않는 Vulkan 연산 인터페이스 버전입니다"],
  "GPU 或 Vulkan 版本未通過檢查": ["The GPU or Vulkan version didn't pass the check", "GPU または Vulkan のバージョンがチェックに合格しませんでした", "GPU 또는 Vulkan 버전이 검사를 통과하지 못했습니다"],
  "修復筆刷資料不符": ["Invalid repair brush data", "修復ブラシのデータが正しくありません", "복구 브러시 데이터가 올바르지 않습니다"],
  "修復筆刷資料過大": ["Repair brush data is too large", "修復ブラシのデータが大きすぎます", "복구 브러시 데이터가 너무 큽니다"],
  "修復座標不符": ["Invalid repair coordinates", "修復の座標が正しくありません", "복구 좌표가 올바르지 않습니다"],
  "修復區域不符": ["Invalid repair area", "修復範囲が正しくありません", "복구 영역이 올바르지 않습니다"],
  "修復來源含非有限色彩數值": ["The repair source contains non-finite color values", "修復元に有限でない色の値が含まれています", "복구 원본에 유한하지 않은 색상 값이 있습니다"],
  "修復模型輸出尺寸不符": ["Invalid repair model output size", "修復モデルの出力サイズが正しくありません", "복구 모델 출력 크기가 올바르지 않습니다"],
  "修復模型輸出含非有限數值": ["The repair model output contains non-finite values", "修復モデルの出力に有限でない値が含まれています", "복구 모델 출력에 유한하지 않은 값이 있습니다"],
  "無法建立修復紀錄識別": ["Unable to create the repair record identifier", "修復記録の識別子を作成できません", "복구 기록 식별자를 만들 수 없습니다"],
  "原生縮圖格式或大小不符": ["Invalid native thumbnail format or size", "ネイティブサムネイルの形式またはサイズが正しくありません", "네이티브 썸네일 형식 또는 크기가 올바르지 않습니다"],
  "配方投影需要物件": ["Recipe projection requires an object", "レシピの投影にはオブジェクトが必要です", "레시피 투영에는 객체가 필요합니다"],
  "預覽介面不得用於匯出": ["The preview interface can't be used for export", "プレビュー用インターフェイスは書き出しに使用できません", "미리보기 인터페이스는 내보내기에 사용할 수 없습니다"],
  "不支援的宿主操作：{0}": ["Unsupported host operation: {0}", "対応していないホスト操作です：{0}", "지원하지 않는 호스트 작업입니다: {0}"],
  "請求缺少必要欄位或欄位型別不符": ["The request is missing required fields or a field type doesn't match", "要求に必須項目がないか、項目の型が一致しません", "요청에 필수 필드가 없거나 필드 유형이 일치하지 않습니다"],
  "同資料夾有多個 mmproj，無法確定配對": ["The folder has multiple mmproj files, so the pairing can't be determined", "同じフォルダに複数の mmproj があり、組み合わせを判定できません", "같은 폴더에 mmproj가 여러 개 있어 짝을 확인할 수 없습니다"],
  "GGUF 檔頭不完整": ["The GGUF file header is incomplete", "GGUF のファイルヘッダーが不完全です", "GGUF 파일 헤더가 불완전합니다"],
  "不是支援的 GGUF 模型": ["Not a supported GGUF model", "対応している GGUF モデルではありません", "지원하는 GGUF 모델이 아닙니다"],
  "模型路徑不是可讀取的目錄": ["The model path isn't a readable folder", "モデルのパスが読み取り可能なフォルダではありません", "모델 경로가 읽을 수 있는 폴더가 아닙니다"],
  "模型目錄檔案過多，請選取更明確的目錄": ["The model folder has too many files. Choose a more specific folder", "モデルフォルダのファイルが多すぎます。より具体的なフォルダを選択してください", "모델 폴더에 파일이 너무 많습니다. 더 구체적인 폴더를 선택하세요"],
  "GGUF 分片數量不符": ["GGUF shard count doesn't match", "GGUF の分割ファイル数が一致しません", "GGUF 분할 파일 수가 일치하지 않습니다"],
  "模型分片不完整：{0}": ["Model shards are incomplete: {0}", "モデルの分割ファイルが不完全です：{0}", "모델 분할 파일이 불완전합니다: {0}"],
  "模型配對資料過大": ["Model pairing data is too large", "モデルの組み合わせデータが大きすぎます", "모델 페어링 데이터가 너무 큽니다"],
  "模型配對資料格式錯誤": ["Invalid model pairing data format", "モデルの組み合わせデータの形式が正しくありません", "모델 페어링 데이터 형식이 잘못되었습니다"],
  "輔助模型配對路徑不符": ["Invalid auxiliary model pairing path", "補助モデルの組み合わせパスが正しくありません", "보조 모델 페어링 경로가 올바르지 않습니다"],
  "輔助模型必須是同目錄的一般檔案": ["The auxiliary model must be a regular file in the same folder", "補助モデルは同じフォルダ内の通常のファイルである必要があります", "보조 모델은 같은 폴더의 일반 파일이어야 합니다"],
  "缺少對應的 mmproj 視覺編碼器": ["The matching mmproj vision encoder is missing", "対応する mmproj 視覚エンコーダーがありません", "해당하는 mmproj 비전 인코더가 없습니다"],
  "模型缺少不可變的版本識別": ["The model has no immutable version identifier", "モデルに不変のバージョン識別子がありません", "모델에 변경 불가능한 버전 식별자가 없습니다"],
  "模型檔案在 Windows 路徑中重名": ["Model files have names that collide in Windows paths", "モデルファイル名が Windows のパスで重複しています", "모델 파일 이름이 Windows 경로에서 중복됩니다"],
  "請選取 GGUF 主模型": ["Please select a GGUF main model", "GGUF メインモデルを選択してください", "GGUF 주 모델을 선택하세요"],
  "請選取對應的 mmproj": ["Please select the matching mmproj", "対応する mmproj を選択してください", "해당하는 mmproj를 선택하세요"],
  "分片數量不符": ["Shard count doesn't match", "分割ファイル数が一致しません", "분할 파일 수가 일치하지 않습니다"],
  "缺少分片：{0}": ["Missing shard: {0}", "分割ファイルがありません：{0}", "분할 파일이 없습니다: {0}"],
  "safetensors 索引缺失": ["The safetensors index is missing", "safetensors のインデックスがありません", "safetensors 색인이 없습니다"],
  "權重索引路徑無效": ["Invalid weight index path", "重みインデックスのパスが無効です", "가중치 색인 경로가 잘못되었습니다"],
  "請輸入 Hugging Face owner/model": ["Enter a Hugging Face owner/model", "Hugging Face の owner/model を入力してください", "Hugging Face owner/model을 입력하세요"],
  "模型搜尋條件不符": ["Invalid model search criteria", "モデルの検索条件が正しくありません", "모델 검색 조건이 올바르지 않습니다"],
  "模型缺少支援的視覺架構或 vision_config": ["The model lacks a supported vision architecture or vision_config", "モデルに対応する視覚アーキテクチャまたは vision_config がありません", "모델에 지원되는 비전 아키텍처 또는 vision_config가 없습니다"],
  "影像處理器與模型架構不相容": ["The image processor is incompatible with the model architecture", "画像プロセッサーがモデルのアーキテクチャと互換性がありません", "이미지 프로세서가 모델 아키텍처와 호환되지 않습니다"],
  "分詞器設定是空的": ["The tokenizer settings are empty", "トークナイザー設定が空です", "토크나이저 설정이 비어 있습니다"],
  "分詞器類型缺失": ["The tokenizer type is missing", "トークナイザーの種類がありません", "토크나이저 유형이 없습니다"],
  "分詞器詞彙表缺失": ["The tokenizer vocabulary is missing", "トークナイザーの語彙がありません", "토크나이저 어휘가 없습니다"],
  "權重索引是空的": ["The weight index is empty", "重みインデックスが空です", "가중치 색인이 비어 있습니다"],
  "模型檔案過多": ["The model has too many files", "モデルのファイルが多すぎます", "모델 파일이 너무 많습니다"],
  "權重檔缺失或多個分片缺少索引": ["Weight files are missing, or multiple shards lack an index", "重みファイルがないか、複数の分割ファイルにインデックスがありません", "가중치 파일이 없거나 여러 분할 파일에 색인이 없습니다"],
  "權重分片不存在：{0}": ["Weight shard doesn't exist: {0}", "重みの分割ファイルがありません：{0}", "가중치 분할 파일이 없습니다: {0}"],
  "權重分片與索引不一致": ["Weight shards don't match the index", "重みの分割ファイルがインデックスと一致しません", "가중치 분할 파일이 색인과 일치하지 않습니다"],
  "權重重複或與索引不一致": ["Weights are duplicated or don't match the index", "重みが重複しているか、インデックスと一致しません", "가중치가 중복되었거나 색인과 일치하지 않습니다"],
  "模型沒有視覺編碼器權重": ["The model has no vision encoder weights", "モデルに視覚エンコーダーの重みがありません", "모델에 비전 인코더 가중치가 없습니다"],
  "模型檔案路徑無效": ["Invalid model file path", "モデルファイルのパスが無効です", "모델 파일 경로가 잘못되었습니다"],
  "模型符號連結超出目錄": ["A model symbolic link points outside the folder", "モデルのシンボリックリンクがフォルダの外を指しています", "모델 심볼릭 링크가 폴더를 벗어납니다"],
  "模型檔案不是一般檔案": ["The model file isn't a regular file", "モデルファイルが通常のファイルではありません", "모델 파일이 일반 파일이 아닙니다"],
  "模型中繼資料過大": ["Model metadata is too large", "モデルのメタデータが大きすぎます", "모델 메타데이터가 너무 큽니다"],
  "選取的路徑不是資料夾": ["The selected path isn't a folder", "選択したパスはフォルダではありません", "선택한 경로가 폴더가 아닙니다"],
  "液化網格超過大小限制": ["The liquify mesh exceeds the size limit", "ゆがみメッシュがサイズ制限を超えています", "유동화 메시가 크기 제한을 초과했습니다"],
  "液化網格資料格式不符": ["Invalid liquify mesh data format", "ゆがみメッシュのデータ形式が正しくありません", "유동화 메시 데이터 형식이 잘못되었습니다"],
  "液化網格版本或參考尺寸不符": ["Invalid liquify mesh version or reference size", "ゆがみメッシュのバージョンまたは基準サイズが正しくありません", "유동화 메시 버전 또는 기준 크기가 올바르지 않습니다"],
  "液化網格節點數量不符": ["Liquify mesh node count doesn't match", "ゆがみメッシュのノード数が一致しません", "유동화 메시 노드 수가 일치하지 않습니다"],
  "液化網格取樣座標超出影像": ["A liquify mesh sample coordinate is outside the image", "ゆがみメッシュのサンプル座標が画像の外です", "유동화 메시 샘플 좌표가 이미지를 벗어났습니다"],
  "液化網格邊界必須固定": ["The liquify mesh border must stay fixed", "ゆがみメッシュの境界は固定する必要があります", "유동화 메시 경계는 고정되어야 합니다"],
  "液化網格會造成影像翻折": ["The liquify mesh would fold the image over", "ゆがみメッシュによって画像が折り返されます", "유동화 메시로 인해 이미지가 접힙니다"],
  "暗角與去暗角須先合併": ["Vignette and vignette removal must be combined first", "周辺減光と周辺減光の除去は先に統合する必要があります", "비네트와 비네트 제거는 먼저 병합해야 합니다"],
  "配方參數超出範圍：{0}": ["Recipe parameter out of range: {0}", "レシピのパラメータが範囲外です：{0}", "레시피 매개변수가 범위를 벗어났습니다: {0}"],
  "分區參數不是有效整數：{0}": ["Region parameter isn't a valid integer: {0}", "領域パラメータが有効な整数ではありません：{0}", "영역 매개변수가 유효한 정수가 아닙니다: {0}"],
  "HDR 曲線必須依序遞增且介於 0 至 100": ["The HDR curve must increase in order and lie between 0 and 100", "HDR カーブは順に増加し、0～100 の範囲である必要があります", "HDR 곡선은 순서대로 증가해야 하며 0~100 사이여야 합니다"],
  "HDR 細節必須是 0 至 40 的整數": ["HDR detail must be an integer from 0 to 40", "HDR ディテールは 0～40 の整数である必要があります", "HDR 디테일은 0~40의 정수여야 합니다"],
  "校準檔必須包含線性 sRGB 工作空間、來源、套用階段及有效的 3×6 係數": ["The calibration file must include a linear sRGB working space, source, application stage and valid 3×6 coefficients", "校正ファイルにはリニア sRGB 作業色空間、ソース、適用段階、有効な 3×6 係数が必要です", "보정 파일에는 선형 sRGB 작업 공간, 출처, 적용 단계, 유효한 3×6 계수가 있어야 합니다"],
  "主體遮罩識別碼錯誤": ["Wrong subject mask identifier", "被写体マスクの識別子が正しくありません", "피사체 마스크 식별자 오류"],
  "主體遮罩過大": ["The subject mask is too large", "被写体マスクが大きすぎます", "피사체 마스크가 너무 큽니다"],
  "主體遮罩完整性檢查失敗": ["Subject mask integrity check failed", "被写体マスクの整合性チェックに失敗しました", "피사체 마스크 무결성 검사에 실패했습니다"],
  "資產路徑不符": ["Invalid asset path", "アセットのパスが正しくありません", "자산 경로가 올바르지 않습니다"],
  "主體遮罩權重錯誤": ["Wrong subject mask weights", "被写体マスクの重みが正しくありません", "피사체 마스크 가중치 오류"],
  "主體遮罩標頭錯誤": ["Wrong subject mask header", "被写体マスクのヘッダーが正しくありません", "피사체 마스크 헤더 오류"],
  "主體遮罩尺寸錯誤": ["Wrong subject mask dimensions", "被写体マスクの寸法が正しくありません", "피사체 마스크 크기 오류"],
  "來源必須是一般影像檔案": ["The source must be a regular image file", "元ファイルは通常の画像ファイルである必要があります", "원본은 일반 이미지 파일이어야 합니다"],
  "來源照片在讀取時變更，請重試": ["The source photo changed while being read. Please try again", "読み込み中に元の写真が変更されました。再試行してください", "읽는 중에 원본 사진이 변경되었습니다. 다시 시도하세요"],
  "照片識別碼格式錯誤": ["Invalid photo identifier format", "写真の識別子の形式が正しくありません", "사진 식별자 형식이 잘못되었습니다"],
  "調整紀錄超過大小限制": ["The adjustment record exceeds the size limit", "調整記録がサイズ制限を超えています", "조정 기록이 크기 제한을 초과했습니다"],
  "無法讀取調整紀錄，原檔已保留：{0}": ["Unable to read the adjustment record; the original file has been kept: {0}", "調整記録を読み込めません。元のファイルは保持されています：{0}", "조정 기록을 읽을 수 없습니다. 원본 파일은 유지됩니다: {0}"],
  "調整紀錄版本或格式不符，原檔已保留": ["Invalid adjustment record version or format; the original file has been kept", "調整記録のバージョンまたは形式が正しくありません。元のファイルは保持されています", "조정 기록의 버전 또는 형식이 올바르지 않습니다. 원본 파일은 유지됩니다"],
  "共用修復紀錄與底片紀錄衝突": ["The shared repair record conflicts with the film record", "共通の修復記録がフィルム記録と競合しています", "공유 복구 기록이 필름 기록과 충돌합니다"],
  "共用液化網格與底片紀錄衝突": ["The shared liquify mesh conflicts with the film record", "共通のゆがみメッシュがフィルム記録と競合しています", "공유 유동화 메시가 필름 기록과 충돌합니다"],
  "設定檔名稱不符": ["Settings file name doesn't match", "設定ファイル名が一致しません", "설정 파일 이름이 일치하지 않습니다"],
  "設定檔超過大小限制": ["The settings file exceeds the size limit", "設定ファイルがサイズ制限を超えています", "설정 파일이 크기 제한을 초과했습니다"],
  "設定檔包含多餘資料": ["The settings file contains extra data", "設定ファイルに余分なデータがあります", "설정 파일에 불필요한 데이터가 있습니다"],
  "移轉交易無法還原，請保留資料目錄": ["The migration transaction can't be rolled back. Please keep the data folder", "移行トランザクションを元に戻せません。データフォルダを保管してください", "이전 트랜잭션을 복원할 수 없습니다. 데이터 폴더를 보관하세요"],
  "移轉交易內容損壞": ["The migration transaction is corrupted", "移行トランザクションの内容が破損しています", "이전 트랜잭션 내용이 손상되었습니다"],
  "移轉設定過大": ["Migration settings are too large", "移行設定が大きすぎます", "이전 설정이 너무 큽니다"],
  "請先隔離損壞設定：{0}": ["Please quarantine the damaged settings first: {0}", "先に破損した設定を隔離してください：{0}", "먼저 손상된 설정을 격리하세요: {0}"],
  "{0}；舊快取保留於 {1}：{2}": ["{0}; the old cache is kept at {1}: {2}", "{0}；旧キャッシュは {1} に保持されています：{2}", "{0}; 이전 캐시는 {1}에 보관됩니다: {2}"],
  "檔案清單為空或過大": ["The file list is empty or too large", "ファイル一覧が空か大きすぎます", "파일 목록이 비어 있거나 너무 큽니다"],
  "檔案路徑無效或重複": ["Invalid or duplicate file path", "ファイルパスが無効か重複しています", "파일 경로가 잘못되었거나 중복됩니다"],
  "目的目錄已存在": ["The destination folder already exists", "出力先フォルダはすでに存在します", "대상 폴더가 이미 있습니다"],
  "匯入來源不是一般檔案": ["The import source isn't a regular file", "読み込み元が通常のファイルではありません", "가져올 원본이 일반 파일이 아닙니다"],
  "下載大小超過已查詢的檔案長度": ["The download is larger than the queried file length", "ダウンロードサイズが照会したファイル長を超えています", "다운로드 크기가 조회한 파일 길이를 초과했습니다"],
  "匯入期間來源檔案已改變": ["A source file changed during import", "読み込み中に元ファイルが変更されました", "가져오는 동안 원본 파일이 변경되었습니다"],
  "檔案下載不完整": ["The file download is incomplete", "ファイルのダウンロードが不完全です", "파일 다운로드가 불완전합니다"],
  "檔案校驗碼不符": ["File checksum doesn't match", "ファイルのチェックサムが一致しません", "파일 체크섬이 일치하지 않습니다"],
  "下載重新導向過多": ["Too many download redirects", "ダウンロードのリダイレクトが多すぎます", "다운로드 리디렉션이 너무 많습니다"],
  "下載不得降級至不安全的連線": ["The download can't be downgraded to an insecure connection", "ダウンロードを安全でない接続に切り替えることはできません", "다운로드를 안전하지 않은 연결로 낮출 수 없습니다"],
  "固定模型必須提供路徑、長度及 SHA-256": ["A pinned model must provide a path, length and SHA-256", "固定モデルにはパス、長さ、SHA-256 が必要です", "고정 모델에는 경로, 길이, SHA-256이 있어야 합니다"],
  "固定模型檔案不完整": ["The pinned model files are incomplete", "固定モデルのファイルが不完全です", "고정 모델 파일이 불완전합니다"],
  "固定模型 SHA-256 不符": ["Pinned model SHA-256 doesn't match", "固定モデルの SHA-256 が一致しません", "고정 모델 SHA-256이 일치하지 않습니다"],
  "固定模型清單為空": ["The pinned model list is empty", "固定モデルの一覧が空です", "고정 모델 목록이 비어 있습니다"],
  "固定模型快取不是一般目錄": ["The pinned model cache isn't a regular folder", "固定モデルのキャッシュが通常のフォルダではありません", "고정 모델 캐시가 일반 폴더가 아닙니다"],
  "遠端服務回應 HTTP {0}": ["The remote service responded with HTTP {0}", "リモートサービスが HTTP {0} を返しました", "원격 서비스가 HTTP {0}(으)로 응답했습니다"],
  "遠端 JSON 回應過大": ["The remote JSON response is too large", "リモートの JSON 応答が大きすぎます", "원격 JSON 응답이 너무 큽니다"],
  "平台缺少不可覆寫的原子目錄發布": ["The platform lacks non-overwriting atomic folder publishing", "このプラットフォームには上書きしないアトミックなフォルダ公開機能がありません", "이 플랫폼에는 덮어쓰지 않는 원자적 폴더 게시 기능이 없습니다"],
  "安裝包引擎路徑不符": ["Invalid engine path in the package", "インストールパッケージ内のエンジンのパスが正しくありません", "설치 패키지의 엔진 경로가 올바르지 않습니다"],
  "安裝包不支援 Apple Silicon": ["The package doesn't support Apple Silicon", "インストールパッケージが Apple Silicon に対応していません", "설치 패키지가 Apple Silicon을 지원하지 않습니다"],
  "macOS 版本格式不符": ["Invalid macOS version format", "macOS のバージョン形式が正しくありません", "macOS 버전 형식이 잘못되었습니다"],
  "請先將 App 移入可寫入的應用程式資料夾": ["First move the app to a writable Applications folder", "先に App を書き込み可能なアプリケーションフォルダに移動してください", "먼저 App을 쓰기 가능한 응용 프로그램 폴더로 옮기세요"],
  "安裝包包含多個相同 App": ["The package contains more than one copy of the same app", "インストールパッケージに同じ App が複数含まれています", "설치 패키지에 동일한 App이 여러 개 있습니다"],
  "找不到相符的 Go 混合 App": ["No matching Go hybrid app was found", "一致する Go ハイブリッド App が見つかりません", "일치하는 Go 혼합 App을 찾을 수 없습니다"],
  "不允許此 App 識別移轉": ["This app identifier migration isn't allowed", "この App 識別子の移行は許可されていません", "이 App 식별자 이전은 허용되지 않습니다"],
  "新版開發者簽章與已安裝版本不符": ["The new version's developer signature doesn't match the installed version", "新しいバージョンの開発者署名がインストール済みバージョンと一致しません", "새 버전의 개발자 서명이 설치된 버전과 일치하지 않습니다"],
  "請先將 FilmDevelop 移入可寫入的應用程式資料夾，再開啟以完成升級": ["Move FilmDevelop to a writable Applications folder, then open it to finish the upgrade", "先に FilmDevelop を書き込み可能なアプリケーションフォルダに移動してから開き、アップグレードを完了してください", "먼저 FilmDevelop을 쓰기 가능한 응용 프로그램 폴더로 옮긴 다음 열어 업그레이드를 완료하세요"],
  "找不到有效的 FilmDevelop 過渡安裝包": ["No valid FilmDevelop transition package was found", "有効な FilmDevelop 移行用インストールパッケージが見つかりません", "유효한 FilmDevelop 전환 설치 패키지를 찾을 수 없습니다"],
  "過渡安裝包版本不符": ["Transition package version doesn't match", "移行用インストールパッケージのバージョンが一致しません", "전환 설치 패키지 버전이 일치하지 않습니다"],
  "無法辨識目前 App": ["Unable to identify the current app", "現在の App を識別できません", "현재 App을 식별할 수 없습니다"],
  "更新收據路徑不符": ["Invalid update receipt path", "更新レシートのパスが正しくありません", "업데이트 영수 기록 경로가 올바르지 않습니다"],
  "更新收據目錄無效": ["Invalid update receipt folder", "更新レシートのフォルダが無効です", "업데이트 영수 기록 폴더가 잘못되었습니다"],
  "更新收據格式不符": ["Invalid update receipt format", "更新レシートの形式が正しくありません", "업데이트 영수 기록 형식이 잘못되었습니다"],
  "更新收據與目前 App 不符": ["The update receipt doesn't match the current app", "更新レシートが現在の App と一致しません", "업데이트 영수 기록이 현재 App과 일치하지 않습니다"],
  "請從已安裝的 FilmDevelop App 執行更新": ["Run the update from the installed FilmDevelop app", "インストール済みの FilmDevelop App から更新を実行してください", "설치된 FilmDevelop App에서 업데이트를 실행하세요"],
  "更新驗證失敗：{0}：{1}": ["Update verification failed: {0}: {1}", "更新の検証に失敗しました：{0}：{1}", "업데이트 검증 실패: {0}: {1}"],
  "App 格式不正確": ["Invalid app format", "App の形式が正しくありません", "App 형식이 올바르지 않습니다"],
  "安裝包識別、混合宿主或版本不符": ["Package identifier, hybrid host or version doesn't match", "インストールパッケージの識別子、ハイブリッドホスト、またはバージョンが一致しません", "설치 패키지의 식별자, 혼합 호스트 또는 버전이 일치하지 않습니다"],
  "安裝包缺少最低 macOS 版本": ["The package has no minimum macOS version", "インストールパッケージに最低 macOS バージョンがありません", "설치 패키지에 최소 macOS 버전이 없습니다"],
  "新版需要 macOS {0} 或更新版本": ["The new version requires macOS {0} or later", "新しいバージョンには macOS {0} 以降が必要です", "새 버전에는 macOS {0} 이상이 필요합니다"],
  "此平台未提供更新安裝": ["Update installation isn't available on this platform", "このプラットフォームでは更新のインストールを利用できません", "이 플랫폼에서는 업데이트 설치를 제공하지 않습니다"],
  "更新來源程序不符": ["Update source process doesn't match", "更新元のプロセスが一致しません", "업데이트 원본 프로세스가 일치하지 않습니다"],
  "等待 FilmDevelop 結束逾時，原程式尚未替換": ["Timed out waiting for FilmDevelop to quit; the app hasn't been replaced", "FilmDevelop の終了待ちがタイムアウトしました。元のアプリはまだ置き換えられていません", "FilmDevelop 종료 대기 시간이 초과되었습니다. 원래 프로그램은 아직 교체되지 않았습니다"],
  "新版在完成啟動確認前已結束": ["The new version quit before confirming startup", "新しいバージョンは起動確認が完了する前に終了しました", "새 버전이 시작 확인을 마치기 전에 종료되었습니다"],
  "新版未完成啟動確認": ["The new version didn't confirm startup", "新しいバージョンの起動確認が完了しませんでした", "새 버전이 시작 확인을 완료하지 않았습니다"],
  "{0}；還原失敗，舊版保留於 {1}：{2}": ["{0}; restore failed, the old version is kept at {1}: {2}", "{0}；復元に失敗しました。旧バージョンは {1} に保持されています：{2}", "{0}; 복원 실패, 이전 버전은 {1}에 보관됩니다: {2}"],
  "{0}；已還原舊版程式": ["{0}; the previous version has been restored", "{0}；旧バージョンのアプリを復元しました", "{0}; 이전 버전 프로그램을 복원했습니다"],
  "Windows 更新套件格式不支援": ["Unsupported Windows update package format", "対応していない Windows 更新パッケージの形式です", "지원하지 않는 Windows 업데이트 패키지 형식입니다"],
  "請從 FilmDevelop.exe 執行更新": ["Run the update from FilmDevelop.exe", "FilmDevelop.exe から更新を実行してください", "FilmDevelop.exe에서 업데이트를 실행하세요"],
  "更新工具未就緒，原程式仍保留": ["The update tool isn't ready; the current app is kept", "更新ツールの準備ができていないため、元のアプリを保持しています", "업데이트 도구가 준비되지 않아 원래 프로그램을 유지합니다"],
  "更新啟動確認不符": ["Update startup confirmation doesn't match", "更新の起動確認が一致しません", "업데이트 시작 확인이 일치하지 않습니다"],
  "免安裝 ZIP 檔案數不符": ["Portable ZIP file count doesn't match", "ポータブル版 ZIP のファイル数が一致しません", "무설치 ZIP의 파일 수가 일치하지 않습니다"],
  "免安裝 ZIP 路徑無效：{0}": ["Invalid path in portable ZIP: {0}", "ポータブル版 ZIP のパスが無効です：{0}", "무설치 ZIP 경로가 잘못되었습니다: {0}"],
  "免安裝 ZIP 含重複檔名": ["The portable ZIP contains duplicate file names", "ポータブル版 ZIP に重複するファイル名があります", "무설치 ZIP에 중복된 파일 이름이 있습니다"],
  "免安裝 ZIP 內容或大小無效": ["Invalid portable ZIP content or size", "ポータブル版 ZIP の内容またはサイズが無効です", "무설치 ZIP의 내용 또는 크기가 잘못되었습니다"],
  "免安裝 ZIP 解壓大小不符": ["Extracted size of the portable ZIP doesn't match", "ポータブル版 ZIP の展開後のサイズが一致しません", "무설치 ZIP의 압축 해제 크기가 일치하지 않습니다"],
  "免安裝套件的產品、版本或平台不符": ["The portable package's product, version or platform doesn't match", "ポータブル版パッケージの製品、バージョン、またはプラットフォームが一致しません", "무설치 패키지의 제품, 버전 또는 플랫폼이 일치하지 않습니다"],
  "免安裝套件清單格式不符": ["Invalid portable package manifest format", "ポータブル版パッケージのマニフェスト形式が正しくありません", "무설치 패키지 목록 형식이 잘못되었습니다"],
  "免安裝套件清單含無效路徑、大小或摘要": ["The portable package manifest contains an invalid path, size or digest", "ポータブル版パッケージのマニフェストに無効なパス、サイズ、またはダイジェストがあります", "무설치 패키지 목록에 잘못된 경로, 크기 또는 다이제스트가 있습니다"],
  "更新目錄不可包含符號連結或接合點": ["The update folder can't contain symbolic links or junctions", "更新フォルダにシンボリックリンクやジャンクションを含めることはできません", "업데이트 폴더에는 심볼릭 링크나 연결 지점이 있을 수 없습니다"],
  "免安裝目錄含大小寫衝突": ["The portable folder has names that differ only in case", "ポータブル版フォルダに大文字・小文字の競合があります", "무설치 폴더에 대소문자 충돌이 있습니다"],
  "免安裝目錄含未列入清單的檔案：{0}": ["The portable folder contains a file not in the manifest: {0}", "ポータブル版フォルダにマニフェストにないファイルがあります：{0}", "무설치 폴더에 목록에 없는 파일이 있습니다: {0}"],
  "免安裝套件包含非一般檔案": ["The portable package contains non-regular files", "ポータブル版パッケージに通常でないファイルが含まれています", "무설치 패키지에 일반 파일이 아닌 항목이 있습니다"],
  "更新檔案驗證失敗：{0}": ["Update file verification failed: {0}", "更新ファイルの検証に失敗しました：{0}", "업데이트 파일 검증 실패: {0}"],
  "更新檔案不是 Windows x64：{0}": ["The update file isn't Windows x64: {0}", "更新ファイルが Windows x64 用ではありません：{0}", "업데이트 파일이 Windows x64용이 아닙니다: {0}"],
  "更新套件缺少檔案：{0}": ["The update package is missing a file: {0}", "更新パッケージにファイルがありません：{0}", "업데이트 패키지에 파일이 없습니다: {0}"],
  "更新套件缺少必要元件：{0}": ["The update package is missing a required component: {0}", "更新パッケージに必須コンポーネントがありません：{0}", "업데이트 패키지에 필수 구성 요소가 없습니다: {0}"],
  "更新套件缺少更新工具": ["The update package is missing the update tool", "更新パッケージに更新ツールがありません", "업데이트 패키지에 업데이트 도구가 없습니다"],
  "使用者檔案含連結，請手動解壓新版到其他目錄": ["Your files include links. Extract the new version manually to another folder", "ユーザーファイルにリンクが含まれています。新しいバージョンを別のフォルダに手動で展開してください", "사용자 파일에 링크가 있습니다. 새 버전을 다른 폴더에 직접 압축 해제하세요"],
  "新版檔案與使用者檔案衝突：{0}": ["A new version file conflicts with your file: {0}", "新しいバージョンのファイルがユーザーファイルと競合しています：{0}", "새 버전 파일이 사용자 파일과 충돌합니다: {0}"],
  "更新清單過大": ["The update manifest is too large", "更新一覧が大きすぎます", "업데이트 목록이 너무 큽니다"],
  "更新交接資料無效": ["Invalid update handoff data", "更新の引き継ぎデータが無効です", "업데이트 인계 데이터가 잘못되었습니다"],
  "目前程式已被其他更新變更": ["The current app has been changed by another update", "現在のアプリは別の更新によって変更されています", "현재 프로그램이 다른 업데이트에 의해 변경되었습니다"],
  "目前程式目錄無效": ["Invalid current app folder", "現在のアプリフォルダが無効です", "현재 프로그램 폴더가 잘못되었습니다"],
  "目前程式檔案驗證失敗：{0}": ["Current app file verification failed: {0}", "現在のアプリのファイル検証に失敗しました：{0}", "현재 프로그램 파일 검증 실패: {0}"],
  "更新套件必須比目前版本新": ["The update package must be newer than the current version", "更新パッケージは現在のバージョンより新しい必要があります", "업데이트 패키지는 현재 버전보다 새 버전이어야 합니다"],
  "程式目錄需要寫入權限才能更新：{0}": ["Updating requires write access to the app folder: {0}", "更新するにはアプリフォルダへの書き込み権限が必要です：{0}", "업데이트하려면 프로그램 폴더에 쓰기 권한이 필요합니다: {0}"],
  "更新檔案網址、大小或 SHA-256 資訊不完整": ["Update file URL, size or SHA-256 information is incomplete", "更新ファイルの URL、サイズ、または SHA-256 の情報が不完全です", "업데이트 파일의 URL, 크기 또는 SHA-256 정보가 불완전합니다"],
  "新版 {0} 尚未提供此平台的 Go 混合安裝套件": ["New version {0} doesn't yet provide a Go hybrid package for this platform", "新しいバージョン {0} には、このプラットフォーム向けの Go ハイブリッドインストールパッケージがまだありません", "새 버전 {0}에는 아직 이 플랫폼용 Go 혼합 설치 패키지가 없습니다"],
  "版本標籤無法辨識": ["Unrecognized version tag", "バージョンタグを認識できません", "버전 태그를 인식할 수 없습니다"],
  "此平台未提供安裝套件": ["No installation package is available for this platform", "このプラットフォーム向けのインストールパッケージはありません", "이 플랫폼용 설치 패키지가 제공되지 않습니다"],
  "目前 Mac App 的識別碼不支援自動更新": ["The current Mac app's identifier doesn't support automatic updates", "現在の Mac App の識別子は自動更新に対応していません", "현재 Mac App의 식별자는 자동 업데이트를 지원하지 않습니다"],
  "尚未指定目錄：{0}": ["Folder not yet specified: {0}", "フォルダがまだ指定されていません：{0}", "폴더가 아직 지정되지 않았습니다: {0}"],
  "找不到照片：{0}": ["Photo not found: {0}", "写真が見つかりません：{0}", "사진을 찾을 수 없습니다: {0}"],
  "原圖內容不同：{0}": ["Original image content differs: {0}", "元画像の内容が異なります：{0}", "원본 이미지 내용이 다릅니다: {0}"],
  "指定照片新位置：{0}": ["Specify the photo's new location: {0}", "写真の新しい場所を指定：{0}", "사진의 새 위치 지정: {0}"],
  "RAW 解析失敗：{0}": ["RAW decoding failed: {0}", "RAW のデコードに失敗しました：{0}", "RAW 디코딩 실패: {0}"],
  "Windows 尚未移植此配方：{0}": ["This recipe hasn't been ported to Windows yet: {0}", "このレシピはまだ Windows に移植されていません：{0}", "이 레시피는 아직 Windows로 이식되지 않았습니다: {0}"],
  "Windows 尚未移植此調整：{0}": ["This adjustment hasn't been ported to Windows yet: {0}", "この調整はまだ Windows に移植されていません：{0}", "이 조정은 아직 Windows로 이식되지 않았습니다: {0}"],
  "Windows 尚未移植此底片效果：{0}": ["This film effect hasn't been ported to Windows yet: {0}", "このフィルム効果はまだ Windows に移植されていません：{0}", "이 필름 효과는 아직 Windows로 이식되지 않았습니다: {0}"],
  "此 Windows 引擎尚未提供操作：{0}": ["This Windows engine doesn't provide the operation yet: {0}", "この Windows エンジンはまだこの操作に対応していません：{0}", "이 Windows 엔진은 아직 이 작업을 제공하지 않습니다: {0}"],
  "{0} 副本": ["{0} copy", "{0} のコピー", "{0} 사본"],
  "{0} 主體遮罩": ["{0} subject mask", "{0} 被写体マスク", "{0} 피사체 마스크"],
  "系統 RAW 解析器無法開啟此相機檔案；請確認 Windows RAW 影像擴充功能與相機支援。": ["The system RAW decoder can't open this camera file; check the Windows Raw Image Extension and camera support.", "システムの RAW デコーダーでこのカメラファイルを開けません。Windows の RAW 画像拡張機能とカメラの対応状況を確認してください。", "시스템 RAW 디코더가 이 카메라 파일을 열 수 없습니다. Windows RAW 이미지 확장과 카메라 지원 여부를 확인하세요."],
  "已完成 {0}／{1} 張照片。": ["Completed {0} of {1} photos.", "{1} 枚中 {0} 枚の写真が完了しました。", "사진 {1}장 중 {0}장을 완료했습니다."],
  "磁碟空間不足。請清出空間，或改用其他位置。": ["Not enough disk space. Free up space or use another location.", "ディスクの空き容量が不足しています。空き容量を確保するか、別の場所を使用してください。", "디스크 공간이 부족합니다. 공간을 확보하거나 다른 위치를 사용하세요."],
  "無法寫入「{0}」。請確認資料夾權限，或改用其他位置。": ["Could not write to “{0}”. Check the folder permissions or use another location.", "「{0}」に書き込めません。フォルダの権限を確認するか、別の場所を使用してください。", "‘{0}’에 쓸 수 없습니다. 폴더 권한을 확인하거나 다른 위치를 사용하세요."],
  "副本": ["copy", "のコピー", "사본"],
  "另有 {0} 項未完成。": ["{0} more did not finish.", "ほかに {0} 件が完了していません。", "그 외 {0}건이 완료되지 않았습니다."],
  "Windows 影像解析器無法開啟來源照片；檔案可能已損壞或格式不受支援。": ["The image decoder couldn't open the source photo; the file may be damaged or the format unsupported.", "画像デコーダーが元の写真を開けません。ファイルが破損しているか、対応していない形式の可能性があります。", "이미지 디코더가 원본 사진을 열 수 없습니다. 파일이 손상되었거나 지원하지 않는 형식일 수 있습니다."],
  "影像元件發生錯誤": ["An image component reported an error", "画像コンポーネントでエラーが発生しました", "이미지 구성 요소에서 오류가 발생했습니다"],
  "共用底片目錄不完整": ["The shared film catalog is incomplete", "共有フィルムカタログが不完全です", "공유 필름 카탈로그가 불완전합니다"],
  "暖褐暗部・橄欖綠・淡藍天": ["Warm brown shadows, olive greens, pale skies", "暖かい茶色の暗部・オリーブの緑・淡い空", "따뜻한 갈색 암부・올리브빛 초록・옅은 하늘"],
  "依美國國會圖書館掃描的 1939～1945 年 Kodachrome 原片重建：與後期的 Kodachrome 相比，暗部偏暖褐、綠葉偏橄欖、天空較淡，紅色仍然醒目。沒有公布的感光資料；差異以感光層重疊與各層反差計算，由 170 張原片的統計求得。": ["Rebuilt from 1939–1945 Kodachrome originals scanned by the U.S. Library of Congress. Compared with later Kodachrome, shadows lean warm brown, foliage turns olive and skies are paler, while reds still stand out. No sensitivity data was published; the difference is computed from overlapping layer sensitivities and per-layer contrast, fitted to statistics from 170 originals.", "米国議会図書館がスキャンした 1939～1945 年の Kodachrome 原板から再構成しました。後期の Kodachrome と比べて暗部は暖かい茶色、葉はオリーブ寄り、空は淡く、赤は引き続き目立ちます。感光データは公表されていないため、違いは感光層の重なりと各層のコントラストとして計算し、170 枚の原板の統計から求めています。", "미국 의회도서관이 스캔한 1939～1945년 Kodachrome 원판을 바탕으로 재구성했습니다. 후기 Kodachrome에 비해 암부는 따뜻한 갈색, 잎은 올리브빛, 하늘은 옅으며 빨강은 여전히 돋보입니다. 공개된 감광 자료가 없어 감광층의 겹침과 층별 대비로 차이를 계산했고, 원판 170장의 통계에서 구했습니다."],
  "中途曝光・黑線勾邊": ["Re-exposed mid-development, dark outlines", "現像途中の再露光・黒い縁取り", "현상 중 재노광・검은 윤곽선"],
  "依中途曝光（Sabattier 效應，曼・雷常用的暗房技法）的文獻曲線計算：顯影到一半再照一次光，亮部維持正常，最暗處反轉成灰，明暗交界留下一道黑線。底片沿用 FP4 PLUS 的原廠資料並配硬調相紙；調整曝光可以改變反轉的範圍。反轉後的灰階與黑線寬度為設計值。": ["Computed from published curves of the Sabattier effect, the darkroom technique Man Ray made famous. The film is exposed to light again halfway through development: highlights stay normal, the deepest shadows reverse to gray, and a dark line forms where light meets dark. Uses FP4 PLUS manufacturer data with hard-grade paper. Adjust exposure to change how much of the picture reverses. The gray level after reversal and the line width are design values.", "マン・レイで知られる暗室技法、サバティエ効果の文献曲線から計算します。現像の途中でもう一度光を当てるため、明部は通常のまま、最も暗い部分は反転してグレーになり、明暗の境目に黒い線が残ります。フィルムは FP4 PLUS のメーカーデータを使い、硬調の印画紙を組み合わせています。露出を変えると反転する範囲が変わります。反転後の濃さと線の太さは設計値です。", "만 레이의 기법으로 알려진 사바티에 효과의 문헌 곡선으로 계산합니다. 현상 도중에 다시 빛을 비추므로 밝은 부분은 그대로이고, 가장 어두운 부분은 회색으로 반전되며, 명암 경계에 검은 선이 남습니다. 필름은 FP4 PLUS의 제조사 자료를 쓰고 경조 인화지를 조합했습니다. 노출을 조정하면 반전되는 범위가 달라집니다. 반전 후의 회색 농도와 선의 굵기는 설계값입니다."],
  "雙屏乾版・淡彩藍灰": ["Two-screen plate · Muted blue-gray color", "二枚スクリーンの乾板・淡い青灰の色", "이중 스크린 건판 · 옅은 청회색"],
  "依存世原作的色調重建的 1913 年彩色乾版；拍攝與觀看各用一片濾色網屏，觀看的那片染得很淡，成品彩度很低、整體偏藍灰，黑色不沉。濾色片沒有公布光譜，拍攝時的感色取同時代做法相近的 Dufaycolor；不畫出網格。": ["A 1913 color plate rebuilt from the tone of surviving originals. It used one color screen for taking and another for viewing; the viewing screen was only lightly dyed, so color is very muted with an overall blue-gray cast and blacks that stay open. No filter spectra were published, so the taking sensitivity follows Dufaycolor, a closely related process. The grid itself is not drawn.", "現存する作品の色調から再構成した 1913 年のカラー乾板。撮影用と鑑賞用に別々の色スクリーンを使い、鑑賞用は淡く染められていたため、彩度がとても低く、全体が青灰色に寄り、黒は沈みません。色フィルターの分光資料は公表されていないため、撮影時の感色性は近い方式の Dufaycolor を採用しています。格子模様は描きません。", "남아 있는 원작의 색조로 재구성한 1913년 컬러 건판입니다. 촬영용과 감상용 색 스크린을 따로 썼고 감상용은 옅게 염색되어, 채도가 매우 낮고 전체적으로 청회색을 띠며 검정이 깊지 않습니다. 색 필터의 분광 자료는 공개되지 않아 촬영 시 감색성은 비슷한 방식인 Dufaycolor를 따릅니다. 격자 무늬는 그리지 않습니다."],
  "新選用時採用依實拍照片校正的色調：暗部深紅，亮部轉為明亮的黃色。0 為校正前較暗的橘紅色，早先儲存的照片維持不變。": ["Used for newly selected film: color calibrated against real photographs, with deep red shadows turning to bright yellow in the highlights. 0 is the earlier, darker orange-red look. Previously saved photos do not change.", "新しく選んだときは、実写に合わせて調整した色調を使います。暗部は深い赤、明部は明るい黄色に変わります。0 は調整前の暗めの橙赤色です。以前に保存した写真は変わりません。", "새로 선택하면 실제 사진에 맞춰 보정한 색조를 사용합니다. 암부는 짙은 빨강, 명부는 밝은 노랑으로 바뀝니다. 0은 보정 전의 더 어두운 주황빛 빨강입니다. 이전에 저장한 사진은 바뀌지 않습니다."]
};
