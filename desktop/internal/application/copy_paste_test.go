package application

import (
	"encoding/json"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/models"
)

func repairFixture(id string) json.RawMessage {
	return json.RawMessage(`[{"id":"` + id + `","imageData":"AA==","maskData":"AA=="}]`)
}

// 複製調整參數不得把來源照片的修復內容帶到另一張照片，自訂底片保留的基礎配方也一樣。
func TestCopiedCustomFilmLeavesSourceRepairBehind(t *testing.T) {
	a := testApp(t)
	folder := t.TempDir()
	paths := []string{filepath.Join(folder, "a.png"), filepath.Join(folder, "b.png")}
	keys := []string{}
	for i, path := range paths {
		if err := os.WriteFile(path, []byte("fixture "+path), 0600); err != nil {
			t.Fatal(err)
		}
		key, doc, err := a.photoDocument(a.ctx, path)
		if err != nil {
			t.Fatal(err)
		}
		if i == 0 {
			recipe := a.defaults["filmPortra400"]
			recipe.RepairPatches = repairFixture("source-repair")
			doc.Selected, doc.CustomID = "filmPortra400", "custom-fixture"
			doc.Recipes["filmPortra400"] = recipe
			base := clone(recipe)
			doc.CustomBase = &base
		}
		if err = a.store.Save(key, *doc); err != nil {
			t.Fatal(err)
		}
		keys = append(keys, key)
	}
	if err := a.batchPhotos(paths[:1], "copy", ""); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if err := a.batchPhotos(paths[1:], "apply", ""); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	pasted, err := a.store.Load(keys[1])
	if err != nil {
		t.Fatal(err)
	}
	if data, _ := json.Marshal(pasted); strings.Contains(string(data), "source-repair") {
		t.Fatal("貼上調整時帶入來源照片的修復內容")
	}
}

// 目標照片目前使用的底片決定要保留的修復，不能取到其他底片留下的舊紀錄。
func TestPasteKeepsCurrentRepairOfTarget(t *testing.T) {
	a := testApp(t)
	folder := t.TempDir()
	source, target := filepath.Join(folder, "a.png"), filepath.Join(folder, "b.png")
	for _, path := range []string{source, target} {
		if err := os.WriteFile(path, []byte("fixture "+path), 0600); err != nil {
			t.Fatal(err)
		}
	}
	key, doc, err := a.photoDocument(a.ctx, target)
	if err != nil {
		t.Fatal(err)
	}
	doc.Selected = "filmHP5"
	for id, recipe := range a.defaults {
		recipe.RepairPatches = repairFixture("stale-repair")
		if id == doc.Selected {
			recipe.RepairPatches = repairFixture("current-repair")
		}
		doc.Recipes[id] = recipe
	}
	if err = a.store.Save(key, *doc); err != nil {
		t.Fatal(err)
	}
	if err = a.batchPhotos([]string{source}, "copy", ""); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if err = a.batchPhotos([]string{target}, "apply", ""); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	pasted, err := a.store.Load(key)
	if err != nil {
		t.Fatal(err)
	}
	for id, recipe := range pasted.Recipes {
		if !strings.Contains(string(recipe.RepairPatches), "current-repair") {
			t.Fatal("貼上後修復紀錄變成舊的內容", id)
		}
	}
}

// 每張照片的轉正角度與裁切各不相同，貼上外觀時不能換成來源照片的；需要統一裁切時另有選項。
func TestPasteKeepsCropOfTarget(t *testing.T) {
	a := testApp(t)
	folder := t.TempDir()
	keys, paths := []string{}, []string{}
	for i, rotation := range []float64{-4, 9, 0} {
		path := filepath.Join(folder, string(rune('a'+i))+".png")
		if err := os.WriteFile(path, []byte("fixture "+path), 0600); err != nil {
			t.Fatal(err)
		}
		key, doc, err := a.photoDocument(a.ctx, path)
		if err != nil {
			t.Fatal(err)
		}
		if i < 2 {
			style := []string{"filmPortra400", "filmHP5"}[i]
			fields := recipeFields(a.defaults[style])
			fields["cropRotation"], fields["contrast"] = rotation, []float64{30, 0}[i]
			doc.Selected, doc.Recipes[style] = style, withFields(a.defaults[style], fields)
			if err = a.store.Save(key, *doc); err != nil {
				t.Fatal(err)
			}
		}
		keys, paths = append(keys, key), append(paths, path)
	}
	check := func(operation string, expected []float64) {
		t.Helper()
		for _, step := range []struct {
			paths     []string
			operation string
		}{{paths[:1], "copy"}, {paths[1:], operation}} {
			if err := a.batchPhotos(step.paths, step.operation, ""); err != nil {
				t.Fatal(err)
			}
			a.workers.Wait()
		}
		for i, rotation := range expected {
			doc, err := a.store.Load(keys[i+1])
			if err != nil {
				t.Fatal(err)
			}
			fields := recipeFields(doc.Recipes[doc.Selected])
			if doc.Selected != "filmPortra400" || fields["contrast"] != float64(30) || fields["cropRotation"] != rotation {
				t.Fatalf("%s：%s 對比 %v 轉正 %v，應為 %v", operation, doc.Selected, fields["contrast"], fields["cropRotation"], rotation)
			}
		}
	}
	check("apply", []float64{9, 0})
	check("applyWithCrop", []float64{-4, -4})
}

// 有 AI 模型時切換底片會沿用曝光。舊版計算的曝光隨風格強度打折，新版不打折，換算後亮度才會相同。
func TestExposureKeepsEffectAcrossRevisions(t *testing.T) {
	a := testApp(t)
	a.source = "fixture.png"
	a.modelSettings.Enabled, a.modelSettings.Selected = true, "fixture"
	a.modelEntries = []models.Entry{{ID: "fixture", Ready: true}}
	old := recipeFields(a.recipes["filmPortra400"])
	delete(old["filmEffects"].(object), "effects_revision")
	old["exposure"], old["intensity"] = float64(40), float64(50)
	recipe, err := a.services.NormalizeRecipe(withFields(a.recipes["filmPortra400"], old))
	if err != nil {
		t.Fatal(err)
	}
	a.recipes["filmPortra400"], a.selected = recipe, "filmPortra400"
	carried, ok := a.recipeForLook("filmHP5")
	if !ok || math.Abs(recipeFields(carried)["exposure"].(float64)-20) > .5 {
		t.Fatal("舊版換到新版應沿用實際亮度", recipeFields(carried)["exposure"])
	}
	a.recipes["filmHP5"], a.selected = carried, "filmHP5"
	back, ok := a.recipeForLook("filmPortra400")
	if !ok || math.Abs(recipeFields(back)["exposure"].(float64)-40) > .5 {
		t.Fatal("新版換回舊版應沿用實際亮度", recipeFields(back)["exposure"])
	}
}

// 沒有開啟過的照片，批次輸出要與開啟後看到的相同，包含沿用的相框與日期。
func TestUnopenedPhotoUsesRememberedDecorations(t *testing.T) {
	a := testApp(t)
	a.decorations = map[string]object{"original": {"frameEnabled": true, "frameStyle": "whitePaperThin", "dateEnabled": false, "dateStyle": "numeric"}}
	path := filepath.Join(t.TempDir(), "photo.png")
	if err := os.WriteFile(path, []byte("fixture"), 0600); err != nil {
		t.Fatal(err)
	}
	_, doc, err := a.photoDocument(a.ctx, path)
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := a.exportRecipe(doc)
	if err != nil || recipeFields(recipe)["frameEnabled"] != true {
		t.Fatal("批次輸出遺漏沿用的相框", err)
	}
	doc.Fresh = false
	recipe, err = a.exportRecipe(doc)
	if err != nil || recipeFields(recipe)["frameEnabled"] != false {
		t.Fatal("已保存的照片不應再套用新照片的偏好", err)
	}
}

// 使用者選過側欄底片後，匯入的自訂底片也要出現在側欄；沒有選過時維持前端的預設全選。
func TestImportedFilmJoinsSidebarSelection(t *testing.T) {
	const enabledKey = "photoStyle.enabledFilms.v2"
	a := testApp(t)
	write := func(id, name string) string {
		film := CustomFilm{ID: id, Name: name, BaseStyle: "filmHP5", Adjustment: a.defaults["filmHP5"].Adjustment}
		data, err := json.Marshal(struct {
			CustomFilm
			Format  string `json:"format"`
			Version int    `json:"version"`
		}{film, "FilmDevelop.custom-film", 1})
		if err != nil {
			t.Fatal(err)
		}
		path := filepath.Join(t.TempDir(), "film.json")
		if err = os.WriteFile(path, data, 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	notified := 0
	a.emit = func(name string, _ any) {
		if name == "handleUIPreferences" {
			notified++
		}
	}
	if err := a.importFilm(write("custom-first", "第一款")); err != nil {
		t.Fatal(err)
	}
	saved := object{}
	if _, err := a.store.LoadState("ui-preferences.json", &saved); err != nil || saved[enabledKey] != nil || notified != 0 {
		t.Fatal("沒有清單時不應建立清單", err, saved, notified)
	}
	if err := a.store.SaveState("ui-preferences.json", object{enabledKey: `["original","filmHP5"]`}); err != nil {
		t.Fatal(err)
	}
	if err := a.importFilm(write("custom-second", "第二款")); err != nil {
		t.Fatal(err)
	}
	if _, err := a.store.LoadState("ui-preferences.json", &saved); err != nil || saved[enabledKey] != `["original","filmHP5","custom-second"]` || notified != 1 {
		t.Fatal("匯入的底片沒有加入側欄清單", err, saved, notified)
	}
	if len(a.customFilms) != 2 {
		t.Fatal("匯入的底片數量不符", len(a.customFilms))
	}
}

// 從資料包移轉到已有側欄清單的電腦時，自訂底片同樣要加入。
func TestArchivedFilmsJoinSidebarSelection(t *testing.T) {
	const enabledKey = "photoStyle.enabledFilms.v2"
	a := testApp(t)
	film := CustomFilm{ID: "custom-archived", Name: "移轉底片", BaseStyle: "filmHP5", Adjustment: a.defaults["filmHP5"].Adjustment}
	if err := a.store.SaveState("custom-films.json", []CustomFilm{film}); err != nil {
		t.Fatal(err)
	}
	a.customFilms = []CustomFilm{film}
	archive := filepath.Join(t.TempDir(), "library.zip")
	if err := a.writeLibraryArchive(archive); err != nil {
		t.Fatal(err)
	}
	b := testApp(t)
	if err := b.store.SaveState("ui-preferences.json", object{enabledKey: `["original"]`}); err != nil {
		t.Fatal(err)
	}
	plan, err := b.planLibraryImport(b.ctx, archive, map[string]string{})
	if err != nil {
		t.Fatal(err)
	}
	if err = b.applyLibraryImport(plan); err != nil {
		t.Fatal(err)
	}
	saved := object{}
	if _, err = b.store.LoadState("ui-preferences.json", &saved); err != nil || saved[enabledKey] != `["original","custom-archived"]` {
		t.Fatal("移轉的底片沒有加入側欄清單", err, saved)
	}
}

func TestFilmNamesKeepJapaneseVoicing(t *testing.T) {
	if filmNameKey("カラー") == filmNameKey("ガラー") || filmNameKey("ハレ") == filmNameKey("パレ") {
		t.Fatal("不同的日文名稱被視為同名")
	}
	if filmNameKey("ガラー") != filmNameKey("カ\u3099ラー") || filmNameKey("Café") != filmNameKey("CAFE") {
		t.Fatal("相同名稱的不同寫法應視為同名")
	}
}
