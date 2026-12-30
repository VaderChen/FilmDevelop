package recipes

import (
	"encoding/json"
	"testing"
)

// 新版計算的修正不隨風格強度打折，AI 結果須先折算；舊配方維持原值。
func TestScaleCorrectionsFollowsRevision(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("japaneseColor1")
	if err != nil {
		t.Fatal(err)
	}
	base := recipe
	var document map[string]any
	if err := json.Unmarshal(recipe.Adjustment, &document); err != nil {
		t.Fatal(err)
	}
	document["intensity"], document["exposure"], document["shadowWarmth"], document["saturation"], document["brightness"] = 60, 50, -31, 20, 70
	for _, revised := range []bool{true, false} {
		if !revised {
			delete(document["filmEffects"].(map[string]any), "effects_revision")
		}
		recipe.Adjustment, _ = json.Marshal(document)
		scaled, err := ScaleCorrections(recipe, base)
		if err != nil {
			t.Fatal(err)
		}
		if err := library.Validate(scaled); err != nil {
			t.Fatal(err)
		}
		var result map[string]any
		if err := json.Unmarshal(scaled.Adjustment, &result); err != nil {
			t.Fatal(err)
		}
		expected := map[string]float64{"exposure": 50, "shadowWarmth": -31, "saturation": 20, "brightness": 70, "intensity": 60}
		if revised {
			expected["exposure"], expected["shadowWarmth"], expected["brightness"] = 30, -19, 62
		}
		for key, value := range expected {
			if result[key] != value {
				t.Errorf("新版 %v：%s 為 %v，應為 %v", revised, key, result[key], value)
			}
		}
		// 再分析一次而 AI 原樣保留數值時，不再縮小。
		again, err := ScaleCorrections(scaled, scaled)
		if err != nil {
			t.Fatal(err)
		}
		if string(again.Adjustment) != string(scaled.Adjustment) {
			t.Error("重複折算改變了既有數值")
		}
	}
}
