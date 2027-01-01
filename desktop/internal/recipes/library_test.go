package recipes

import (
	"bytes"
	"compress/gzip"
	"encoding/json"
	"os"
	"reflect"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// 參考答案來自移植前的 Swift 執行檔，涵蓋所有控制項與 schema 1–12。
func TestSwiftCompatibility(t *testing.T) {
	file, err := os.Open("testdata/swift-reference.json.gz")
	if err != nil {
		t.Fatal(err)
	}
	defer file.Close()
	reader, err := gzip.NewReader(file)
	if err != nil {
		t.Fatal(err)
	}
	defer reader.Close()
	var fixture struct {
		Catalog json.RawMessage
		Cases   []struct {
			Name, Method string
			Input, Value json.RawMessage
			Valid        bool
		}
	}
	if err := json.NewDecoder(reader).Decode(&fixture); err != nil {
		t.Fatal(err)
	}
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	catalog, err := library.Catalog()
	if err != nil {
		t.Fatal(err)
	}
	// 新增的相容配方另與其 Swift 擷取資料比對，不改寫移植前的參考答案。
	var current, reference object
	_ = json.Unmarshal(catalog, &current)
	_ = json.Unmarshal(fixture.Catalog, &reference)
	ids, merged := map[string]bool{}, map[string]any{}
	for _, raw := range reference["styles"].([]any) {
		id := raw.(object)["id"].(string)
		ids[id], merged[id] = true, raw.(object)["mergedInto"]
	}
	entries := []any{}
	for _, raw := range current["styles"].([]any) {
		if id := raw.(object)["id"].(string); ids[id] {
			// 選單只留差異明顯的底片，與配方無關；併入的對象由 TestMergedFilmsPointToVisibleFilms 檢查。
			raw.(object)["mergedInto"] = merged[id]
			entries = append(entries, raw)
		}
	}
	current["styles"] = entries
	// 移植後新增的外框與日期格式。
	for key, added := range map[string]string{"frameStyles": "film35", "dateStyles": "dateBack"} {
		options := current[key].([]any)
		if last := options[len(options)-1].(object)["id"]; last != added {
			t.Fatal("選項清單的最後一項不符", key, last)
		}
		current[key] = options[:len(options)-1]
	}
	restoreOriginalDefaults(t, entries)
	baseline, _ := json.Marshal(current)
	assertJSON(t, baseline, fixture.Catalog)
	for _, test := range fixture.Cases {
		t.Run(test.Name, func(t *testing.T) {
			var result any
			var err error
			switch test.Method {
			case "normalizeRecipe":
				var request contract.Recipe
				if err := json.Unmarshal(test.Input, &request); err != nil {
					t.Fatal(err)
				}
				result, err = library.Normalize(request)
			case "editRecipe":
				var request contract.EditorRequest
				if err := json.Unmarshal(test.Input, &request); err != nil {
					t.Fatal(err)
				}
				result, err = library.Edit(request)
				// 移植後新開啟的日期印字改用拍攝日期；其餘欄位仍須與參考答案相同。
				if edited, ok := result.(contract.Recipe); ok && err == nil && bytes.Contains(request.Changes, []byte(`"dateEnabled"`)) {
					edited.Adjustment = bytes.Replace(edited.Adjustment, []byte(`"dateSource":"captured",`), nil, 1)
					result = edited
				}
			case "projectRecipes":
				var request map[string]contract.Recipe
				if err := json.Unmarshal(test.Input, &request); err != nil {
					t.Fatal(err)
				}
				result, err = library.ProjectMany(request)
			default:
				t.Fatal("未知測試操作")
			}
			if (err == nil) != test.Valid {
				t.Fatalf("接受結果不同：Swift valid=%v，Go error=%v", test.Valid, err)
			}
			if !test.Valid {
				return
			}
			actual, err := json.Marshal(result)
			if err != nil {
				t.Fatal(err)
			}
			assertJSON(t, actual, test.Value)
		})
	}
}

// 移植後刻意改變的底片預設：感光層校正、原廠的長時間曝光資料、以原廠清晰度取代藝術柔化、底片顆粒特性，以及依原廠顆粒度換算的顆粒量。
// 確認目前的數值後換回移植前的數值，其餘欄位仍須與參考答案完全相同。
func restoreOriginalDefaults(t *testing.T, styles []any) {
	t.Helper()
	grain := map[string][2]float64{
		"filmPortra160": {14, 10}, "filmPortra800": {17, 24}, "filmEktar100": {12, 8}, "filmGold200": {17, 20},
		"filmEktachrome100": {15, 10}, "filmVelvia50": {15, 9}, "filmProvia100F": {15, 8},
		"filmHP5": {45, 28}, "filmFP4": {34, 15}, "filmOrtho80": {30, 12},
		"filmVision50D": {23, 7}, "filmVision250D": {22, 13}, "filmVision200T": {25, 12}, "filmVision500T": {20, 23},
		"filmCineStill800T": {24, 28},
	}
	// 有清晰度資料的片種，原本的藝術柔化量。
	softening := map[string]float64{
		"filmPortra160": 3, "filmPortra400": 5, "filmPortra800": 8, "filmEktar100": 1, "filmGold200": 6,
		"filmVision50D": 2, "filmVision250D": 4, "filmVision200T": 4, "filmVision500T": 7, "filmCineStill800T": 8,
		"filmEktachrome100": 2, "filmVelvia50": 1, "filmProvia100F": 2, "filmHP5": 6, "filmFP4": 3, "filmOrtho80": 2,
		"filmSFX200": 5, "filmDelta3200": 8, "filmBleachBypass": 5, "filmCrossProcess": 4, "filmLomoPurple": 4,
	}
	// 套用原廠特性曲線的反轉片，沖洗反差改由 1 開始。
	contrast := map[string]float64{"filmEktachrome100": 1.04, "filmVelvia50": 1.12, "filmProvia100F": 1.02}
	for _, raw := range styles {
		style := raw.(object)
		id, family := style["id"].(string), style["filmFamily"].(string)
		adjustment, projected := style["adjustment"].(object), style["uiAdjustment"].(object)
		effects := adjustment["filmEffects"].(object)
		if reversal := style["isReversal"] == true; reversal != (family == "reversal" || id == "filmScala200" || id == "filmAutochrome" || id == "filmDufaycolor" || id == "filmPaget" || id == "filmPolaroidSpectra" || id == "filmInstax" || id == "filmPolaroid669" || id == "filmPolaroid600" || id == "filmPolaroid667" || id == "filmPolaroid55" || id == "filmCyanotype" || id == "filmAlbumen" || id == "filmPalladium" || id == "filmAgfacolor") {
			t.Errorf("%s 的正片標記為 %v", id, reversal)
		}
		delete(style, "isReversal")
		// 第三版依實拍對照校正了反差與偏色，說明隨之改寫；數值仍須與參考答案相同。
		if id == "filmCrossProcess" {
			if text, _ := style["filmAlgorithm"].(string); !strings.Contains(text, "負片藥水") {
				t.Errorf("正片負沖的說明未更新：%s", text)
			}
			style["filmAlgorithm"] = "各感色層使用不同曝光斜率與偏移，形成隨明暗變化的色偏。"
		}
		unsupported := map[string]bool{"filmKodachrome1940": true, "filmPolaroid667": true, "filmPolaroid55": true, "filmPolaroidSX70": true, "filmPolaroidSpectra": true, "filmInstax": true, "filmPolaroid669": true, "filmPolaroid600": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true, "filmCollodion": true, "filmTechnicolor": true, "filmTechnicolorTwoColor": true, "filmRedscale": true, "filmAutochrome": true, "filmDufaycolor": true, "filmPaget": true, "filmAgfacolor": true}
		if push := style["supportsPushProcessing"] == true; push != (family != "" && family != "camera" && !unsupported[id]) {
			t.Errorf("%s 的增感標記為 %v", id, push)
		}
		delete(style, "supportsPushProcessing")
		// 拍攝曝光只適用於沖印時可以補償的負片。
		if exposure := style["supportsShootingExposure"] == true; exposure != (family != "" && family != "camera" && family != "reversal" && id != "filmScala200" && !unsupported[id]) {
			t.Errorf("%s 的拍攝曝光標記為 %v", id, exposure)
		}
		delete(style, "supportsShootingExposure")
		noSharpness := map[string]bool{"filmKodachrome1940": true, "filmInfrared400": true, "filmPolaroidSX70": true, "filmTechnicolor": true, "filmTechnicolorTwoColor": true, "filmCollodion": true, "filmAutochrome": true, "filmDufaycolor": true, "filmPaget": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true, "filmAgfacolor": true}
		noReciprocity := map[string]bool{"filmKodachrome1940": true, "filmTechnicolor": true, "filmTechnicolorTwoColor": true, "filmCollodion": true, "filmAutochrome": true, "filmDufaycolor": true, "filmPaget": true, "filmAlbumen": true}
		film := family != "" && family != "camera"
		if sharp := style["supportsFilmSharpness"] == true; sharp != (film && !noSharpness[id]) {
			t.Errorf("%s 的底片清晰度標記為 %v", id, sharp)
		}
		if data := style["supportsReciprocityData"] == true; data != (film && !noReciprocity[id]) {
			t.Errorf("%s 的原廠補償標記為 %v", id, data)
		}
		delete(style, "supportsFilmSharpness")
		delete(style, "supportsReciprocityData")
		remapped := map[string]bool{"filmAerochrome": true, "filmLomoPurple": true, "filmRedscale": true, "filmTechnicolorTwoColor": true, "filmAgfacolor": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true}
		if light := style["supportsTakingLight"] == true; light != (film && style["isMonochrome"] != true && !remapped[id]) {
			t.Errorf("%s 的拍攝光線標記為 %v", id, light)
		}
		delete(style, "supportsTakingLight")
		// 「自然色彩」依照片自動修正，新選用時全部套用；說明文字也改為實際的作用。
		if id == "autoDetection" {
			if adjustment["intensity"] != float64(100) || projected["intensity"] != float64(100) || style["subtitle"] != "自動修正曝光與白平衡；正常的照片維持原貌" {
				t.Errorf("%s 的預設強度為 %v，說明為 %v", id, adjustment["intensity"], style["subtitle"])
			}
			adjustment["intensity"], projected["intensity"], style["subtitle"] = float64(50), float64(50), "曝光、白平衡自然修正"
		}
		// 改以相機直出校正的 Fujifilm 風格已含完整影調，預設的 HDR 由 25 改為 0。
		if id == "fujiClassicChrome" || id == "fujiClassicNeg" {
			if adjustment["hdrAmount"] != float64(0) || projected["hdrAmount"] != float64(0) {
				t.Errorf("%s 的預設 HDR 為 %v", id, adjustment["hdrAmount"])
			}
			adjustment["hdrAmount"], projected["hdrAmount"] = float64(25), float64(25)
		}
		// 有分層顆粒的彩色底片，「彩色比例」由 22 改為 100：新版計算以它控制三層顆粒的獨立程度，100 即原本的外觀。
		if effects["film_grain"] != nil && effects["film_grain"] != float64(0) && style["isMonochrome"] != true && family != "monochrome" && effects["grain_chroma"] != float64(0) {
			if effects["grain_chroma"] != float64(100) || projected["grainChroma"] != float64(100) {
				t.Errorf("%s 的彩色比例為 %v", id, effects["grain_chroma"])
			}
			effects["grain_chroma"], projected["grainChroma"] = float64(22), float64(22)
		}
		if grain := style["supportsFilmGrain"] == true; grain != (film && id != "filmScala200" && id != "filmPolaroid667" && id != "filmPolaroid55" && id != "filmPortra400BW" && id != "filmCyanotype" && id != "filmAlbumen" && id != "filmPalladium") {
			t.Errorf("%s 的底片顆粒特性標記為 %v", id, grain)
		}
		delete(style, "supportsFilmGrain")
		// 只有以彩色藥水沖洗的黑白片標示印在彩色相紙上，介面依此顯示相紙名稱。
		if color := style["printsOnColorPaper"] == true; color != (id == "filmPortra400BW") {
			t.Errorf("%s 的彩色相紙標記為 %v", id, color)
		}
		delete(style, "printsOnColorPaper")
		noDyes := map[string]bool{"filmPolaroid667": true, "filmPolaroid55": true, "filmTechnicolor": true, "filmTechnicolorTwoColor": true, "filmAutochrome": true, "filmDufaycolor": true, "filmPaget": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true, "filmCollodion": true, "filmPolaroidSX70": true, "filmPolaroidSpectra": true, "filmInstax": true, "filmPolaroid669": true, "filmPolaroid600": true}
		if fading := style["supportsDyeFading"] == true; fading != (film && family != "monochrome" && !noDyes[id]) {
			t.Errorf("%s 的染料褪色標記為 %v（%s）", id, fading, family)
		}
		delete(style, "supportsDyeFading")
		noExpiry := map[string]bool{"filmPolaroid667": true, "filmPolaroid55": true, "filmTechnicolor": true, "filmTechnicolorTwoColor": true, "filmAutochrome": true, "filmDufaycolor": true, "filmPaget": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true, "filmCollodion": true, "filmPolaroidSX70": true, "filmPolaroidSpectra": true, "filmInstax": true, "filmPolaroid669": true, "filmPolaroid600": true}
		if expiry := style["supportsExpiry"] == true; expiry != (film && !noExpiry[id]) {
			t.Errorf("%s 的底片過期標記為 %v", id, expiry)
		}
		delete(style, "supportsExpiry")
		instant := map[string]bool{"filmPolaroidSpectra": true, "filmInstax": true, "filmPolaroid669": true, "filmPolaroid600": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true}
		if printable := style["supportsTransparencyPrint"] == true; printable != (style["isMonochrome"] != true && !instant[id] && (family == "reversal" || id == "filmAutochrome" || id == "filmDufaycolor" || id == "filmPaget" || id == "filmAgfacolor")) {
			t.Errorf("%s 的幻燈片印相標記為 %v", id, printable)
		}
		delete(style, "supportsTransparencyPrint")
		noLayers := map[string]bool{"filmInfrared400": true, "filmCyanotype": true, "filmAlbumen": true, "filmPalladium": true}
		if layers := style["supportsLayerCalibration"] == true; layers != (film && !noLayers[id]) {
			t.Errorf("%s 的感光層校正標記為 %v", id, layers)
		}
		delete(style, "supportsLayerCalibration")
		if heat := style["respondsToTemperature"] == true; heat != (id == "filmPolaroidSpectra" || id == "filmPolaroid669" || id == "filmPolaroid600" || id == "filmPolaroid667") {
			t.Errorf("%s 的沖洗溫度標記為 %v", id, heat)
		}
		delete(style, "respondsToTemperature")
		var expected any
		if film && !noLayers[id] {
			expected = float64(100)
		}
		if effects["layer_calibration"] != expected || projected["layerCalibration"] != expected {
			t.Errorf("%s 的感光層校正為 %v，應為 %v", id, effects["layer_calibration"], expected)
		}
		delete(effects, "layer_calibration")
		delete(projected, "layerCalibration")
		// 修訂過彩度、灰階偏色或印相反差的片種預設採用修訂後的樣貌，其他片種不寫入這個欄位。
		revisedFilms := map[string]bool{"filmPortra160": true, "filmPortra400": true, "filmPortra800": true, "filmGold200": true, "filmPolaroidSX70": true, "filmVision50D": true, "filmVision250D": true, "filmVision200T": true, "filmVision500T": true, "filmReala100": true, "filmFP4": true, "filmDelta3200": true, "filmOrtho80": true, "filmRedscale": true}
		var revision any
		if revisedFilms[id] {
			revision = float64(100)
		}
		if (style["supportsColorRevision"] == true) != revisedFilms[id] || effects["color_revision"] != revision || projected["colorRevision"] != revision {
			t.Errorf("%s 的色彩修訂為 %v，應為 %v", id, effects["color_revision"], revision)
		}
		delete(style, "supportsColorRevision")
		delete(effects, "color_revision")
		delete(projected, "colorRevision")
		// LomoChrome Purple 改由完整效果開始；算圖的混合基準不變，早先儲存的照片維持原樣。
		if id == "filmLomoPurple" {
			if adjustment["intensity"] != float64(100) || projected["intensity"] != float64(100) {
				t.Errorf("%s 的預設強度為 %v", id, adjustment["intensity"])
			}
			adjustment["intensity"], projected["intensity"] = float64(50), float64(50)
		}
		// 新選用的風格一律採用新版計算；早先儲存的照片沒有這個欄位，維持原本的外觀。
		if effects["effects_revision"] != float64(3) || projected["effectsRevision"] != float64(3) {
			t.Errorf("%s 的效果計算為 %v，應為 3", id, effects["effects_revision"])
		}
		delete(effects, "effects_revision")
		// 新選用的風格，每張照片的顆粒與灰塵各自不同；這是內部欄位，不出現在介面。
		if effects["frame_variation"] != float64(1) {
			t.Errorf("%s 沒有啟用逐張不同的顆粒", id)
		}
		delete(effects, "frame_variation")
		delete(projected, "effectsRevision")
		// SX-70 的畫面寬度改為原廠的 79 mm；參考資料仍是當時的 36 mm。
		if id == "filmPolaroidSX70" {
			if effects["film_width_mm"] != float64(79) || projected["filmWidthMM"] != float64(79) {
				t.Errorf("SX-70 的畫面寬度為 %v，應為 79", effects["film_width_mm"])
			}
			effects["film_width_mm"], projected["filmWidthMM"] = float64(36), float64(36)
		}
		// VISION3 的層間效應已抵銷染料互染，掃描只做部分分色；Ektar 100 取 60，避免綠葉過濃。
		separation := float64(100)
		if strings.HasPrefix(id, "filmVision") {
			separation = 35
		} else if id == "filmEktar100" {
			separation = 60
		}
		if family != "" && family != "camera" && (effects["scan_density_correction"] != separation || projected["scanDensityCorrection"] != separation) {
			t.Errorf("%s 的掃描分色校正為 %v，應為 %v", id, effects["scan_density_correction"], separation)
		}
		if separation != 100 {
			effects["scan_density_correction"], projected["scanDensityCorrection"] = float64(100), float64(100)
		}
		var reciprocity any
		if family != "" && family != "camera" {
			reciprocity = float64(100)
		}
		if effects["reciprocity_data"] != reciprocity || projected["reciprocityData"] != reciprocity || effects["reciprocity_amount"] != float64(0) {
			t.Errorf("%s 的長時間曝光資料為 %v，應為 %v，且預設關閉", id, effects["reciprocity_data"], reciprocity)
		}
		delete(effects, "reciprocity_data")
		delete(projected, "reciprocityData")
		// 移植前的片種只有 Provia、Velvia 50 與 VISION3 預設帶層間效應。
		var coupling any
		if id == "filmProvia100F" {
			coupling = float64(65)
		} else if id == "filmVelvia50" {
			coupling = float64(50)
		} else if strings.HasPrefix(id, "filmVision") {
			coupling = float64(75)
		}
		if effects["interimage_amount"] != coupling || projected["interimageAmount"] != coupling {
			t.Errorf("%s 的層間效應為 %v，應為 %v", id, effects["interimage_amount"], coupling)
		}
		delete(effects, "interimage_amount")
		delete(projected, "interimageAmount")
		if original, changed := softening[id]; changed {
			if effects["film_sharpness"] != float64(100) || projected["filmSharpness"] != float64(100) ||
				effects["emulsion_mtf"] != float64(0) || projected["emulsionMTF"] != float64(0) {
				t.Errorf("%s 應使用原廠清晰度，且不疊加藝術柔化", id)
			}
			effects["emulsion_mtf"], projected["emulsionMTF"] = original, original
		} else if effects["film_sharpness"] != nil {
			t.Errorf("%s 沒有清晰度資料，不應寫入這個欄位", id)
		}
		var character any
		if family != "" && family != "camera" {
			character = float64(100)
			if id == "filmBleachBypass" {
				character = float64(50)
			} else if id == "filmAerochrome" || id == "filmLomoPurple" {
				character = float64(0)
			}
		}
		if effects["film_grain"] != character || projected["filmGrain"] != character {
			t.Errorf("%s 的底片顆粒特性為 %v，應為 %v", id, effects["film_grain"], character)
		}
		delete(effects, "film_grain")
		delete(projected, "filmGrain")
		delete(effects, "film_sharpness")
		delete(projected, "filmSharpness")
		if original, changed := contrast[id]; changed {
			chemistry := effects["developer_chemistry"].(object)
			if chemistry["contrast"] != float64(1) || projected["developerContrast"] != float64(1) {
				t.Errorf("%s 的沖洗反差為 %v，應為 1", id, chemistry["contrast"])
			}
			chemistry["contrast"], projected["developerContrast"] = original, original
		}
		// Gold 200 的紅、藍層反差與亮部色溫改以公開實拍為準。
		if id == "filmGold200" {
			chemistry := effects["developer_chemistry"].(object)
			if chemistry["red"] != float64(-12) || chemistry["blue"] != float64(16) || effects["scan_highlight_warmth"] != float64(-10) ||
				projected["developerRed"] != float64(-12) || projected["developerBlue"] != float64(16) || projected["scanHighlightWarmth"] != float64(-10) {
				t.Errorf("Gold 200 的灰階設定為 %v、%v、%v", chemistry["red"], chemistry["blue"], effects["scan_highlight_warmth"])
			}
			chemistry["red"], projected["developerRed"] = 2.5, 2.5
			chemistry["blue"], projected["developerBlue"] = float64(-2), float64(-2)
			effects["scan_highlight_warmth"], projected["scanHighlightWarmth"] = float64(0), float64(0)
		}
		if amount, changed := grain[id]; changed {
			if adjustment["grain"] != amount[0] || projected["grain"] != amount[0] {
				t.Errorf("%s 的顆粒量為 %v，應為 %v", id, adjustment["grain"], amount[0])
			}
			adjustment["grain"], projected["grain"] = amount[1], amount[1]
		}
	}
}

// 效果相近的底片只留一款：併入的對象必須看得到、不可再併入別款，黑白也不能換成彩色。
func TestMergedFilmsPointToVisibleFilms(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	visible := 0
	for id, style := range library.styles {
		target, _ := style["mergedInto"].(string)
		if target == "" {
			if style["isFilmStock"] == true && style["isHiddenFromCatalog"] != true {
				visible++
			}
			continue
		}
		into := library.styles[target]
		if into == nil || into["mergedInto"] != "" || into["isHiddenFromCatalog"] == true {
			t.Errorf("%s 併入的 %s 不在選單上", id, target)
			continue
		}
		if into["isMonochrome"] != style["isMonochrome"] {
			t.Errorf("%s 與併入的 %s 一款黑白、一款彩色", id, target)
		}
		if _, err := library.Default(id); err != nil {
			t.Errorf("%s 的配方必須保留：%v", id, err)
		}
	}
	if visible != 44 {
		t.Errorf("選單上有 %d 款底片，應為 44 款", visible)
	}
}

func TestHiddenSwiftCompatibility(t *testing.T) {
	data, err := os.ReadFile("testdata/swift-gr3-sky-orange.json")
	if err != nil {
		t.Fatal(err)
	}
	var reference object
	if err = json.Unmarshal(data, &reference); err != nil {
		t.Fatal(err)
	}
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	style := reference["id"].(string)
	if library.styles[style]["isHiddenFromCatalog"] != true {
		t.Fatal("相容配方必須隱藏於選用入口")
	}
	actual, _ := json.Marshal(library.styles[style])
	assertJSON(t, actual, data)
	recipe, err := library.Default(style)
	if err != nil {
		t.Fatal(err)
	}
	expected, _ := json.Marshal(reference["adjustment"])
	assertJSON(t, recipe.Adjustment, expected)
	if _, err = library.Normalize(recipe); err != nil {
		t.Fatal(err)
	}
	if _, err = library.Project(recipe); err != nil {
		t.Fatal(err)
	}
}

func assertJSON(t *testing.T, actual, expected json.RawMessage) {
	t.Helper()
	var got, want any
	if err := json.Unmarshal(actual, &got); err != nil {
		t.Fatal(err)
	}
	if err := json.Unmarshal(expected, &want); err != nil {
		t.Fatal(err)
	}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("與 Swift 參考配方不同\nGo: %s\nSwift: %s", actual, expected)
	}
}
