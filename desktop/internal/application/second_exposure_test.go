package application

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"sync"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/host"
	"github.com/VaderChen/FilmDevelop/internal/storage"
)

// 第二張照片跟著照片走：切換底片、復原、重新開啟、批次匯出都保留，貼上外觀不覆蓋。
func TestSecondExposureBelongsToPhoto(t *testing.T) {
	a := testApp(t)
	directory, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	var mu sync.Mutex
	seen := map[string]*contract.SecondExposure{}
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return []byte("x"), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			mu.Lock()
			seen[filepath.Base(job.Input.Path)] = job.Input.SecondExposure
			mu.Unlock()
			return json.RawMessage(`{"sourceWidth":4,"sourceHeight":3,"secondWidth":8,"secondHeight":5}`), os.WriteFile(job.Output.Path, []byte("x"), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	write := func(name string) string {
		path := filepath.Join(directory, name)
		if err := os.WriteFile(path, []byte(name), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	last := func(path string) *contract.SecondExposure {
		mu.Lock()
		defer mu.Unlock()
		return seen[filepath.Base(path)]
	}
	record := func(path string) *storage.Document {
		_, doc, err := a.photoDocument(context.Background(), path)
		if err != nil {
			t.Fatal(err)
		}
		return doc
	}
	main, other, second := write("main.jpg"), write("other.jpg"), write("second.jpg")
	if err := a.OpenImage(main); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	set := func(key string, value any) error {
		return a.update(object{"adjustments": []any{object{"key": key, "value": value, "style": a.selected}}})
	}
	if last(main) != nil || set("secondShare", float64(40)) == nil {
		t.Fatal("尚未選擇時不應有第二張")
	}
	if err := a.setSecondExposurePath(main, second); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if got := last(main); got == nil || *got != (contract.SecondExposure{Path: second, Share: 50, Scale: 100}) {
		t.Fatal("預設值不符", got)
	}
	for _, change := range []struct {
		key   string
		value any
	}{{"secondShare", float64(400)}, {"secondScale", float64(150)}, {"secondX", float64(-30)}, {"secondY", float64(20)}, {"secondMirror", true}} {
		if err := set(change.key, change.value); err != nil {
			t.Fatal(change.key, err)
		}
	}
	want := contract.SecondExposure{Path: second, Share: 95, Scale: 150, X: -30, Y: 20, Mirror: true}
	if *a.secondExposure != want {
		t.Fatal("調整結果不符", *a.secondExposure)
	}
	if set("secondShare", "x") == nil || set("secondMirror", float64(1)) == nil || *a.secondExposure != want {
		t.Fatal("格式不符的值不應寫入")
	}
	// 一次拖曳只留一筆復原。
	depth := len(a.undo)
	a.beginAdjustment(object{"interactionID": "drag", "photoGeneration": a.generation, "style": a.selected})
	for _, value := range []float64{60, 61, 62} {
		if err := a.update(object{"interactionID": "drag", "key": "secondShare", "value": value, "style": a.selected, "photoGeneration": a.generation}); err != nil {
			t.Fatal(err)
		}
	}
	if len(a.undo) != depth+1 || a.secondExposure.Share != 62 {
		t.Fatal("拖曳應合併為一筆復原", len(a.undo)-depth, a.secondExposure.Share)
	}
	a.cancelAdjustmentPreview()
	if err := a.handle(object{"action": "undoEdit"}); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if *a.secondExposure != want || *last(main) != want {
		t.Fatal("復原後不符", *a.secondExposure)
	}
	if err := a.selectStyle("filmPortra400"); err != nil {
		t.Fatal(err)
	}
	if a.secondExposure == nil || *a.secondExposure != want {
		t.Fatal("切換底片應保留第二張")
	}
	payload := a.secondExposureAdjustments(a.ui)[a.selected]
	if payload["secondShare"] != want.Share || payload["secondMirror"] != true {
		t.Fatal("介面數值不符", payload["secondShare"])
	}
	if _, leaked := a.ui[a.selected]["secondShare"]; leaked {
		t.Fatal("第二張的數值不應混入配方投影")
	}
	if err := a.persist(); err != nil {
		t.Fatal(err)
	}
	// 換片保留設定；移除可以復原。
	third := write("third.jpg")
	if err := a.setSecondExposurePath(main, third); err != nil || a.secondExposure.Path != third || a.secondExposure.Share != want.Share {
		t.Fatal("換片應保留設定", err)
	}
	if err := a.setSecondExposurePath(main, ""); err != nil || a.secondExposure != nil {
		t.Fatal("移除失敗", err)
	}
	a.workers.Wait()
	for range 2 {
		if err := a.handle(object{"action": "undoEdit"}); err != nil {
			t.Fatal(err)
		}
		a.workers.Wait()
	}
	if err := a.persist(); err != nil {
		t.Fatal(err)
	}
	if doc := record(main); doc.SecondExposure == nil || *doc.SecondExposure != want {
		t.Fatal("紀錄不符", doc.SecondExposure)
	}
	if err := a.OpenImage(other); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if a.secondExposure != nil || last(other) != nil {
		t.Fatal("其他照片不應帶有第二張")
	}
	if err := a.batchPhotos([]string{main, other}, "export", t.TempDir()); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if last(other) != nil || last(main) == nil || *last(main) != want {
		t.Fatal("批次匯出應使用各張照片自己的設定")
	}
	batch := func(path, operation string) {
		if err := a.batchPhotos([]string{path}, operation, ""); err != nil {
			t.Fatal(err)
		}
		a.workers.Wait()
	}
	batch(main, "copy")
	batch(other, "apply")
	if record(other).SecondExposure != nil {
		t.Fatal("貼上外觀不應帶走第二張")
	}
	batch(other, "copy")
	batch(main, "apply")
	if got := record(main).SecondExposure; got == nil || *got != want {
		t.Fatal("貼上外觀不應移除第二張", got)
	}
	batch(main, "reset")
	if record(main).SecondExposure != nil {
		t.Fatal("重設應移除第二張")
	}
}

func TestSecondExposureFileAndPreviewKey(t *testing.T) {
	a, directory := testApp(t), t.TempDir()
	main, second := filepath.Join(directory, "main.jpg"), filepath.Join(directory, "second.jpg")
	for _, path := range []string{main, second} {
		if err := os.WriteFile(path, []byte(path), 0600); err != nil {
			t.Fatal(err)
		}
	}
	// 整個資料夾搬到別處後，以主照片旁邊的同名檔案為準。
	if path, found := secondExposureFile(newSecondExposure("/gone/second.jpg"), main); !found || path != second {
		t.Fatal("應在主照片旁邊找到", path, found)
	}
	if path, found := secondExposureFile(newSecondExposure("/gone/none.jpg"), main); found || path != "/gone/none.jpg" {
		t.Fatal("找不到時應保留原路徑", path, found)
	}
	job := contract.RenderJob{Input: contract.ImageInput{Path: main}}
	key := func() string {
		value, err := previewResultKey(a.ctx, job)
		if err != nil {
			t.Fatal(err)
		}
		return value
	}
	single := key()
	job.Input.SecondExposure = newSecondExposure(second)
	double := key()
	if err := os.WriteFile(second, []byte("changed content"), 0600); err != nil {
		t.Fatal(err)
	}
	if changed := key(); single == double || double == changed {
		t.Fatal("第二張的內容應納入預覽識別")
	}
	job.Input.SecondExposure.Path = filepath.Join(directory, "none.jpg")
	if _, err := previewResultKey(a.ctx, job); err == nil {
		t.Fatal("找不到第二張時不應使用快取")
	}
}

func TestSecondExposureAutomation(t *testing.T) {
	a := testApp(t)
	directory, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return []byte("x"), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			return json.RawMessage(`{"sourceWidth":4,"sourceHeight":3}`), os.WriteFile(job.Output.Path, []byte("x"), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	main, second := filepath.Join(directory, "main.jpg"), filepath.Join(directory, "second.jpg")
	for _, path := range []string{main, second} {
		if err := os.WriteFile(path, []byte(path), 0600); err != nil {
			t.Fatal(err)
		}
	}
	call := func(args object) error {
		defer a.workers.Wait()
		return a.mcpSecondExposure(args, stringValue(args, "path"))
	}
	if call(object{"path": second}) == nil {
		t.Fatal("尚未開啟照片時應回報")
	}
	if err := a.OpenImage(main); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if call(object{"share": float64(30)}) == nil {
		t.Fatal("沒有第二張時應回報")
	}
	if err := call(object{"path": second, "share": float64(30), "mirror": true}); err != nil {
		t.Fatal(err)
	}
	if got := a.secondExposure; got == nil || *got != (contract.SecondExposure{Path: second, Share: 30, Scale: 100, Mirror: true}) {
		t.Fatal("設定不符", got)
	}
	if a.mcpState()["doubleExposure"] == nil {
		t.Fatal("狀態應列出第二張")
	}
	if err := call(object{"remove": true}); err != nil || a.secondExposure != nil {
		t.Fatal("移除失敗", err)
	}
	a.workers.Wait()
}
