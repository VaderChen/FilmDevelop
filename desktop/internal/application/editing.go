package application

import (
	"context"
	"encoding/json"
	"errors"
	"image"
	"image/png"
	"io"
	"math"
	"os"
	"path/filepath"
	"reflect"
	"slices"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/storage"
	wruntime "github.com/wailsapp/wails/v2/pkg/runtime"
)

type editSnapshot struct {
	SubjectMask  *storage.SubjectMask
	Manual       storage.ManualAdjustments
	Selected     string
	Recipes      map[string]contract.Recipe
	CustomID     string
	CustomBase   *contract.Recipe
	RAWRendering int
	// 只以新值取代，歷史可共用同一份。
	SecondExposure *contract.SecondExposure
}

// 每次復原還原整個編輯交易，包含底片選取、共用幾何與修復資料。
func (a *App) snapshot() editSnapshot {
	return editSnapshot{SubjectMask: clone(a.subjectMask), Manual: clone(a.manual), Selected: a.selected, Recipes: copyRecipes(a.recipes), CustomID: a.selectedCustom, CustomBase: clone(a.customBase), RAWRendering: a.rawRendering, SecondExposure: a.secondExposure}
}
func (a *App) restore(s editSnapshot) error {
	a.subjectMask = clone(s.SubjectMask)
	a.manual = clone(s.Manual)
	a.selected = s.Selected
	a.rawRendering = s.RAWRendering
	a.secondExposure = s.SecondExposure
	a.recipes = copyRecipes(s.Recipes)
	a.selectedCustom = s.CustomID
	a.customBase = clone(s.CustomBase)
	a.detachUnavailableFilm()
	return a.refreshUI()
}

// 配方 JSON 只以完整新值取代，歷史記錄可共用不可變的補片位元組。
func copyRecipes(source map[string]contract.Recipe) map[string]contract.Recipe {
	result := make(map[string]contract.Recipe, len(source))
	for id, recipe := range source {
		result[id] = recipe
	}
	return result
}
func (a *App) pushHistory() { a.recordHistory(a.snapshot()) }

// 恢復預設值與貼上可能與目前狀態完全相同；沒有改變時不留空的復原紀錄，也不清除重做。
func (a *App) recordChange(before editSnapshot) {
	a.historyGroup = ""
	if !reflect.DeepEqual(before, a.snapshot()) {
		a.recordHistory(before)
	}
}
func (a *App) recordHistory(before editSnapshot) {
	a.undo = append(a.undo, before)
	if len(a.undo) > 100 {
		// Delete 清空淘汰項目的底層槽位，讓配方與大型修復資料可被回收。
		a.undo = slices.Delete(a.undo, 0, len(a.undo)-100)
	}
	a.redo = nil
	a.trimLiquifyHistory()
}
func recipeFields(r contract.Recipe) object {
	var p object
	_ = json.Unmarshal(r.Adjustment, &p)
	return p
}
func withFields(r contract.Recipe, fields object) contract.Recipe {
	r.Adjustment, _ = json.Marshal(fields)
	return r
}

// 裁切、轉正與位置屬於照片，不屬於沖洗參數。
func preserveCrop(next, current contract.Recipe) contract.Recipe {
	n, c := recipeFields(next), recipeFields(current)
	for _, k := range []string{"cropAspectRatio", "cropRotation", "cropScale", "cropWidth", "cropHeight", "cropHorizontalPosition", "cropVerticalPosition"} {
		if v, ok := c[k]; ok {
			n[k] = v
		}
	}
	return withFields(next, n)
}
func preserveGeometry(next, current contract.Recipe) contract.Recipe {
	next = preserveCrop(next, current)
	n := recipeFields(next)
	n["imageScoped"] = true
	next.RepairPatches = clone(current.RepairPatches)
	next.Liquify = current.Liquify
	return withFields(next, n)
}
func (a *App) sampleWhiteBalance(message object) error {
	a.mu.Lock()
	if a.source == "" || a.previewBusy() || message["photoGeneration"] != a.generation || message["style"] != a.selected || message["previewRevision"] != float64(a.revision) {
		a.mu.Unlock()
		return nil
	}
	custom, _ := message["customFilmID"].(string)
	if custom != a.selectedCustom {
		a.mu.Unlock()
		return nil
	}
	recipe := clone(a.recipes[a.selected])
	ui := clone(a.ui[a.selected])
	generation, revision := a.generation, a.revision
	job := a.job("", clone(recipe), true)
	for _, s := range a.catalog["styles"].([]any) {
		v := s.(object)
		if v["id"] == a.selected && v["isMonochrome"] == true {
			a.mu.Unlock()
			return errors.New("請使用彩色照片取樣白平衡。")
		}
	}
	a.mu.Unlock()
	var rgb []float64
	data, _ := json.Marshal(message["rgb"])
	if json.Unmarshal(data, &rgb) != nil || len(rgb) != 3 {
		return errors.New("白平衡取樣格式不符")
	}
	for _, v := range rgb {
		if v < 0 || v > 1 {
			return errors.New("白平衡取樣超出範圍")
		}
	}
	strength, _ := ui["intensity"].(float64)
	// 新版計算的白平衡不隨風格強度打折。
	effectsRevision, _ := ui["effectsRevision"].(float64)
	if effectsRevision >= 1 {
		strength = 100
	}
	if strength <= 0 {
		return errors.New("請先提高風格強度，再取樣白平衡。")
	}
	warmth, _ := ui["whiteBalanceWarmth"].(float64)
	tint, _ := ui["whiteBalanceTint"].(float64)
	// 引擎須以照片目前採用的計算版本求解，套用後才會剛好是中性灰。
	solve := func(rgb [3]float64, at whiteBalance) (whiteBalance, error) {
		var result whiteBalance
		data, err := a.services.Native(a.ctx, "whiteBalance", contract.WhiteBalanceRequest{Red: rgb[0], Green: rgb[1], Blue: rgb[2], Warmth: at.Warmth, Tint: at.Tint, Strength: strength / 100, EffectsRevision: &effectsRevision}, nil)
		if err == nil {
			err = json.Unmarshal(data, &result)
		}
		return result, err
	}
	result, err := solve([3]float64(rgb), whiteBalance{Warmth: warmth, Tint: tint})
	if err != nil {
		return err
	}
	current := func() bool {
		a.mu.Lock()
		defer a.mu.Unlock()
		return a.generation == generation && a.revision == revision && reflect.DeepEqual(recipe, a.recipes[a.selected])
	}
	// 求解時假設白平衡之後沒有其他處理；底片會再放大剩餘的偏色，以實際成品複查。
	x, hasX := message["x"].(float64)
	y, hasY := message["y"].(float64)
	if hasX && hasY && x >= 0 && x < 1 && y >= 0 && y < 1 {
		result = refineWhiteBalance(result, solve, func(at whiteBalance) ([3]float64, error) {
			if !current() {
				return [3]float64{}, context.Canceled
			}
			return a.renderedColor(job, at, x, y)
		})
	}
	if !current() {
		return nil
	}
	if err = a.update(object{"adjustments": []any{object{"key": "whiteBalanceWarmth", "value": result.Warmth}, object{"key": "whiteBalanceTint", "value": result.Tint}}, "photoGeneration": generation}); err != nil {
		return err
	}
	if err = a.persist(); err != nil {
		return err
	}
	a.preview()
	if result.Reached != nil && !*result.Reached {
		a.toast(errors.New("此處偏色較重，色溫與色偏已調到上限，仍無法完全變成中性灰。"))
	}
	return nil
}

type whiteBalance struct {
	Warmth, Tint float64
	Reached      *bool
}

// 最多複查三次，採用取樣處最接近中性灰的一組；任何一次失敗都沿用已有的結果。
func refineWhiteBalance(first whiteBalance, solve func([3]float64, whiteBalance) (whiteBalance, error), rendered func(whiteBalance) ([3]float64, error)) whiteBalance {
	best, next, lowest := first, first, math.Inf(1)
	for pass := 0; pass < 3; pass++ {
		rgb, err := rendered(next)
		if err != nil {
			break
		}
		low, high := min(rgb[0], rgb[1], rgb[2]), max(rgb[0], rgb[1], rgb[2])
		if high-low >= lowest {
			break
		}
		lowest, best = high-low, next
		// 三色相差不到一階，或已到調整上限而無法再改善。
		if lowest < 1.0/255 {
			break
		}
		if next, err = solve(rgb, next); err != nil || math.Abs(next.Warmth-best.Warmth)+math.Abs(next.Tint-best.Tint) < .5 {
			break
		}
	}
	if !math.IsInf(lowest, 1) {
		reached := lowest < 5.0/255 || (math.Abs(best.Warmth) < 100 && math.Abs(best.Tint) < 100)
		best.Reached = &reached
	}
	return best
}

// 以拖曳用的小尺寸預覽算出成品，讀取同一位置 5×5 像素的平均。
func (a *App) renderedColor(job contract.RenderJob, at whiteBalance, x, y float64) (rgb [3]float64, err error) {
	folder, err := os.MkdirTemp("", "filmdevelop-balance-")
	if err != nil {
		return rgb, err
	}
	defer os.RemoveAll(folder)
	fields := recipeFields(job.Recipe)
	fields["whiteBalanceWarmth"], fields["whiteBalanceTint"] = at.Warmth, at.Tint
	job.Recipe = withFields(job.Recipe, fields)
	policy := *job.Policy
	policy.FullResolution = false
	job.Policy = &policy
	job.PreviewMaxPixel, job.EditorImage = 1024, &editorImageOmit
	job.Output = contract.ImageOutput{Path: filepath.Join(folder, "output.png"), Format: "png", BitDepth: 8, ColorSpace: "sRGB", Quality: 1, TiffCompression: 1, MaxPixel: 1024}
	if _, err = a.services.Render(a.ctx, job, nil); err != nil {
		return rgb, err
	}
	file, err := os.Open(job.Output.Path)
	if err != nil {
		return rgb, err
	}
	defer file.Close()
	picture, err := png.Decode(file)
	if err != nil {
		return rgb, err
	}
	bounds := picture.Bounds()
	area := image.Rect(-2, -2, 3, 3).Add(bounds.Min).Add(image.Pt(int(x*float64(bounds.Dx())), int(y*float64(bounds.Dy())))).Intersect(bounds)
	for py := area.Min.Y; py < area.Max.Y; py++ {
		for px := area.Min.X; px < area.Max.X; px++ {
			r, g, b, _ := picture.At(px, py).RGBA()
			for i, v := range [3]uint32{r, g, b} {
				rgb[i] += float64(v) / 65535 / float64(area.Dx()*area.Dy())
			}
		}
	}
	return rgb, nil
}
func (a *App) colorCalibration(clear bool) error {
	var calibration any
	if !clear {
		path, err := wruntime.OpenFileDialog(a.ctx, wruntime.OpenDialogOptions{Title: a.localizer()("匯入線性色彩校準 JSON"), Filters: []wruntime.FileFilter{{DisplayName: "JSON", Pattern: "*.json"}}})
		if err != nil || path == "" {
			return err
		}
		data, err := readBounded(path, 65536)
		if err != nil {
			return err
		}
		if err = json.Unmarshal(data, &calibration); err != nil {
			return err
		}
	}
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.source == "" {
		return errors.New("請先選取照片")
	}
	recipe := a.recipes[a.selected]
	fields := recipeFields(recipe)
	if clear {
		delete(fields, "colorCalibration")
	} else {
		fields["colorCalibration"] = calibration
	}
	fields["imageScoped"] = true
	next, err := a.services.NormalizeRecipe(withFields(recipe, fields))
	if err != nil {
		return err
	}
	a.pushHistory()
	a.recipes[a.selected] = next
	return a.refreshUI()
}
func readBounded(path string, limit int64) ([]byte, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	info, err := f.Stat()
	if err != nil {
		return nil, err
	}
	if !info.Mode().IsRegular() || info.Size() > limit {
		return nil, errors.New("檔案格式或大小不符")
	}
	data, err := io.ReadAll(io.LimitReader(f, limit+1))
	if err != nil {
		return nil, err
	}
	if int64(len(data)) > limit {
		return nil, errors.New("檔案超過大小限制")
	}
	return data, nil
}
func (a *App) cancelHover(id string) {
	a.mu.Lock()
	if id != "" && id != a.hoverID {
		a.mu.Unlock()
		return
	}
	if a.hoverCancel != nil {
		a.hoverCancel()
		a.hoverCancel = nil
	}
	a.hoverID = ""
	a.mu.Unlock()
}
func (a *App) filmHover(message object) error {
	a.cancelHover("")
	a.mu.Lock()
	id, _ := message["requestID"].(string)
	style, _ := message["style"].(string)
	if a.source == "" || a.previewBusy() || a.saving || id == "" || len(id) > 80 || message["photoGeneration"] != a.generation || message["previewRevision"] != float64(a.revision) {
		a.mu.Unlock()
		return nil
	}
	recipe, ok := a.recipeForLook(style)
	if !ok {
		a.mu.Unlock()
		return errors.New("底片不存在")
	}
	recipe = preserveGeometry(recipe, a.recipes[a.selected])
	recipe.DetectSubject = false
	job := a.job("", recipe, true)
	if job.Policy.FullResolution {
		// 滑過底片只是暫時比較；原尺寸編輯時沿用拖曳預覽大小，不為每款底片重算整張原圖。
		job.Policy.FullResolution = false
		job.PreviewMaxPixel, job.Output.MaxPixel = 1024, 1024
	}
	generation, revision := a.generation, a.revision
	ctx, cancel := context.WithCancel(a.ctx)
	a.hoverCancel = cancel
	a.hoverID = id
	a.mu.Unlock()
	a.workers.Add(1)
	go func() {
		defer a.workers.Done()
		defer cancel()
		dir, err := os.MkdirTemp("", "filmdevelop-hover-")
		if err != nil {
			return
		}
		defer os.RemoveAll(dir)
		job.Output.Path = filepath.Join(dir, "hover.png")
		result, err := a.services.Render(ctx, job, nil)
		if err != nil {
			return
		}
		image, err := previewData(job.Output.Path)
		if err != nil {
			return
		}
		var size object
		_ = json.Unmarshal(result, &size)
		a.mu.Lock()
		valid := ctx.Err() == nil && a.hoverID == id && a.generation == generation && a.revision == revision
		a.mu.Unlock()
		if valid {
			a.reply("handleFilmHoverPreview", object{"requestID": id, "style": style, "photoGeneration": generation, "previewRevision": revision, "image": image, "width": size["width"], "height": size["height"]})
		}
	}()
	return nil
}
func (a *App) reply(function string, payload any) {
	if a.emit != nil {
		a.emit(function, payload)
		return
	}
	wruntime.EventsEmit(a.ctx, "filmdevelop:reply", object{"function": function, "payload": payload})
}
