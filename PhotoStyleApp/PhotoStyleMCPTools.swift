import PhotoStyleShared
import Foundation

enum PhotoStyleMCPTools {
    static let numericRanges: [String: ClosedRange<Double>] = {
        var ranges: [String: ClosedRange<Double>] = [:]
        for key in ["intensity", "brightness", "grain", "vignette", "denoise", "devignette", "backgroundBlur", "skinWhitening", "skinSmoothing", "hdrAmount"] { ranges[key] = 0...100 }
        for key in ["skinWarmth", "exposure", "vibrance", "saturation", "whiteBalanceWarmth", "whiteBalanceTint", "contrast", "vignetteBalance", "cropHorizontalPosition", "cropVerticalPosition"] { ranges[key] = -100...100 }
        ranges["cropRotation"] = -45...45
        for key in ["cropScale", "cropWidth", "cropHeight"] { ranges[key] = 20...100 }
        for region in ["highlight", "midtone", "shadow"] {
            for field in ["Exposure", "Warmth", "PlanBaseTone", "PlanContrast", "PlanTint", "PlanHighlights", "PlanShadows"] { ranges[region + field] = -100...100 }
            for field in ["Intensity", "Grain", "PlanFade", "PlanSoftness"] { ranges[region + field] = 0...100 }
        }
        for key in ["grainClumping", "grainChroma", "bloomAmount", "bloomThreshold", "halationAmount", "halationThreshold", "monochromeFilterStrength", "printContrast", "developmentAmount", "developmentTime", "developmentAgitation"] { ranges[key] = 0...100 }
        ranges["printExposure"] = PhotoFilmEffects.printExposureRange
        ranges["printExposureHighlights"] = PhotoFilmEffects.printExposureRange
        ranges["printExposureMidtones"] = PhotoFilmEffects.printExposureRange
        ranges["printExposureShadows"] = PhotoFilmEffects.printExposureRange

        ranges["developmentDiffusion"] = 0.02...1
        ranges["grainSize"] = 0.5...4
        ranges["bloomRadius"] = 0.05...2
        ranges["halationRadius"] = 0.01...0.3
        ranges["scanSaturation"] = 0...100
        ranges["scanDensityCorrection"] = 0...100
        ranges["scanFlare"] = 0...100
        ranges["scanDodging"] = 0...100
        ranges["scanBalance"] = 0...100
        ranges["scanSharpness"] = 0...100
        ranges["filmDust"] = 0...100
        ranges["filmScratches"] = 0...100
        ranges["dustPattern"] = 1...100
        ranges["scanMidtoneWarmth"] = -100...100
        ranges["scanHighlightWarmth"] = -100...100
        ranges["layerResponse"] = 0...100
        ranges["couplerAmount"] = 0...100
        ranges["couplerRadius"] = 0...1
        ranges["interimageAmount"] = 0...100
        ranges["layerCalibration"] = 0...100
        ranges["colorRevision"] = 0...100
        ranges["effectsRevision"] = 0...PhotoFilmEffects.currentRevision
        ranges["filmSharpness"] = 0...100
        ranges["filmGrain"] = 0...100
        ranges["pushProcessing"] = -1...3
        ranges["shootingExposure"] = -2...4
        ranges["reciprocityData"] = 0...100
        ranges["dyeFading"] = PhotoFilmFading.range
        ranges["fadingHumidity"] = PhotoFilmFading.humidityRange
        ranges["displayLight"] = PhotoFilmFading.displayRange
        ranges["expiredYears"] = PhotoFilmExpiry.range
        ranges["flashExposure"] = 0...100
        ranges["flashColor"] = -100...100
        ranges["takingLight"] = -100...100
        ranges["lightLeak"] = 0...100
        ranges["lightLeakPosition"] = 0...360
        ranges["lightLeakSpread"] = 0...100
        ranges["filmWidthMM"] = 8...120
        ranges["grainDistribution"] = 0...100
        ranges["grainLayering"] = 0...100
        ranges["emulsionMTF"] = 0...100
        ranges["paperScatter"] = 0...100
        ranges["paperWhite"] = 80...100
        ranges["paperDensityOffset"] = -1...1
        ranges["reciprocityAmount"] = 0...100
        ranges["exposureSeconds"] = 0.0001...3600
        ranges["halationBase"] = 0...100
        ranges["halationRing"] = 0...100
        ranges["tonerAmount"] = 0...100
        ranges["baseTintAmount"] = 0...100
        ranges["silverRetention"] = -100...100
        ranges["developerTemperature"] = 10...40
        ranges["developerActivity"] = 20...200
        for control in PhotoDeveloperSettings.Control.allCases { ranges[control.rawValue] = control.range }
        return ranges
    }()
    static let stringValues: [String: [String]] = [
        "scannerSource": PhotoFilmEffects.ScannerSource.allCases.map(\.rawValue),
        "printRecipe": PhotoPrintRecipe.allCases.map(\.rawValue),
        "paperProfile": PhotoFilmEffects.PaperProfile.allCases.map(\.rawValue),
        "printToner": PhotoFilmEffects.PrintToner.allCases.map(\.rawValue),
        "baseTint": PhotoFilmEffects.BaseTint.allCases.map(\.rawValue),
        "cropAspectRatio": CropAspectRatio.allCases.map(\.rawValue),
        "frameStyle": FrameStyle.allCases.map(\.rawValue),
        "dateStyle": DateStampStyle.allCases.map(\.rawValue),
        "dateSource": DateStampSource.allCases.map(\.rawValue),
        "grainMode": PhotoFilmEffects.GrainMode.allCases.map(\.rawValue),
        "printIlluminant": PhotoFilmEffects.Illuminant.allCases.map(\.rawValue),
        "viewIlluminant": PhotoFilmEffects.Illuminant.allCases.map(\.rawValue),
        "scannerProfile": PhotoFilmEffects.ScannerProfile.allCases.map(\.rawValue),
        "scannerIlluminant": PhotoFilmEffects.Illuminant.allCases.map(\.rawValue),
        "filmColorModel": PhotoFilmEffects.ColorModel.allCases.map(\.rawValue),
        "monochromeFilter": ["none", "yellow", "orange", "red", "green"]
    ]
    static let booleanKeys = ["frameEnabled", "dateEnabled"]
    static let adjustmentProperties: [String: Any] = {
        var values: [String: Any] = [:]
        for (key, range) in numericRanges { values[key] = ["type": "number", "minimum": range.lowerBound, "maximum": range.upperBound] }
        for (key, options) in stringValues { values[key] = ["type": "string", "enum": options] }
        let illuminants = PhotoFilmEffects.Illuminant.allCases.map { "\($0.rawValue) \($0.title)" }.joined(separator: "、")
        let descriptions = [
            "dateSource": "日期印字的來源：captured 拍攝日期，照片沒有紀錄時改用今天；today 處理當天。",
            "frameStyle": "外框樣式；film35 依 35 mm 底片的實際尺寸繪製，齒孔沿畫面長邊排列。",
            "dateStyle": "日期格式；dateBack 為日期背相機的 '98 12 31，一位數的月、日前面留空。",
            "scannerSource": "film 直接掃描底片（相容預設）；paper 先印相再掃描紙本正像。相片掃描略過負片色層分離，保留紙白與紙基效果；彩色幻燈片切換為 paper 時改用 ilfochrome 相紙，其餘反轉片維持直接掃描。",
            "paperProfile": "相片材料：reference 底片預設、glossy 亮面、matte 霧面、warmFiber 暖調纖維為藝術設定；professional 模擬 Kodak Endura 彩色相紙（黑白片為 ILFORD Multigrade 纖維紙 2 號，以彩色藥水沖洗的黑白片仍為 Endura），cinema、cinemaPremier、cinemaEterna 模擬 Kodak 2383、Kodak 2393 Premier（亮部略偏黃綠）與 Fujifilm ETERNA-CP 3513DI（彩度較低、暗部偏青、亮部偏黃綠）電影拷貝片，皆依原廠曲線、感光層與染料，黑白點與反差隨材料改變；ilfochrome 模擬 Ilfochrome（Cibachrome），由彩色幻燈片直接放大，只用於彩色幻燈片，其餘材料只用於負片。",
            "printRecipe": "印相配方：reference 底片預設、glossy 亮面、matte 霧面柔階、warmFiber 暖調纖維。限非反轉片底片；保留目前紙材，只套用紙白、紙黑密度偏移與散射並將掃描來源設為相片，保留底掃開關及風格，保留曝光、反差及底片設定。同批個別參數會在配方後套用。",
            "scannerProfile": "off 關閉掃描；neutral 中性掃描（預設）；warmCool 暖中調冷亮部；softPortrait 柔和人像；vivid 鮮明掃描；coolClean 冷色清透；fadedVintage 復古褪色。底片與原片皆可使用；數位相機模擬強制 off 並停用底掃；原片僅套用掃描色彩調整。設備工作流程參考風格：frontierSP500、noritsuHS1800、flextightX5、coolscan9000、epsonV850。非實測商用掃描器。",
            "scannerIlluminant": "底掃穿透光源，片基自動平衡；與印相、觀看光源分開。",
            "scanSaturation": "底掃色彩濃度，50 為中性，0 灰階；黑白底片維持灰階。",
            "scanDensityCorrection": "負片密度域色層去耦合程度，100 完整校正；正片與黑白略過。",
            "scanDodging": "沖印店掃描時逐張做的加減光：壓低過亮的天空、提亮暗部，細節的反差與顏色不變，全白的地方維持白。份量由每張照片的明暗差距決定，反差小的照片幾乎不變。50 自然，100 最強，0 關閉。掃描來源須為「底片沖掃」。",
            "scanBalance": "沖印店掃描時逐張校正色偏，例如日光底片拍鎢絲燈的橘色。確定是偏色才修正，並保留一部分；綠地、花田與顏色正常的照片不變。0 關閉。掃描來源須為「底片沖掃」，黑白底片不適用。",
            "scanSharpness": "沖印店掃描時的銳化：三色同時變化的邊緣與紋理變俐落，各色獨立的彩色顆粒變平順；黑白底片的顆粒會跟著變銳利。放大檢視時最明顯。50 適中，100 最強，0 關閉。掃描來源須為「底片沖掃」。",
            "filmDust": "底片表面的灰塵與細毛在掃描或放大時擋住光：負片的成品是白點與白絲，正片是黑點。數量與大小依 35 mm 底片的實測統計，100 為嚴重髒污，20 接近沒擦乾淨的底片，0 關閉。痕跡固定在底片上，裁切時不會移動；片幅越大，痕跡相對越小。",
            "filmScratches": "片基上的細刮痕，多半沿著走片方向：負片的成品是白線，正片是黑線。數值越高條數越多，0 關閉。",
            "dustPattern": "換一組灰塵與刮痕的位置。每張照片的痕跡各自不同；同一張照片用同一個數值，每次都相同。需先提高灰塵與毛屑或刮痕。",
            "scanFlare": "掃描器雜散光，0 關閉，100 相當於片基參考透射訊號的 0.5%。",
            "scanMidtoneWarmth": "底掃中調冷暖，正暖負冷，0 保留所選底掃風格。",
            "scanHighlightWarmth": "底掃亮部冷暖，正暖負冷，純白附近減弱染色。",
            "filmColorModel": "固定 spectral：LHTSS 光譜重建、多波段染料透射與獨立印片流程；只對底片款式生效。",
            "printExposureHighlights": "亮部曝光補償 EV，-16 至 +16；以保留反差的平滑曲線調整，允許相鄰明暗區域柔和連動；缺值時沿用全區曝光。",
            "printExposureMidtones": "中調曝光補償 EV，-16 至 +16；以保留反差的平滑曲線調整，允許相鄰明暗區域柔和連動；缺值時沿用全區曝光。",
            "printExposureShadows": "暗部曝光補償 EV，-16 至 +16；以保留反差的平滑曲線調整，允許相鄰明暗區域柔和連動；缺值時沿用全區曝光。",
            "printExposure": "全區連動曝光補償 EV，-16 至 +16，預設 0；以 EV 差值同時移動三區，保留三區差距，任一區到達範圍界限時整組停止；先在線性 RGB 套用共同曝光增益，再套用乳劑、顯影與底片色彩；高光保護另加柔和肩部。正值變亮、負值變暗。",
            "printIlluminant": "印相光源：\(illuminants)。一般風格與負片皆可使用，正片略過此光源。",
            "viewIlluminant": "觀看光源：\(illuminants)。風格與底片皆可使用，黑白維持灰階。",
            "printContrast": "風格與底片皆可調整的印相反差，50 保留原有基準；反轉片調整觀看密度反差。",
            "developmentAmount": "顯影擴散效果量，0 關閉；模擬共享顯影液耗竭與補充。",
            "developmentTime": "相對顯影時間，50 為基準，越大耗竭與鄰接作用越明顯。",
            "developmentDiffusion": "顯影液擴散尺度，以完整影像長邊百分比表示。",
            "layerResponse": "各感色層使用獨立暗部、斜率與高光曲線；0 保留原曲線。片種數據為藝術近似。",
            "couplerAmount": "模擬色層間的密度依賴顯影抑制；0 關閉，並非一般彩度。",
            "couplerRadius": "抑制劑影響鄰近區域的近似範圍，以畫面長邊百分比表示；需啟用色層抑制或層間效應。",
            "interimageAmount": "已顯影的色層抑制相鄰色層，提高色彩分離與邊緣反差；均勻灰階維持不變，0 關閉。",
            "effectsRevision": "各項調整採用的計算版本。4 為最新版：在 3 的基礎上，感光層的顯影差異只作用在底片，風格強度低於 100 時白色不再偏色。3 為第三版：在 2 的基礎上，分區顆粒疊加在整體顆粒上、高光補償從片種預設值到 100 平均增加、電影拷貝片採用自己的褪色速率、正片負沖採用較高的反差與彩度。2 為第二版：在 1 的基礎上重做曝光、亮度、對比、HDR、鮮豔度與飽和度，亮部與暗部保住層次、膚色不偏移；磨皮只柔化膚質並保留五官；底片的膚色依實測皮膚光譜校正。1 為第一版：顯影、藥水、印相反差、銀鹽密度、顆粒聚集、掃描雜散光、白平衡、降噪、暗角與柔膚的作用更明顯，曝光等修正不隨風格強度減弱，暗部不再斷層，裁切後顆粒與光暈依剩下的底片放大。0 為原本的計算；早先儲存的照片維持不變。",
            "colorRevision": "新選用時採用重新調整過的灰階偏色與掃描彩度：掃描的彩度與同款底片印成相片的結果較一致，中性灰也不再明顯偏黃。0 為修訂前的樣貌，早先儲存的照片維持不變。適用 Portra 160／400／800、Gold 200、SX-70、Reala 100 與 VISION3 四款；FP4 PLUS、Delta 3200 與 ORTHO PLUS 則修訂掃描反差，與同一張負片印在相紙上的反差一致。",
            "layerCalibration": "依 24 色卡的實測反射率修正各感光層的曝光，讓紅色不偏橘、膚色更準；有原廠特性曲線的底片，亮部與暗部的層次也依曲線呈現。中灰不變，0 為校正前的樣貌。",
            "filmWidthMM": "以毫米指定曝光片幅長邊；同樣輸出尺寸下，片幅越大，顆粒及光學散射尺度越小。",
            "grainDistribution": "增加大小晶體的分布寬度，並校正平均覆蓋面積；需啟用顆粒。",
            "grainLayering": "讓暗部由粗晶體、亮部由細晶體構成，平均亮度不變；0 為各階調粒徑相同，需啟用顆粒。",
            "filmSharpness": "依原廠資料表的 MTF 曲線重現底片的細節衰減與顯影邊緣效應；沒有公布資料的片種取同級底片。0 關閉。",
            "pushProcessing": "以較高（正）或較低（負）的感光度拍攝，再延長或縮短顯影。增感使反差與顆粒增加、暗部細節減少，減感相反；中灰亮度不變。負片依 Kodak Portra 800、Tri-X 400 與 T-MAX 400 的原廠曲線，黑白幻燈片依 Agfa Scala；彩色反轉片沒有公布曲線，為估計值。即影即有、濕版、特藝彩色、加色網屏、反裝底片、藍曬、蛋白相紙、鈀金相紙與 Agfacolor 不適用。",
            "shootingExposure": "拍攝時多曝（正）或少曝（負）幾級，沖印時再把中灰調回原位，因此不是單純變亮或變暗。多曝時暗部打開、亮部較早變淡，彩色底片顆粒變細、黑白底片變粗；少曝時暗部灰濁、細節消失，彩色底片顆粒變粗。能承受多少依底片而定：Portra 400 多曝 4 級仍然正常，Phoenix 200 多曝 1 級亮部就失去層次；底片飽和後，成品會偏亮、淡薄。暗部的灰濁程度依 Portra 400 的實際掃描校正。幻燈片、即影即有與歷史製程沒有沖印補償這一步，不適用。",
            "filmGrain": "彩色底片的三個感光層各有獨立的顆粒，依 Kodak 的分層顆粒曲線，沒有公布資料的片種取相近底片；黑白底片的顆粒隨銀密度增加，亮部比暗部明顯。0 為原本的顆粒，需啟用顆粒。",
            "emulsionMTF": "模擬片種與色層的光學細節衰減；0 保留原始解析力，數值不是實測 MTF。",
            "paperScatter": "印相後的紙基散射，相片掃描亦保留；直接底片掃描與未印相的正片不套用。",
            "paperWhite": "光學印相紙白的相對反射率；100 不額外降低紙白。",
            "paperDensityOffset": "調整印相材料最大密度；正值使紙黑更深，相片掃描亦保留。",
            "reciprocityAmount": "依虛擬曝光時間模擬感度與色層響應下降；0 關閉，並非數位照片 EXIF 的自動還原。",
            "exposureSeconds": "底片模擬的曝光時間；只用於互易律失效，不改動原圖 EXIF。",
            "expiredYears": "模擬沒拍過的底片放了多年才使用。天然輻射會讓底片在拍照前就先受一點光：暗部變灰、反差與感度下降、暗部顆粒變粗並帶偏色，亮部幾乎不變；感度越高越明顯，冷藏也擋不住。數值依 NASA 兩次太空任務量測十款底片的結果求得，天然背景取每年 0.1 rad；高溫與潮濕造成的變質沒有數據，未計入。掃描來源為「底片」時先扣掉一半灰霧（設計值，模擬沖印店的修正），「相片」則不扣。即影即有、特藝彩色與歷史製程不適用。",
            "flashExposure": "拍攝前後讓整張底片均勻多受一點弱光，電影攝影常用來柔化反差、帶出暗部細節：暗部抬高、反差降低、色彩變淡。數值是補光占中灰曝光的百分比，12 約低三級、25 約低兩級，與業界各自定義的「幾 % flash」不能直接換算。負片會調回中灰亮度，亮部因此略暗；幻燈片與即影即有則整體變亮。",
            "flashColor": "補光的顏色，主要留在暗部。正值偏暖，負值偏藍；±100 相當於 Kodak 85B 與 80A 濾鏡。需先提高預先曝光，黑白底片不適用。",
            "lightLeak": "相機背蓋的遮光海綿老化或沒關緊時，光線由縫隙照到底片。光從底片背面進來，最先照到感紅層，因此邊緣是紅、橘，往中心轉黃，最強處接近白；黑白、即影即有與彩色乾版等底片只變亮，不帶顏色。漏光與拍攝的光一起顯影，顆粒與反差由底片決定。每 14 約加一級，0 關閉。",
            "lightLeakPosition": "縫隙在畫面邊緣的位置，由上方中央起順時針計算：0 為上、90 為右、180 為下、270 為左。裁切時漏光留在原本的底片邊緣。需先提高漏光。",
            "lightLeakSpread": "光線往畫面內照進多遠：0 只在邊緣，100 可達畫面中央。需先提高漏光。",
            "takingLight": "底片依日光或鎢絲燈配色；光線不符又沒加濾鏡時會偏色，而且暗部與亮部偏得不一樣。正值偏暖，如日光底片拍鎢絲燈；負值偏藍，如燈光底片拍日光；±100 相當於日光與鎢絲燈互換。依各底片的感光光譜計算，與白平衡不同。黑白與色層特殊的底片不適用。",
            "dyeFading": "模擬彩色照片在暗處存放多年後的褪色。幻燈片依 1964 年 Ektachrome 的實測，青染料最先消失，畫面轉紅；掃描來源選「相片」時依 Kodak Ektacolor 37 相紙的實測，青染料先褪、白底逐漸泛黃，程度隨保存濕度而定；相紙選電影拷貝片時依 Kodak 公布的 1982 年以前拷貝片，青染料最先消失、黃染料次之，最後只剩洋紅，整個畫面變成粉紅；選「底片」時掃描的是負片，依 Vericolor III，變化很小。較新的底片與相紙穩定得多，請視為等效年數。黑白、加色、特藝彩色與即影即有不適用。",
            "fadingHumidity": "相片褪色時的保存環境。0 為乾燥（24°C、濕度 40%）：只有青染料明顯消失，相片偏紅；100 為潮濕（26°C、濕度 60%）：三層染料都褪，紙基泛黃，相片偏黃褐。依 Kodak Ektacolor 37 相紙在兩種條件下的原廠量測；電影拷貝片依 Kodak 公布的溫度與濕度係數換算，潮濕時約快 2.5 倍，片基不泛黃。需先提高染料褪色，掃描來源選「相片」；幻燈片與底片掃描只有一種條件的數據，不適用。",
            "displayLight": "相片掛在牆上或放在櫥窗時每天照 12 小時的照度，照的年數就是染料褪色的年數。0 為收在相簿裡；一般室內約 120 lux，窗邊約 1300 lux。見光時洋紅染料最先消失，相片偏青綠，而且亮部比暗部褪得快，與暗處褪色偏紅相反。洋紅與青依 Kodak Ektacolor 74 與 37 相紙的實測，黃染料沒有數據，取與青相同。需先提高染料褪色，掃描來源選「相片」；電影拷貝片不適用。",
            "reciprocityData": "依各款底片公布的長時間曝光補償表，計算感度下降、偏色與反差。沒有公布的片種取同類底片的平均；特藝彩色、濕版、蛋白相紙、Autochrome、Dufaycolor、Paget 與 Kodachrome 1940s 沿用共用公式。0 為全部使用共用公式；需先提高互易律失效。",
            "halationBase": "增加吸收並減弱基底返照；50 保留既有返照比例，需啟用紅暈。",
            "halationRing": "依片基厚度與全反射計算返照落點，在強光周圍形成光環；濕版等玻璃板較厚，光環也大得多。0 為一般柔和紅暈，需啟用紅暈。",
            "printToner": "模擬黑白相片的化學調色，只影響黑白風格：硫化轉為棕褐並變淡，硒偏紫褐並加深最暗處，金偏藍黑，鐵藍轉為藍色並變濃。none 為關閉。",
            "tonerAmount": "影像銀轉換的比例。硫化與鐵藍從亮部開始，未達 100 時暗部仍保留黑色；硒與金整體依比例轉換。",
            "baseTint": "把黑白影像印在預先染色的電影正片上，只影響黑白風格：亮部染成單一顏色，暗部仍是黑色，可與相片調色併用。顏色依 Kodak 1929 年公布的 Sonochrome 主波長、透光率與光譜重建；深色片實際放映會更暗。none 為關閉。",
            "baseTintAmount": "染料的濃度；100 為原片的顏色，越低越接近無染色的黑白片。",
            "silverRetention": "在已顯影負片加入中性銀密度，影響掃描與印相；0 不額外保留銀。",
            "developerTemperature": "以 20°C 為參考的相對反應速率模型；需啟用顯影效果，不是特定藥水的時間表。",
            "developerContrast": "顯影反差倍率；1 保留原本反差。",
            "developerSpeed": "感度補償，以 EV 表示；正值提亮、負值壓暗。",
            "developerCompensation": "高光補償；越高越柔和壓縮亮部，0 關閉。",
            "developerGrain": "顯影密度的細微起伏，與乳劑顆粒量分開控制。",
            "developerAcutance": "加強明暗交界，0 關閉。",
            "developerRed": "紅色層的反差偏移，0 保留原色；黑白不套用。",
            "developerGreen": "綠色層的反差偏移，0 保留原色；黑白不套用。",
            "developerBlue": "藍色層的反差偏移，0 保留原色；黑白不套用。",
            "developerActivity": "顯影劑相對活性；100 為參考，用於反應速率，不代表實測藥水配方。",
            "developmentAgitation": "顯影液攪拌／補充程度；越高顯影越充分、反差越高，局部耗竭越少；50 為一般攪拌。",
            "grainMode": "統一使用 emulsion：顯影前 Poisson 晶體捕光與分層返照。顆粒量沿用 grain 與各分區 Grain。",
            "grainSize": "顆粒尺寸：原圖長邊 3000 像素時的像素大小；預覽與匯出依原圖比例換算。",
            "grainClumping": "乳劑晶體的聚集程度，調整局部 Poisson 粒子密度變化。",
            "grainChroma": "乳劑顆粒的彩色比例；黑白風格會維持灰階。",
            "bloomAmount": "高光中性散射柔光強度；0 關閉，與紅暈分別調整，隨整體風格強度縮放。",
            "bloomRadius": "柔光範圍，以未裁切原圖長邊百分比表示。",
            "bloomThreshold": "觸發柔光的線性亮度門檻百分比。",
            "halationAmount": "高光紅橙返照強度；黑白風格呈灰階光暈；0 關閉，隨整體風格強度縮放。",
            "halationRadius": "紅暈範圍，以未裁切原圖長邊百分比表示。",
            "halationThreshold": "觸發紅暈的線性亮度門檻百分比。",
            "monochromeFilter": "黑白感光色濾鏡，只在黑白風格生效；none 為關閉。",
            "monochromeFilterStrength": "黑白感光色濾鏡濃度；0 為自然灰階混色。"
        ]
        for (key, description) in descriptions {
            var property = values[key] as! [String: Any]
            property["description"] = description
            values[key] = property
        }
        for key in booleanKeys { values[key] = ["type": "boolean"] }
        return values
    }()

    static let definitions: [[String: Any]] = [
        tool("get_state", "讀取目前照片、風格、調整參數與處理進度。", readOnly: true),
        tool("list_styles", "列出可套用的照片風格與底片模型，包括底片分類與演算法描述。", readOnly: true),
        tool("get_preview", "取得目前處理結果的 JPEG 預覽影像。", readOnly: true),
        tool("open_image", "開啟本機照片並同步更新 App 的預覽、檔名與參數。", properties: ["path": ["type": "string", "description": "照片的絕對檔案路徑"]], required: ["path"]),
        tool("set_style", "選取風格並同步更新 App。", properties: ["style": ["type": "string", "enum": PhotoStyle.catalogCases.map(\.rawValue)]], required: ["style"]),
        tool("update_adjustments", "更新目前風格的參數並同步預覽與滑桿。所有參數會先驗證再套用。", properties: ["changes": ["type": "object", "properties": adjustmentProperties, "additionalProperties": false, "minProperties": 1]], required: ["changes"]),
        tool("import_color_calibration", "匯入量測色彩校準 JSON 並同步預覽；不由 AI 臆造係數。", properties: ["path": ["type": "string"]], required: ["path"]),
        tool("clear_color_calibration", "移除目前照片／風格的色彩校準並同步預覽。"),
        tool("run_ai", "啟動已安裝的本機 AI 分析；可提供僅限本次的 prompt 或語言，不會修改已儲存 Prompt。使用 get_state 查詢完成狀態。", properties: [
            "prompt": ["type": "string", "minLength": 1, "maxLength": 8000,
                       "description": "僅限本次的指令；去除前後空白後須為 1 至 8000 字元。省略時使用目前風格在指定語言的已儲存 Prompt。"],
            "language": ["type": "string", "enum": ["traditionalChinese", "english", "japanese", "korean"],
                         "description": "選擇本次使用的已儲存 Prompt 語言；省略時使用 App 目前語言，不改變介面偏好。"]
        ]),
        tool("cancel_ai", "要求取消 AI 分析；使用 get_state 確認運算清理完成，已完成套用的結果不會回復。"),
        tool("export_image", "以原始解析度匯出目前照片。PNG/TIFF 支援 8 或 16 bit；JPEG/WebP 僅支援 8 bit。不會自動降低指定色深，預設拒絕覆寫。", properties: [
            "path": ["type": "string", "description": "輸出絕對路徑，副檔名需與格式一致"],
            "format": ["type": "string", "enum": PhotoExportFormat.allCases.map(\.rawValue),
                       "description": "省略時依副檔名推斷；無法推斷時採 PNG，仍會驗證副檔名。"],
            "bitDepth": ["type": "integer", "enum": [8, 16],
                         "description": "每色彩通道位元數。省略時 TIFF 為 16，其餘為 8；8-bit PNG 不含透明度；JPEG/WebP 的 16 會被拒絕。"],
            "overwrite": ["type": "boolean", "default": false]
        ], required: ["path"]),
        tool("show_page", "切換 App 的前端頁面。", properties: ["page": ["type": "string", "enum": ["home", "styles", "films", "ai", "settings"]]], required: ["page"])
    ]
    static var names: [String] { definitions.compactMap { $0["name"] as? String } }

    private static func tool(_ name: String, _ description: String, readOnly: Bool = false, properties: [String: Any] = [:], required: [String] = []) -> [String: Any] {
        ["name": name, "description": description,
         "inputSchema": ["type": "object", "properties": properties, "required": required, "additionalProperties": false],
         "annotations": ["readOnlyHint": readOnly, "destructiveHint": name == "export_image", "openWorldHint": false]]
    }

    static func validate(_ name: String, arguments: [String: Any]) throws {
        guard let definition = definitions.first(where: { $0["name"] as? String == name }) else { throw failure("不支援的工具。") }
        let schema = definition["inputSchema"] as! [String: Any]
        let properties = schema["properties"] as! [String: Any]
        for key in arguments.keys where properties[key] == nil { throw failure("不支援的參數：\(key)") }
        for key in schema["required"] as! [String] where arguments[key] == nil { throw failure("缺少參數：\(key)") }
        for (key, value) in arguments {
            let property = properties[key] as! [String: Any]
            switch property["type"] as? String {
            case "string":
                guard let text = value as? String else { throw failure("\(key) 必須是字串。") }
                if let values = property["enum"] as? [String], !values.contains(text) { throw failure("\(key) 的值不受支援。") }
                if key == "prompt", text.contains("\0") {
                    throw failure("prompt 不可包含空字元（NUL）。")
                }
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                if let minimum = property["minLength"] as? Int, trimmed.count < minimum {
                    throw failure("\(key) 不可為空白。")
                }
                if let maximum = property["maxLength"] as? Int, trimmed.count > maximum {
                    throw failure("\(key) 不可超過 \(maximum) 字元。")
                }
            case "boolean":
                guard CFGetTypeID(value as CFTypeRef) == CFBooleanGetTypeID() else { throw failure("\(key) 必須是布林值。") }
            case "integer":
                guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
                      number.doubleValue.isFinite, number.doubleValue.rounded() == number.doubleValue else {
                    throw failure("\(key) 必須是整數。")
                }
                if let values = property["enum"] as? [Int], !values.contains(where: { Double($0) == number.doubleValue }) {
                    throw failure("\(key) 的值不受支援。")
                }
            case "object":
                guard let changes = value as? [String: Any], !changes.isEmpty else { throw failure("changes 必須是非空物件。") }
                for (key, value) in changes {
                    if let range = numericRanges[key] {
                        guard let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(), number.doubleValue.isFinite, range.contains(number.doubleValue) else { throw failure("\(key) 必須介於 \(range.lowerBound) 與 \(range.upperBound)。") }
                    } else if let values = stringValues[key] {
                        guard let text = value as? String, values.contains(text) else { throw failure("\(key) 的值不受支援。") }
                    } else if booleanKeys.contains(key) {
                        guard CFGetTypeID(value as CFTypeRef) == CFBooleanGetTypeID() else { throw failure("\(key) 必須是布林值。") }
                    } else { throw failure("不支援的調整參數：\(key)") }
                }
            default: break
            }
        }
        if name == "export_image" { _ = try exportOptions(arguments: arguments) }
    }

    static func exportOptions(arguments: [String: Any]) throws -> (format: PhotoExportFormat, bitDepth: Int) {
        guard let path = arguments["path"] as? String, path.hasPrefix("/"), !path.contains("\0") else {
            throw failure("請提供絕對檔案路徑。")
        }
        let fileExtension = URL(fileURLWithPath: path).standardizedFileURL.pathExtension.lowercased()
        let format: PhotoExportFormat
        if let requested = arguments["format"] {
            guard let name = requested as? String, let recognized = PhotoExportFormat(rawValue: name) else {
                throw failure("format 的值不受支援。")
            }
            format = recognized
        } else {
            format = PhotoExportFormat.allCases.first { $0.fileExtensions.contains(fileExtension) } ?? .png
        }
        guard format.fileExtensions.contains(fileExtension) else {
            throw failure("輸出副檔名與 format 不一致；\(format.displayName) 請使用 \(format.fileExtensions.map { "." + $0 }.joined(separator: "、"))。")
        }
        let bitDepth: Int
        if let requested = arguments["bitDepth"] {
            guard let number = requested as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID(),
                  number.doubleValue == 8 || number.doubleValue == 16 else {
                throw failure("bitDepth 必須是整數 8 或 16。")
            }
            bitDepth = number.intValue
        } else {
            bitDepth = format.defaultBitDepth
        }
        guard format.supportedBitDepths.contains(bitDepth) else {
            throw failure("\(format.displayName) 不支援 \(bitDepth) bit；若需 16 bit，請選擇 PNG 或 TIFF。")
        }
        return (format, bitDepth)
    }

    static func failure(_ message: String) -> NSError {
        NSError(domain: "PhotoStyleMCP", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
    static func result(_ value: [String: Any]) -> [String: Any] {
        let data = try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .withoutEscapingSlashes])
        return ["content": [["type": "text", "text": String(decoding: data, as: UTF8.self)]], "structuredContent": value, "isError": false]
    }
}
