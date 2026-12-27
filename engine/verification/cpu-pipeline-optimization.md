# 運算與記憶體最佳化

日期：2026-12-27。基準為 `e9b17d46e4367030b5b82aadf230e2bd6a320fe0`（build 1004）。操作、配方參數、錯誤訊息與輸出像素均不變；沒有降低精度、減少取樣，也沒有改變架構或語言。

| 範圍 | 影響 |
| --- | --- |
| 共用 C++ CPU 管線（`engine/cpp`、`experiments/PhotoCoreCpp/src`） | **Windows 沒有可用 Vulkan 時的影像處理**，以及 Windows 不分後端都會執行的裁切、外框、日期、修補與檔案色彩轉換 |
| macOS 引擎（Swift／Core Image） | 降低匯出與預覽的峰值；速度大致不變 |

## C++ CPU 管線

### 耗時與記憶體

Apple M4 Pro（12 核心）、Apple clang、`-O3`。基線與新版交錯三輪取中位數；峰值是管線本身配置的影像記憶體，不含來源。量測時同機另有其他專案執行，負載平均約 24–40，因此**耗時倍率只供參考**，CPU 時間（全部執行緒加總）較能代表運算量。

| 案例 | 尺寸 | 耗時（ms） | 倍率 | CPU 時間 | 峰值（MiB） |
| --- | --- | ---: | ---: | ---: | ---: |
| Portra 400，預設 | 1536×1024 | 4,265 → 517 | 8.3× | −88% | 253 → 129 |
| Portra 400，全部效果 | 1536×1024 | 3,993 → 731 | 5.5× | −78% | 222 → 160 |
| HP5，預設 | 1536×1024 | 3,220 → 384 | 8.4× | −89% | 209 → 105 |
| Portra 400，背景模糊 | 1536×1024 | 5,898 → 842 | 7.0× | −84% | 349 → 141 |
| Classic Chrome，預設 | 1536×1024 | 221 → 77 | 2.9× | +3% | 150 → 29 |
| 日系彩色 1，預設 | 1536×1024 | 223 → 74 | 3.0× | −2% | 150 → 29 |
| 原片，旋轉裁切 | 1536×1024 | 32 → 12 | 2.7× | −16% | 58 → 20 |
| 原片，外框與日期 | 1536×1024 | 190 → 44 | 4.4× | −15% | 72 → 56 |
| Portra 400 匯出 | 6000×4000 | 16,346 → 6,195 | 2.6× | −64% | 2,203 → 733 |
| Portra 400 匯出，全部效果 | 6000×4000 | 29,462 → 9,232 | 3.2× | −52% | 4,034 → 1,191 |
| Classic Chrome 匯出 | 6000×4000 | 3,221 → 932 | 3.5× | −9% | 2,203 → 374 |
| 原片匯出 | 6000×4000 | 331 → 128 | 2.6× | −37% | 1,099 → 367 |

### 修改

| 位置 | 修改 |
| --- | --- |
| `film_development.cpp` | 參考反應只取決於一個變數，影像超過 65,536 像素時先建 4,096 格三次內插表。查表結果只在「加減誤差界限後仍捨入為同一個 Float32」時採用，否則改用原公式，因此輸出不變 |
| `film_optics.cpp` | 顆粒改為直接累加到所覆蓋的子取樣，累加順序不變；光暈只濾波實際取用的通道，成品分帶合成 |
| `tone_field.hpp` | 導向濾波只保留縮小的係數，讀取時逐列放大，取代整張遮罩與底圖 |
| `film_image.cpp`、`skin_math.hpp` | 高斯與方框濾波逐通道就地執行；不透明影像的 alpha 只存一個值；遮罩存單一平面；散景逐列輸出 |
| `film_spectral.cpp`、`film_scanner.cpp`、`film_digital.cpp` | 風格、相紙、掃描與強度混合逐列就地完成，每步走完一列再進下一步；固定斜率與矩陣每張只算一次 |
| `render_pipeline.hpp`、`depth.hpp` | 需要時才建立主體與深度遮罩，用畢釋放；幾何不變時不複製來源 |
| `pixel_transfer.hpp`（自 `codec.cpp` 抽出） | 8／16 bit 整數輸入以同一公式建立完整對照表；匯出分列轉換 |
| `engine/windows/codec.cpp`、`main.cpp` | RAW 已有相機顯影時不再先複製整張線性影像；匯出算圖完成後先釋放來源再編碼（2,400 萬像素約 366–732 MiB） |

反應表的誤差界限以 384 組參數、3,934 萬個取樣點驗證：沒有任何一點超過界限，最大誤差為界限的 0.12 倍；平均 7.8%、最多 11.6% 的取樣改用原公式。

試過但沒有採用：反混合迭代改排成可向量化的累加（光譜單核仍約 490 ns/px，沒有差別）；逐像素呼叫混合函式（數位風格的 CPU 反增 10–20%，已改為逐列）。

## macOS 引擎

實際 2,400 萬像素 NEF，新舊引擎交錯四輪。

| 匯出 | 峰值（MiB） | 耗時最小值（秒） |
| --- | ---: | ---: |
| 原片 JPEG | 3,550 → 2,331 | 1.31 → 1.34 |
| Classic Chrome PNG 16 bit | 2,831 → 1,926 | 5.60 → 5.40 |
| Portra 400 JPEG | 3,737 → 1,997 | 5.01 → 5.23 |
| Portra 400，多項效果 PNG 16 bit | 3,828 → 2,154 | 12.08 → 12.21 |
| Portra 400，旋轉與外框 | 3,736 → 2,847 | 8.69 → 8.85 |

- 底片顯影的 GPU 暫存超過 512 MiB 就更換 Core Image context，讓整批暫存立即釋放。運算圖、圖塊與精度設定不變；代價是這類匯出約多 1–4%。
- 匯出只解出配方需要的 RAW 顯影（線性或相機顯示），第一個階段完成即釋放來源。NEF 解碼本身的峰值約 1.9 GiB，是目前的下限。
- 預覽工作階段峰值 3.0 → 2.3 GB；連續編輯的回應時間與原本相同。
- 試過閒置時先釋放全尺寸來源（約 1.12 GB → 0.46 GB），但沒有採用：桌面宿主閒置 45 秒就會收回整個引擎程序，額外節省的時間很短，卻會讓下一次切到完整解析度慢約 0.6 秒。

## 驗證

- `render-equivalence.py`：699 例與 build 1004 逐位元一致，涵蓋 38 種底片、配方組合、極小與狹長尺寸、透明邊界、裁切、液化、修補、外框、日期，以及濾波與膚色函式；其中 4 例為無效參數，錯誤訊息相同。
- `pixel-transfer.cpp`：33 組一致，含全部 65,536 種 16 bit 數值。
- AddressSanitizer／UndefinedBehaviorSanitizer：699 例。ThreadSanitizer：約 250 例，涵蓋各個平行路徑。均無回報。
- CTest 全部通過。MinGW-w64 已建置完整 Windows 引擎與封裝；同一份 C++ 在 Mac 以 MoltenVK 執行的 19 項測試也通過。
- macOS：7 種匯出、6 種預覽，以及 5 張照片（NEF、JPG、PNG、HEIC）共 45 個預覽步驟，成品與中繼資料均相同。
- 既有測試 `preview-cache-smoke.py`（33 項）、`macos-resource-smoke.py`（77 項，含 Vulkan）與 `raw-preview-smoke.py`（軟體 RAW）以原驗收條件通過。
- `export-windows-*-data.py` 重新匯出後，色彩與框圖數值檔全部不變，只更新 manifest 的來源雜湊。

新建置的 macOS 引擎**第一次**執行時，系統會編譯著色器與模型：少數風格差 1/65535，主體偵測約需 10 秒。build 1004 的程式碼換上新的識別碼也有相同現象，再次執行即一致。

**尚未驗證：** build 1704 發布時仍沒有在實際 Windows 執行，也沒有 MSVC 版本；C++ 表格是同一份程式在 macOS 的結果，不是 Windows 的速度。後續應在 Windows 執行 `windows-semantics-smoke.ps1`、`windows-film-smoke.ps1`，並比對 CPU 與 Vulkan 匯出。

## 重現方式

```sh
python3 engine/verification/render-equivalence.py
python3 engine/verification/render-equivalence.py --only-bench --rounds 3
python3 engine/verification/render-equivalence.py --sanitize address,undefined
python3 engine/verification/render-equivalence.py --sanitize thread --filter style-all/film

P=experiments/PhotoCoreCpp
c++ -std=c++17 -O3 -DNDEBUG -fno-fast-math -ffp-contract=off -Iengine/cpp -I$P/include -I$P/src -isystem $P/third_party \
  engine/verification/pixel-transfer.cpp $P/src/core.cpp -pthread -o build/pixel-transfer && build/pixel-transfer
```

未指定 `--baseline` 時，基線由 Git 取出上述版本。完整樣本與來源摘要寫入 `build/compute-optimization-round4/`，不納入版本控制。
