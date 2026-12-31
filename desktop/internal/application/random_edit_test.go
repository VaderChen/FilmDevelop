package application

import (
	"encoding/json"
	"math"
	"math/rand"
	"os"
	"path/filepath"
	"sort"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/photos"
)

// 以固定亂數執行大量編輯操作，確認復原、重做、切換照片與批次輸出看到的都是同一份狀態。
func TestRandomEditingKeepsStateConsistent(t *testing.T) {
	steps := 160
	if testing.Short() {
		steps = 40
	}
	for seed := int64(1); seed <= 2; seed++ {
		randomEditing(t, seed, steps)
	}
}

func editState(t *testing.T, a *App) string {
	t.Helper()
	a.mu.Lock()
	defer a.mu.Unlock()
	data, err := json.Marshal(a.snapshot())
	if err != nil {
		t.Fatal(err)
	}
	return string(data)
}

func randomValue(r *rand.Rand, schema object) any {
	if choices, ok := schema["enum"].([]any); ok {
		return choices[r.Intn(len(choices))]
	}
	switch schema["type"] {
	case "boolean":
		return r.Intn(2) == 0
	case "number", "integer":
		low, okLow := schema["minimum"].(float64)
		high, okHigh := schema["maximum"].(float64)
		if !okLow || !okHigh {
			return nil
		}
		value := low + r.Float64()*(high-low)
		if schema["type"] == "integer" || r.Intn(2) == 0 {
			value = math.Round(value)
		}
		return value
	}
	return nil
}

func randomEditing(t *testing.T, seed int64, steps int) {
	a, first := restoredParityApp(t)
	r := rand.New(rand.NewSource(seed))
	data, err := os.ReadFile(first)
	if err != nil {
		t.Fatal(err)
	}
	second := filepath.Join(filepath.Dir(first), "第二張.jpg")
	if err = os.WriteFile(second, append(data, 0), 0600); err != nil {
		t.Fatal(err)
	}
	if second, err = photos.Canonical(second); err != nil {
		t.Fatal(err)
	}
	if err = a.OpenDirectory(filepath.Dir(first)); err != nil {
		t.Fatal(err)
	}
	if err = a.OpenImage(first); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	properties := a.services.EditorProperties()
	keys := []string{}
	for key, schema := range properties {
		if randomValue(r, schema.(object)) != nil {
			keys = append(keys, key)
		}
	}
	sort.Strings(keys)
	if len(keys) < 60 {
		t.Fatalf("可測試的調整只有 %d 項", len(keys))
	}
	styles := []string{}
	for id := range a.defaults {
		styles = append(styles, id)
	}
	sort.Strings(styles)
	films := map[string]string{}
	undo, redo := []string{}, []string{}
	saved := map[string]string{}
	trace := []string{}
	fail := func(message string, detail ...any) {
		t.Helper()
		from := max(0, len(trace)-8)
		t.Fatalf("亂數 %d：%s %v\n最近的操作：%v", seed, message, detail, trace[from:])
	}
	run := func(message object) {
		t.Helper()
		if err := a.handle(message); err != nil {
			fail("操作失敗", err, message)
		}
		a.workers.Wait()
	}
	for step := 0; step < steps; step++ {
		before := editState(t, a)
		edit := true
		switch n := r.Intn(20); {
		case n < 8:
			changes := []any{}
			for range 1 + r.Intn(3) {
				key := keys[r.Intn(len(keys))]
				changes = append(changes, object{"key": key, "value": randomValue(r, properties[key].(object))})
			}
			data, _ := json.Marshal(changes)
			trace = append(trace, "調整 "+string(data))
			// 有些組合彼此衝突而被拒絕；拒絕時狀態不得改變。
			if err := a.handle(object{"action": "updateAdjustment", "adjustments": changes}); err != nil {
				trace[len(trace)-1] += "（拒絕：" + err.Error() + "）"
				if editState(t, a) != before {
					fail("被拒絕的調整仍改變狀態")
				}
			}
			a.workers.Wait()
		case n < 11:
			id := styles[r.Intn(len(styles))]
			if len(a.customFilms) > 0 && r.Intn(3) == 0 {
				id = a.customFilms[r.Intn(len(a.customFilms))].ID
			}
			trace = append(trace, "底片 "+id)
			run(object{"action": "setStyle", "style": id})
		case n < 13:
			trace = append(trace, "復原")
			run(object{"action": "undoEdit"})
			if len(undo) > 0 {
				if got := editState(t, a); got != undo[len(undo)-1] {
					fail("復原後的狀態不同")
				}
				redo, undo = append(redo, before), undo[:len(undo)-1]
			} else if editState(t, a) != before {
				fail("沒有紀錄時復原改變了狀態")
			}
			edit = false
		case n < 15:
			trace = append(trace, "重做")
			run(object{"action": "redoEdit"})
			if len(redo) > 0 {
				if got := editState(t, a); got != redo[len(redo)-1] {
					fail("重做後的狀態不同")
				}
				undo, redo = append(undo, before), redo[:len(redo)-1]
			} else if editState(t, a) != before {
				fail("沒有紀錄時重做改變了狀態")
			}
			edit = false
		case n < 17:
			target := first
			if a.source == first {
				target = second
			}
			trace = append(trace, "切換照片")
			saved[a.source] = before
			run(object{"action": "selectDirectoryPhoto", "id": photos.Identity(target)})
			if want, ok := saved[target]; ok && editState(t, a) != want {
				fail("切回照片後的狀態不同", firstDifference(want, editState(t, a)))
			}
			undo, redo, edit = nil, nil, false
		case n < 18:
			trace = append(trace, "恢復預設值")
			run(object{"action": "resetAdjustments", "style": a.selected})
			if a.selected != "original" {
				fail("恢復預設值沒有生效")
			}
		case n < 19 && len(films) < 5:
			name := "測試底片 " + string(rune('A'+len(films)))
			trace = append(trace, "儲存自訂底片 "+name)
			a.mu.Lock()
			recipe := clone(a.recipes[a.selected])
			a.mu.Unlock()
			if err := a.saveFilm(name, recipe, ""); err != nil {
				fail("無法儲存自訂底片", err)
			}
			films[name] = recipe.Style
			if editState(t, a) != before {
				fail("儲存自訂底片改變了照片狀態")
			}
			edit = false
		default:
			trace = append(trace, "複製後貼上")
			if err := a.batchPhotos([]string{a.source}, "copy", ""); err != nil {
				fail("無法複製", err)
			}
			a.workers.Wait()
			if err := a.batchPhotos([]string{a.source}, "apply", ""); err != nil {
				fail("無法貼上", err)
			}
			a.workers.Wait()
			if got := editState(t, a); got != before {
				fail("貼回自己後的狀態不同", firstDifference(before, got))
			}
		}
		after := editState(t, a)
		if edit && after != before {
			undo, redo = append(undo, before), nil
		}
		if len(undo) > 100 {
			undo = undo[len(undo)-100:]
		}
		a.mu.Lock()
		if len(a.undo) != len(undo) || len(a.redo) != len(redo) {
			fail("復原筆數不符", len(a.undo), len(undo), len(a.redo), len(redo))
		}
		projected, err := a.services.ProjectRecipes(a.recipes)
		shown, _ := json.Marshal(a.ui)
		current := clone(a.recipes[a.selected])
		source := a.source
		a.mu.Unlock()
		if want, _ := json.Marshal(projected); err != nil || string(shown) != string(want) {
			fail("畫面數值與配方不同", err)
		}
		normalized, err := a.services.NormalizeRecipe(clone(current))
		if err != nil || !sameRecipe(normalized, current) {
			fail("配方重新正規化後改變", err)
		}
		if err = a.persist(); err != nil {
			fail("無法保存", err)
		}
		_, doc, err := a.photoDocument(a.ctx, source)
		if err != nil {
			fail("無法讀回紀錄", err)
		}
		var exported contract.Recipe
		if exported, err = a.exportRecipe(doc); err != nil || !sameRecipe(exported, current) {
			want, _ := json.Marshal(current)
			got, _ := json.Marshal(exported)
			fail("批次輸出的配方與畫面不同", err, firstDifference(string(want), string(got)))
		}
	}
}

func firstDifference(want, got string) string {
	for i := 0; i < min(len(want), len(got)); i++ {
		if want[i] != got[i] {
			from := max(0, i-60)
			return "…" + want[from:min(len(want), i+60)] + " ≠ …" + got[from:min(len(got), i+60)]
		}
	}
	return ""
}
