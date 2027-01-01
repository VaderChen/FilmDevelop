package application

import (
	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/storage"
)

// 已編輯的照片停在當時的計算，升級 App 不改變成品。使用者選「更新計算」時才換到最新的 RAW 顯影與效果計算；各項調整的數值不變，可以復原。

func effectsRevisionOf(fields object) float64 {
	effects, _ := fields["filmEffects"].(object)
	revision, _ := effects["effects_revision"].(float64)
	return revision
}

func (a *App) currentEffectsRevision() float64 {
	return effectsRevisionOf(recipeFields(a.defaults["original"]))
}

func (a *App) updatedCalculation(recipe contract.Recipe) (contract.Recipe, bool) {
	latest, fields := a.currentEffectsRevision(), recipeFields(recipe)
	effects, ok := fields["filmEffects"].(object)
	if !ok || effectsRevisionOf(fields) >= latest {
		return recipe, false
	}
	previous := recipeFields(recipe)
	effects["effects_revision"] = latest
	if fields["sourceToneZones"] == nil {
		// 最早的計算會讓曝光隨風格強度打折。
		fields["exposure"] = carriedExposure(fields, previous)
	}
	return withFields(recipe, fields), true
}

// 更新後外觀可能改變時才提示。第四版只改變有感光層顯影差異的底片，其他風格停在第三版也相同。
func (a *App) calculationOutdated() bool {
	if a.source == "" {
		return false
	}
	if recordedRAWRendering(a.source, a.rawRendering) < recordedRAWRendering(a.source, currentRAWRendering) {
		return true
	}
	recipe := a.recipes[a.selected]
	if _, outdated := a.updatedCalculation(recipe); !outdated {
		return false
	}
	fields := recipeFields(recipe)
	if effectsRevisionOf(fields) < 3 {
		return true
	}
	chemistry, _ := fields["filmEffects"].(object)["developer_chemistry"].(object)
	for _, layer := range []string{"red", "green", "blue"} {
		if value, _ := chemistry[layer].(float64); value != 0 {
			return true
		}
	}
	return false
}

// 其他底片的紀錄一併更新，之後切換底片時不會再回到較早的計算。
func (a *App) updateDocumentCalculation(path string, doc *storage.Document) bool {
	rendering := recordedRAWRendering(path, currentRAWRendering)
	changed := doc.RAWRendering != rendering
	doc.RAWRendering = rendering
	for id, recipe := range doc.Recipes {
		if next, ok := a.updatedCalculation(recipe); ok {
			doc.Recipes[id], changed = next, true
		}
	}
	if doc.CustomBase != nil {
		if next, ok := a.updatedCalculation(*doc.CustomBase); ok {
			doc.CustomBase, changed = &next, true
		}
	}
	return changed
}

func (a *App) updateCalculation(message object) error {
	paths, err := a.selectionPaths(message)
	if err != nil {
		return err
	}
	if len(paths) > 1 {
		return a.batchPhotos(paths, "updateCalculation", "")
	}
	a.mu.Lock()
	if a.source == "" || a.previewBusy() {
		a.mu.Unlock()
		return nil
	}
	before := a.snapshot()
	a.installUpdatedCalculation()
	a.recordChange(before)
	err = a.refreshUI()
	a.mu.Unlock()
	if err != nil {
		return err
	}
	a.preview()
	return nil
}

func (a *App) installUpdatedCalculation() {
	document := storage.Document{Recipes: a.recipes, CustomBase: a.customBase}
	a.updateDocumentCalculation(a.source, &document)
	a.customBase, a.rawRendering = document.CustomBase, currentRAWRendering
}
