package application

import (
	"errors"
	"math"
	"os"
	"path/filepath"
	"reflect"
	"strings"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/photos"
	wruntime "github.com/wailsapp/wails/v2/pkg/runtime"
)

// 重複曝光的第二張照片屬於照片內容，和裁切、修復一樣不隨底片切換，也不寫進可分享的配方。
// 介面把它的數值當成一般調整欄位傳送，在這裡分流。
var secondExposureRanges = map[string][3]float64{
	"secondShare": {5, 95, 50}, "secondScale": {100, 200, 100}, "secondX": {-100, 100, 0}, "secondY": {-100, 100, 0},
}

func isSecondExposureKey(key string) bool {
	_, ok := secondExposureRanges[key]
	return ok || key == "secondMirror"
}

func newSecondExposure(path string) *contract.SecondExposure {
	value := &contract.SecondExposure{Path: path}
	for key, limits := range secondExposureRanges {
		_ = setSecondExposure(value, key, limits[2])
	}
	return value
}

func setSecondExposure(value *contract.SecondExposure, key string, raw any) error {
	if key == "secondMirror" {
		mirror, ok := raw.(bool)
		if !ok {
			return errors.New("重複曝光的設定格式不符")
		}
		value.Mirror = mirror
		return nil
	}
	limits, known := secondExposureRanges[key]
	number, ok := raw.(float64)
	if !known || !ok || math.IsNaN(number) || math.IsInf(number, 0) {
		return errors.New("重複曝光的設定格式不符")
	}
	number = min(max(number, limits[0]), limits[1])
	switch key {
	case "secondShare":
		value.Share = number
	case "secondScale":
		value.Scale = number
	case "secondX":
		value.X = number
	case "secondY":
		value.Y = number
	}
	return nil
}

// secondExposureFile 找出第二張照片目前的位置；整個資料夾搬移後，改在主照片旁邊尋找同名檔案。
func secondExposureFile(value *contract.SecondExposure, source string) (string, bool) {
	regular := func(path string) bool {
		info, err := os.Stat(path)
		return err == nil && info.Mode().IsRegular()
	}
	if regular(value.Path) {
		return value.Path, true
	}
	if sibling := filepath.Join(filepath.Dir(source), filepath.Base(value.Path)); regular(sibling) {
		return sibling, true
	}
	return value.Path, false
}

// secondExposureInput 供算圖工作使用；檔案不見時仍交給引擎端回報，不悄悄略過第二張。
func secondExposureInput(value *contract.SecondExposure, source string) *contract.SecondExposure {
	if value == nil {
		return nil
	}
	result := *value
	result.Path, _ = secondExposureFile(value, source)
	return &result
}

// splitSecondExposure 把第二張照片的欄位從一般調整取出，其餘原樣傳回。
func splitSecondExposure(changes []any) (rest []any, second []object) {
	for _, raw := range changes {
		if change, ok := raw.(object); ok && isSecondExposureKey(stringValue(change, "key")) {
			second = append(second, change)
			continue
		}
		rest = append(rest, raw)
	}
	return rest, second
}

// 呼叫端持有 App.mu。
func (a *App) editedSecondExposure(changes []object) (*contract.SecondExposure, error) {
	if len(changes) == 0 {
		return a.secondExposure, nil
	}
	if a.secondExposure == nil {
		return nil, errors.New("請先選擇第二張照片")
	}
	next := *a.secondExposure
	for _, change := range changes {
		if err := setSecondExposure(&next, stringValue(change, "key"), change["value"]); err != nil {
			return nil, err
		}
	}
	return &next, nil
}

func withSecondExposure(current object, value *contract.SecondExposure) object {
	fields := make(object, len(current)+5)
	for key, field := range current {
		fields[key] = field
	}
	fields["secondShare"], fields["secondScale"], fields["secondX"], fields["secondY"], fields["secondMirror"] = value.Share, value.Scale, value.X, value.Y, value.Mirror
	return fields
}

// 呼叫端持有 App.mu。滑桿沿用一般調整的顯示、拖曳與還原，因此數值併入目前底片的投影；不寫回 a.ui。
func (a *App) secondExposureAdjustments(values map[string]object) map[string]object {
	value := a.secondExposure
	if value == nil {
		value = newSecondExposure("")
	}
	current, ok := values[a.selected]
	if !ok {
		return values
	}
	next := make(map[string]object, len(values))
	for id, fields := range values {
		next[id] = fields
	}
	next[a.selected] = withSecondExposure(current, value)
	return next
}

// 呼叫端持有 App.mu。
func (a *App) secondExposurePayload() any {
	if a.secondExposure == nil {
		return nil
	}
	_, found := secondExposureFile(a.secondExposure, a.source)
	return object{"name": filepath.Base(a.secondExposure.Path), "missing": !found, "width": a.renderInfo["secondWidth"], "height": a.renderInfo["secondHeight"]}
}

func (a *App) chooseSecondExposure() error {
	a.mu.Lock()
	source, directory := a.source, filepath.Dir(a.source)
	if a.secondExposure != nil {
		if path, found := secondExposureFile(a.secondExposure, source); found {
			directory = filepath.Dir(path)
		}
	}
	a.mu.Unlock()
	if source == "" {
		return errors.New("請先選取照片")
	}
	path, err := wruntime.OpenFileDialog(a.ctx, wruntime.OpenDialogOptions{Title: a.localizer()("選取第二張照片"), DefaultDirectory: directory,
		Filters: []wruntime.FileFilter{{DisplayName: a.localizer()("影像"), Pattern: photos.FileDialogPattern()}}})
	if err != nil || path == "" {
		return err
	}
	return a.setSecondExposurePath(source, path)
}

// setSecondExposurePath 換片時保留已調好的比例與位置；path 為空代表移除。
func (a *App) setSecondExposurePath(source, path string) error {
	if path != "" {
		info, err := os.Stat(path)
		if err != nil {
			return err
		}
		if !info.Mode().IsRegular() {
			return errors.New("請選擇一般影像檔案")
		}
	}
	a.mu.Lock()
	if a.source == "" || a.source != source {
		a.mu.Unlock()
		return errors.New("照片已切換，操作已取消")
	}
	var next *contract.SecondExposure
	if path != "" {
		next = newSecondExposure(path)
		if a.secondExposure != nil {
			*next = *a.secondExposure
			next.Path = path
		}
	}
	if reflect.DeepEqual(next, a.secondExposure) {
		a.mu.Unlock()
		return nil
	}
	a.pushHistory()
	a.historyGroup = ""
	a.invalidatePreview()
	a.secondExposure = next
	a.editVersion++
	a.mu.Unlock()
	if err := a.persist(); err != nil {
		return err
	}
	a.preview()
	return nil
}

func (a *App) mcpSecondExposure(args object, path string) error {
	a.mu.Lock()
	source, generation := a.source, a.generation
	a.mu.Unlock()
	if source == "" {
		return errors.New("請先選取照片")
	}
	if args["remove"] == true {
		return a.setSecondExposurePath(source, "")
	}
	if path != "" {
		if err := a.setSecondExposurePath(source, path); err != nil {
			return err
		}
	}
	changes := []any{}
	for _, name := range []string{"share", "scale", "x", "y", "mirror"} {
		if value, ok := args[name]; ok {
			changes = append(changes, object{"key": "second" + strings.ToUpper(name[:1]) + name[1:], "value": value})
		}
	}
	if len(changes) == 0 {
		return nil
	}
	if err := a.update(object{"adjustments": changes, "photoGeneration": generation}); err != nil {
		return err
	}
	a.preview()
	return nil
}
