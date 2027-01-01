package recipes

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestOptionalFilmEffects(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	for key, stored := range map[string]string{"grainLayering": "grain_layering", "interimageAmount": "interimage_amount", "halationRing": "halation_ring", "tonerAmount": "toner_amount", "baseTintAmount": "base_tint_amount", "flashExposure": "flash_exposure", "takingLight": "taking_light", "flashColor": "flash_color", "lightLeak": "light_leak", "lightLeakSpread": "light_leak_spread"} {
		change := func(value int) (contract.Recipe, error) {
			return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":%q,"value":%d}]`, key, value))})
		}
		if strings.Contains(string(recipe.Adjustment), stored) {
			t.Fatal("未使用的欄位不應寫入既有配方", key)
		}
		edited, err := change(60)
		if err != nil {
			t.Fatal(key, err)
		}
		fields, err := library.Project(edited)
		if err != nil || fields[key] != float64(60) {
			t.Fatal("數值未套用", key, fields[key], err)
		}
		if _, err = change(101); err == nil {
			t.Fatal("超出範圍的數值被接受", key)
		}
	}
}

func TestPrintToner(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmHP5")
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(recipe); err != nil || fields["printToner"] != nil {
		t.Fatal("未使用的調色不應出現在既有配方", err)
	}
	change := func(value string) (contract.Recipe, error) {
		return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":"printToner","value":%s}]`, value))})
	}
	edited, err := change(`"sepia"`)
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(edited); err != nil || fields["printToner"] != "sepia" {
		t.Fatal("調色未套用", err)
	}
	for _, value := range []string{`"copper"`, `1`} {
		if _, err := change(value); err == nil {
			t.Fatal("不支援的調色被接受", value)
		}
	}
}

func TestBaseTint(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmHP5")
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(recipe); err != nil || fields["baseTint"] != nil {
		t.Fatal("未使用的染色不應出現在既有配方", err)
	}
	change := func(value string) (contract.Recipe, error) {
		return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":"baseTint","value":%s}]`, value))})
	}
	edited, err := change(`"candleflame"`)
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(edited); err != nil || fields["baseTint"] != "candleflame" {
		t.Fatal("染色未套用", err)
	}
	for _, value := range []string{`"sepia"`, `1`} {
		if _, err := change(value); err == nil {
			t.Fatal("不支援的染色被接受", value)
		}
	}
}

// 新版底片預設含有感光層校正、原廠清晰度、底片顆粒特性、色彩修訂、新版效果計算與原廠的長時間曝光資料；既有配方沒有這些欄位，必須照常開啟且維持未使用。
func TestLayerCalibrationKeepsSavedRecipes(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(recipe); err != nil || fields["layerCalibration"] != float64(100) || fields["filmSharpness"] != float64(100) || fields["filmGrain"] != float64(100) || fields["colorRevision"] != float64(100) || fields["effectsRevision"] != float64(3) {
		t.Fatal("新選用的底片應採用感光層校正、原廠清晰度、底片顆粒特性、色彩修訂與新版效果計算", err)
	}
	var document map[string]any
	if err := json.Unmarshal(recipe.Adjustment, &document); err != nil {
		t.Fatal(err)
	}
	for _, key := range []string{"layer_calibration", "film_sharpness", "film_grain", "reciprocity_data", "color_revision", "effects_revision"} {
		delete(document["filmEffects"].(map[string]any), key)
	}
	recipe.Adjustment, _ = json.Marshal(document)
	for name, open := range map[string]func(contract.Recipe) (contract.Recipe, error){
		"開啟": library.Normalize,
		"編輯": func(recipe contract.Recipe) (contract.Recipe, error) {
			return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"contrast","value":5}]`)})
		},
	} {
		opened, err := open(recipe)
		if err != nil {
			t.Fatal(name, "既有配方失敗：", err)
		}
		for _, key := range []string{"layer_calibration", "film_sharpness", "film_grain", "reciprocity_data", "color_revision", "effects_revision"} {
			if strings.Contains(string(opened.Adjustment), key) {
				t.Fatal(name, "既有配方不應自動加上 ", key)
			}
		}
	}
	document["filmEffects"].(map[string]any)["coupler_amount"] = nil
	delete(document["filmEffects"].(map[string]any), "coupler_amount")
	recipe.Adjustment, _ = json.Marshal(document)
	if _, err := library.Project(recipe); err == nil {
		t.Fatal("必要欄位缺少時仍應拒絕")
	}
}

func TestMeasuredPrintMaterials(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	for _, style := range []string{"filmVision250D", "filmHP5"} {
		recipe, err := library.Default(style)
		if err != nil {
			t.Fatal(err)
		}
		change := func(value string) (contract.Recipe, error) {
			return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":"scannerSource","value":"paper"},{"key":"paperProfile","value":%q}]`, value))})
		}
		for _, material := range []string{"professional", "cinema", "cinemaPremier", "cinemaEterna"} {
			edited, err := change(material)
			if err != nil {
				t.Fatal(style, material, err)
			}
			fields, err := library.Project(edited)
			if err != nil || fields["paperProfile"] != material || fields["scannerSource"] != "paper" {
				t.Fatal("相片材料未套用", style, fields["paperProfile"], err)
			}
			if !strings.Contains(string(edited.Adjustment), fmt.Sprintf(`"paper_profile":%q`, material)) {
				t.Fatal("相片材料未存入配方", style, material)
			}
		}
		if _, err = change("kodak"); err == nil {
			t.Fatal("未知的相片材料被接受")
		}
	}
}

// 幻燈片切換為相片時改用 Ilfochrome；負片與即影即有不受影響，同一批指定的材料優先。
func TestTransparencyPrint(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	for _, test := range []struct{ style, changes, material string }{
		{"filmVelvia50", `[{"key":"scannerSource","value":"paper"}]`, "ilfochrome"},
		{"filmAutochrome", `[{"key":"scannerSource","value":"paper"}]`, "ilfochrome"},
		{"filmVelvia50", `[{"key":"paperProfile","value":"reference"},{"key":"scannerSource","value":"paper"}]`, "reference"},
		{"filmVelvia50", `[{"key":"scannerSource","value":"film"}]`, "reference"},
		{"filmPortra400", `[{"key":"scannerSource","value":"paper"}]`, "reference"},
		{"filmInstax", `[{"key":"scannerSource","value":"paper"}]`, "reference"},
		{"filmScala200", `[{"key":"scannerSource","value":"paper"}]`, "reference"},
	} {
		recipe, err := library.Default(test.style)
		if err != nil {
			t.Fatal(err)
		}
		edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(test.changes)})
		if err != nil {
			t.Fatal(test.style, err)
		}
		if fields, err := library.Project(edited); err != nil || fields["paperProfile"] != test.material {
			t.Errorf("%s %s 的相片材料為 %v，應為 %s（%v）", test.style, test.changes, fields["paperProfile"], test.material, err)
		}
	}
}

// 增感／減感：既有配方不加欄位，可設定的範圍為 -1 至 3 級，恢復預設後回到正常沖洗。
func TestPushProcessing(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmTriX400")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(recipe.Adjustment), "push_processing") {
		t.Fatal("正常沖洗不應寫入配方")
	}
	change := func(value string) (contract.Recipe, error) {
		return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"pushProcessing","value":` + value + `}]`)})
	}
	for _, value := range []string{"-1", "1.5", "3"} {
		edited, err := change(value)
		if err != nil || !strings.Contains(string(edited.Adjustment), `"push_processing":`+value) {
			t.Fatal("增感未寫入配方", value, err)
		}
	}
	for _, value := range []string{"-2", "4", `"2"`} {
		if _, err := change(value); err == nil {
			t.Fatal("超出範圍的增感被接受", value)
		}
	}
}

// 拍攝曝光：既有配方不加欄位，可設定的範圍為 -2 至 4 級，恢復預設後回到正常曝光。
func TestShootingExposure(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(recipe.Adjustment), "shooting_exposure") {
		t.Fatal("正常曝光不應寫入配方")
	}
	change := func(value string) (contract.Recipe, error) {
		return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"shootingExposure","value":` + value + `}]`)})
	}
	for _, value := range []string{"-2", "1.5", "4"} {
		edited, err := change(value)
		if err != nil || !strings.Contains(string(edited.Adjustment), `"shooting_exposure":`+value) {
			t.Fatal("拍攝曝光未寫入配方", value, err)
		}
	}
	for _, value := range []string{"-3", "5", `"2"`} {
		if _, err := change(value); err == nil {
			t.Fatal("超出範圍的拍攝曝光被接受", value)
		}
	}
}

// 保存濕度：既有配方不加欄位；1970 年代相片預設為五十年、較乾燥的保存條件。
func TestFadingHumidity(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(recipe.Adjustment), "fading_humidity") || strings.Contains(string(recipe.Adjustment), "display_light") {
		t.Fatal("沒有褪色的配方不應寫入保存條件")
	}
	for value, valid := range map[string]bool{"0": true, "35": true, "100": true, "-1": false, "101": false, `"50"`: false} {
		edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"fadingHumidity","value":` + value + `}]`)})
		if valid != (err == nil) || valid && !strings.Contains(string(edited.Adjustment), `"fading_humidity":`+value) {
			t.Fatal("保存濕度的範圍不符", value, err)
		}
	}
	// 展示照度：0 為收在暗處，上限約為窗邊的照度。
	for value, valid := range map[string]bool{"0": true, "120": true, "1500": true, "-10": false, "1600": false} {
		edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"displayLight","value":` + value + `}]`)})
		if valid != (err == nil) || valid && !strings.Contains(string(edited.Adjustment), `"display_light":`+value) {
			t.Fatal("展示照度的範圍不符", value, err)
		}
	}
	print, err := library.Default("filmPrint1970")
	if err != nil {
		t.Fatal(err)
	}
	for _, part := range []string{`"dye_fading":50`, `"fading_humidity":25`, `"scanner_source":"paper"`, `"paper_profile":"professional"`} {
		if !strings.Contains(strings.ReplaceAll(string(print.Adjustment), " ", ""), part) {
			t.Error("1970 年代相片的預設缺少", part)
		}
	}
}

// 沖印店掃描的自動加減光與灰平衡：既有配方不加欄位，預設關閉。
func TestLabScan(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(recipe.Adjustment), "scan_dodging") || strings.Contains(string(recipe.Adjustment), "scan_balance") || strings.Contains(string(recipe.Adjustment), "scan_sharpness") {
		t.Fatal("預設關閉的配方不應寫入沖掃欄位")
	}
	for key, field := range map[string]string{"scanDodging": "scan_dodging", "scanBalance": "scan_balance", "scanSharpness": "scan_sharpness"} {
		for value, valid := range map[string]bool{"0": true, "50": true, "100": true, "-1": false, "101": false, `"50"`: false} {
			edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"` + key + `","value":` + value + `}]`)})
			if valid != (err == nil) || valid && !strings.Contains(string(edited.Adjustment), `"`+field+`":`+value) {
				t.Fatal("沖掃設定的範圍不符", key, value, err)
			}
		}
	}
}

// 灰塵與刮痕不在內建風格的預設值內；排列編號由 1 開始。
func TestFilmDust(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	for _, field := range []string{"film_dust", "film_scratches", "dust_pattern"} {
		if strings.Contains(string(recipe.Adjustment), field) {
			t.Fatalf("內建風格不應帶有 %s", field)
		}
	}
	for key, field := range map[string]string{"filmDust": "film_dust", "filmScratches": "film_scratches", "dustPattern": "dust_pattern"} {
		for value, valid := range map[string]bool{"1": true, "100": true, "0": key != "dustPattern", "101": false, "-1": false} {
			edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"` + key + `","value":` + value + `}]`)})
			if valid != (err == nil) || valid && !strings.Contains(string(edited.Adjustment), `"`+field+`":`+value) {
				t.Fatalf("%s=%s：%v %s", key, value, err, edited.Adjustment)
			}
		}
	}
}
