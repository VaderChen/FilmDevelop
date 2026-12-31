# 更新紀錄

[繁體中文](CHANGELOG.md) · [English](CHANGELOG.en.md) · [日本語](CHANGELOG.ja.md) · [한국어](CHANGELOG.ko.md)

<!-- 由 scripts/release_notes.py 產生；請修改 history.json。 -->

## 1.26.1231 build 1707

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

## 1.26.1230 build 1827

相較版本：**1.26.1230 build 0845**。

- **新增**：新增 10 款底片風格：Autochrome、Dufaycolor、Agfacolor、Agfa Vista 200、Technical Pan、Polaroid Spectra、Polaroid 669、Fujifilm Instax、Cyanotype（藍曬）與 Albumen Print（蛋白相紙）。Vista 200、Technical Pan 與即影即有依原廠資料；其他依論文與實測光譜重建，沒有公布的部分（如 Autochrome 的反差、Agfacolor 的層間抑制）為設計值。
- **新增**：新增「底片過期」與「染料褪色」：前者依 NASA 的量測模擬底片存放多年累積的灰霧，後者依實測速率模擬彩色照片老化後的偏色。預設皆不啟用，沒有適用資料的底片會停用。
- **新增**：新增「預先曝光」：讓整張底片均勻多受一點弱光，柔化反差、抬高暗部，並可選擇補光的冷暖。預設不啟用。
- **新增**：黑白風格新增「正片染色」：重現默片時代印在染色片基上的 16 種顏色，依 Kodak 1929 年公布的資料重建，可與相片調色併用。預設不啟用。
- **改善**：長時間曝光可改用各款底片的原廠補償表計算感度下降與偏色；「虛擬曝光秒數」改為快門刻度，每格約 1/3 級。
- **修正**：重新點選目前的底片時，不再多出一步沒有變化的復原，也不再清掉重做紀錄。
- **修正**：修正英、日、韓文介面的單位「級」一直顯示中文，並停用對目前底片沒有作用的滑桿。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1230-build-0845...v1.26.1230-build-1827) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1230-build-1827/desktop/RESTORATION.md)

## 1.26.1230 build 0845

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

## 1.26.1228 build 2019

相較版本：**1.26.1227 build 1704**。

- **修正 · macOS**：修正主程式的最低系統版本誤標為 macOS 27.0，現在與說明一致，為 macOS 14；封裝時會自動檢查，避免再次發生。
- **改善 · macOS**：大幅加快匯出並降低記憶體用量。以 2,400 萬像素 NEF 在 M4 上量測：底片匯出約 5.5 → 1.3 秒，記憶體峰值減少約 28–41%。原片只有極少數像素值有捨入差異（最多 1/65535）；底片與數位風格的差異肉眼難辨，平均不到 0.02 階（共 255 階）。
- **改善 · macOS**：調整滑桿時預覽更即時。以同一張照片套用 Ektar 100 量測：拖曳中每次更新約 350 → 80 毫秒，放開後約 660 → 170 毫秒。
- **新增**：新增黑白相片調色：硫化轉為棕褐，硒偏紫褐並加深最暗處，金偏藍黑，鐵藍轉為藍色，可調整調色程度。只影響黑白風格，預設不啟用；色調依原廠文件的描述近似，並非量測值。
- **新增**：底片質感新增三項控制，預設皆為 0，既有配方不受影響：「乳劑分層」讓暗部顆粒較粗、亮部較細；「層間效應」提高色彩分離與邊緣反差；「紅暈光環」在強光周圍形成光環。
- **改善**：內建 LibRaw 解析的去馬賽克改為多執行緒，加快 RAW 開啟與匯出，解碼結果不變。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1227-build-1704...v1.26.1228-build-2019) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1228-build-2019/desktop/RESTORATION.md)

## 1.26.1227 build 1704

相較版本：**1.26.1004 build 1004**。

- **改善 · macOS**：降低匯出與預覽的記憶體峰值：匯出只解碼該次需要的 RAW 顯影，並提早釋放來源影像。2,400 萬像素 NEF 的匯出峰值約減少 24–47%，輸出維持不變；部分底片匯出時間約增加 1–4%。
- **改善 · Windows**：加快沒有可用 Vulkan 時的底片與數位風格運算，並減少影像處理的暫存記憶體；配方、操作與輸出維持不變。
- **改善 · Windows**：降低大尺寸照片匯出的記憶體用量：RAW 已有相機顯影時不再多複製一份影像，並在編碼前先釋放來源。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-1004...v1.26.1227-build-1704) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1227-build-1704/desktop/RESTORATION.md)

## 1.26.1004 build 1004

相較版本：**1.26.1004 build 0036**。

- **新增**：在修復筆刷左邊加入液化筆刷，提供局部推移、局部還原、半徑與強度控制；逐筆保存並支援復原／重做，重開照片及原尺寸匯出保留變形，不需下載模型。
- **新增**：液化與修復筆刷支援 Shift＋滾輪調整大小，向上放大、向下縮小，滑桿與游標同步；維持既有範圍，調整大小不新增修圖歷史。
- **改善**：統一照片工具列下拉選單的高度、間距、箭頭與焦點樣式，改善四語文字顯示；修正液化及修復工具列在深色主題的背景。
- **改善**：逐函式最佳化液化網格驗證、序列化、歷史與原生取樣，重用未變形來源像素與不可變網格；減少重複解碼、配置及局部筆畫暫存，維持既有筆刷效果與浮點色彩精度。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1004-build-0036...v1.26.1004-build-1004) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1004-build-1004/desktop/RESTORATION.md)

## 1.26.1004 build 0036

相較版本：**1.26.1003 build 1503**。

- **改善**：柔膚改用多尺度亮度處理，優先改善局部明暗不均並保留細紋、原膚色與立體光影；增加滑桿中高段的作用，末段混合強度不再提前封頂。
- **改善**：美白改為保留個人底色的明度曲線，不再統一降低飽和度與反差；加強滑桿提亮效果，同時保護高光、純黑、HDR 與透明度。
- **修正**：改善欠曝膚色辨識，人物遮罩外與完全透明區域不再殘留膚質效果；增加偏紅細節保護，遮罩細化後再次排除低可信區域。
- **修正**：統一跨平台降噪的逐通道保邊處理，修正中段作用偏弱及透明像素污染鄰近色彩；效果混合沿用來源覆蓋率，避免半透明影像越調越不透明。
- **修正**：分區淡化改用共同的單調亮度曲線，修正強烈暗部淡化時相鄰階調反轉；保留既有分區控制與操作方式。
- **修正**：HDR 對數亮度重建保留純黑與極暗階調，避免數值穩定處理抬升黑位或截斷暗部；保留自訂黑位控制與浮點高光。
- **改善**：統一導向濾波的取樣座標及上採樣，減少預覽、匯出與分塊運算差異；小型係數圖保留在 GPU 並沿用容量上限，減少 CPU 讀回與再次上傳。
- **改善**：改善輸出照片的顯影動畫：配合螢幕逐幀更新，最短顯現時間由 7 秒縮短為 6.2 秒，較久沒有進度回報時仍平順顯現，完成時連續減速定影；維持原有對話框、操作流程與預覽記憶體上限。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1503...v1.26.1004-build-0036) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1004-build-0036/desktop/RESTORATION.md)

## 1.26.1003 build 1503

相較版本：**1.26.1003 build 1300**。

- **改善**：最佳化配方編輯、驗證與自訂底片預設，減少重複 JSON 解碼、複製及記憶體配置，保留既有功能、畫面與操作流程。
- **改善**：遮罩資產改用最多 64 KiB 的串流緩衝區完成驗證與重複匯入比對；保留完整內容、尺寸及 SHA-256 檢查。
- **改善**：模型配對每個候選只評分一次，照片自然排序每個檔案只建立一次排序鍵；維持原配對判斷、同分處理、順序及縮圖識別。
- **改善**：最佳化 CPU Gaussian 取樣，維持原有浮點精度、權重及累加順序；macOS 與 Windows 各通過 114 組逐位元對照，Windows CPU／Vulkan 各 10 份匯出與 build 1300 完全相同。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1300...v1.26.1003-build-1503) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1503/desktop/RESTORATION.md)

## 1.26.1003 build 1300

相較版本：**1.26.1003 build 1109**。

- **修正**：修正外接磁碟 JPEG 匯出失敗，恢復單張與 MCP 顯影對話框、複選匯出張數與階段進度，確認取代後繼續保護來源照片。
- **修正**：第二輪修正 12 項 Swift 移植缺漏：底片重選、重設歷史、預覽重試、修復取消、直式裁切標籤、提示詞語言、PNG 8-bit 預設、自訂底片的儲存／複製／刪除／匯出，以及 RAW 切換失敗還原。
- **修正**：保留上一輪 13 項修正，包含 AI 七階段與取消、遮罩有效性、MCP 匯出設定、完整複選重設、照片副本定位與原生拖放。
- **修正 · Windows**：Windows 下載格式與本機模型選單隱藏 MLX，預設使用 GGUF；後端拒絕不支援平台的 MLX 下載，已下載檔案保留並顯示相容性說明。 同一目錄中的具名 mmproj 可正確配對；不猜測同分或不明確的組合。
- **改善**：減少狀態快照與復原歷史的重複配置，共用不可變影像字串與修復資料，清空淘汰紀錄參照；保持既有照片處理及介面版型。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1109...v1.26.1003-build-1300) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1300/desktop/RESTORATION.md)

## 1.26.1003 build 1109

相較版本：**1.26.1003 build 1026**。

- **修正**：修正舊 FilmYourPhoto 首次移轉時長時間沒有提示：啟動即顯示等待對話框，列出設定、舊照片紀錄、目錄掃描與調整移轉階段；已知總量時顯示實際處理數與進度條，完成後自動解除等待。原始照片與舊版資料保留。
- **修正**：修正更新下載同時出現「取消」與「取消下載」，以及資訊視窗同時出現「取消」與「關閉」；共用對話框已有取消或關閉操作時，不再追加重複按鈕。
- **修正**：補齊共用對話框的四語標題、說明、按鈕與進度文字；「關閉視窗」與開關的 Off 分開處理，檔名、模型名稱及使用者輸入保留原文。
- **修正**：名稱輸入為空白時停用確認，Enter 也不會送出；對話框的鍵盤事件不再傳到背景裁切、修復與原圖比較，關閉後可恢復原控制項的焦點。
- **改善**：提示詞編輯改用原生模態對話框，避免焦點移到背景；介面狀態更新保留草稿，取消後回到原本的編輯入口。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-1026...v1.26.1003-build-1109) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1109/desktop/RESTORATION.md)

## 1.26.1003 build 1026

相較版本：**1.26.1003 build 0924**。

- **新增**：目前照片需要另外安裝 Adobe DNG Converter 時，自動顯示確認對話框；確認後才用系統預設瀏覽器開啟 Adobe 官方下載頁，取代上一版僅提供照片下方入口的方式。
- **改善**：取消解碼器確認後保留畫面，同一張照片重試不反覆彈出；可從下方入口重新開啟。提示會等待其他對話框結束，忽略過期照片與無關錯誤，並提供四語說明。
- **修正**：更新下載視窗補上進度條，從 0% 起與百分比及容量同步，驗證安裝包時維持滿格；取消會清理暫存，舊下載事件不會影響新的對話框。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-0924...v1.26.1003-build-1026) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-1026/desktop/RESTORATION.md)

## 1.26.1003 build 0924

相較版本：**1.26.1003 build 0018**。

- **修正**：補上 Nikon HE／HE* NEF 與 GoPro GPR 的共同解碼流程：系統或 LibRaw 缺少解碼器時，使用已安裝的 Adobe DNG Converter 建立無損 RAW 快取，支援 Mac 與 Windows。
- **新增**：缺少補充解碼器時，在照片下方提供 Adobe 官方下載與重新偵測入口；使用者需自行完成原廠安裝。FilmDevelop 不內附 Adobe Converter，一般預覽不自動跳出安裝對話框。
- **修正**：GPR 加入照片匯入及兩平台 RAW 辨識；沒有可用內嵌縮圖時也能補充解碼，安裝後重新偵測可恢復列表縮圖。
- **改善**：補充解碼保留原始照片、調整識別與拍攝 EXIF；快取有內容驗證、容量上限、取消與結束清理。完整感光資料仍由共用 LibRaw 顯影，不以相機 JPEG 取代編輯來源。
- **改善**：補驗 Mac 47 張 RAW 的 141 次預覽／匯出、Windows 20 張的 60 次工作及預設系統模式 42 次工作；公開 EXIF、尺寸及像素差異紀錄。未知格式、JPEG XL／Enhanced DNG 與逐像素一致性仍有限制。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1003-build-0018...v1.26.1003-build-0924) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-0924/desktop/RESTORATION.md)

## 1.26.1003 build 0018

相較版本：**1.26.1002 build 2330**。

- **修正**：更新完成視窗改為顯示本次新增、修正與改善，列出比較版本，並依介面語言顯示繁中、英文、日文或韓文。
- **修正**：跨版本升級會分版列出尚未看過的更新；其他對話框關閉後會再次顯示摘要，避免更新說明被略過。
- **改善 · Windows**：Windows 免安裝 ZIP 縮減 C++ 除錯資料，保留原有影像演算、查表、模型與 Microsoft Runtime。
- **新增**：新增逐版更新紀錄；README、程式摘要與 GitHub Release 使用同一份四語資料，並補列 build 2330 相較 build 1323 的差異。
- **改善**：完整發布流程先清空專案 dist，再依序建置 Mac 與 Windows；驗證版本紀錄與成品清單，避免混入舊版封裝。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1002-build-2330...v1.26.1003-build-0018) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1003-build-0018/desktop/RESTORATION.md)

## 1.26.1002 build 2330

相較版本：**1.26.1002 build 1323**。

- **修正**：統一列表縮圖、編輯縮圖與完整預覽的顯示範圍，修正切換照片時過渡畫面突然放大的問題。
- **改善**：重用有容量上限的快取與 C++ 工作執行緒；Mac 軟體 RAW 編輯預覽採半尺寸解碼，完整預覽與匯出維持完整解碼。
- **改善**：共用乳劑晶體計算並對邊界重新計算，維持四樣本、三層與 FP32；指定量測的乳劑階段約快 30–35%，不代表整體預覽等幅加速。
- **新增 · Windows**：Windows 改為免安裝 ZIP，完整解壓即可執行，內附 12 個 Microsoft 原廠 VC++ x64 Runtime DLL；仍需要 WebView2。
- **新增 · Windows**：Windows 免安裝版可在程式內更新，檢查 ZIP 與逐檔 SHA-256，保留額外檔案並於啟動失敗時還原；舊 setup 版首次轉移需手動下載 ZIP。
- **修正**：修正 Swift Sendable 警告與建置系統相容性，並補驗 Windows CPU／Vulkan 影像與更新流程。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.1002-build-1323...v1.26.1002-build-2330) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1002-build-2330/desktop/RESTORATION.md)

## 1.26.1002 build 1323

相較版本：**1.26.0930 build 1745**。

- **新增**：桌面改為共用 Go／Wails，新增 Windows x64 Beta；Mac 繼續使用 Swift／C++ 影像引擎。
- **修正 · macOS**：舊 Swift Mac 版可直接更新；FilmYourPhoto 過渡包首次啟動即移轉安裝識別，後續使用標準 FilmDevelop 更新包。
- **新增**：沿用 Swift 的照片調整、星級、分類與自訂底片，新增移轉紀錄、資料庫匯出／匯入及重新定位；保留新版既有資料。
- **新增**：新增裁切還原及預設開啟的寫入 EXIF，匯出名稱與 Swift 一致；統一右鍵選單、按鈕分色、緊湊列表與自訂底片選取。
- **改善**：RAW 與計算加速預設為系統並保存選項；Windows 探測 Vulkan GPU，無法使用時回退 CPU。縮減重複封裝資源並檢查私人路徑。

[原始碼差異](https://github.com/VaderChen/FilmDevelop/compare/v1.26.0930-build-1745...v1.26.1002-build-1323) · [驗證紀錄](https://github.com/VaderChen/FilmDevelop/blob/v1.26.1002-build-1323/desktop/RESTORATION.md)

[Swift · 更新紀錄 (繁體中文)](CHANGELOG.swift.md)
