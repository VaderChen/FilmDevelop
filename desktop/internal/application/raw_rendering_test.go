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

func TestRAWRenderingKeepsExistingEdits(t *testing.T) {
	edited := map[string]contract.Recipe{"filmPortra400": {}}
	for _, item := range []struct {
		name, path string
		doc        *storage.Document
		want       int
	}{
		{"新照片", "a.nef", &storage.Document{Fresh: true, Selected: "original"}, currentRAWRendering},
		{"開過但沒有編輯", "a.nef", &storage.Document{Selected: "original"}, currentRAWRendering},
		{"升級前已編輯", "a.nef", &storage.Document{Selected: "filmPortra400", Recipes: edited}, 0},
		{"升級前選用預設底片", "a.CR3", &storage.Document{Selected: "filmPortra400"}, 0},
		{"升級後已編輯", "a.nef", &storage.Document{Selected: "filmPortra400", Recipes: edited, RAWRendering: 1}, 1},
		{"目前版本已編輯", "a.nef", &storage.Document{Selected: "filmPortra400", Recipes: edited, RAWRendering: 2}, 2},
		{"較新版本寫入的紀錄", "a.nef", &storage.Document{Selected: "filmPortra400", Recipes: edited, RAWRendering: 9}, currentRAWRendering},
		{"一般照片", "a.jpg", &storage.Document{Selected: "filmPortra400", Recipes: edited}, currentRAWRendering},
	} {
		if got := rawRenderingFor(item.path, item.doc); got != item.want {
			t.Errorf("%s：版本 %d，應為 %d", item.name, got, item.want)
		}
	}
	if recordedRAWRendering("a.jpg", 1) != 0 || recordedRAWRendering("a.ARW", 1) != 1 {
		t.Error("只有 RAW 照片需要記錄顯影版本")
	}
}

// 開圖、批次匯出、貼上與重設都必須帶入照片自己的版本。
func TestRAWRenderingTravelsWithPhoto(t *testing.T) {
	a, directory := testApp(t), t.TempDir()
	var mu sync.Mutex
	seen := map[string]int{}
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return []byte("x"), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			mu.Lock()
			seen[filepath.Base(job.Input.Path)] = *job.Input.RawRendering
			mu.Unlock()
			return json.RawMessage(`{"sourceWidth":4,"sourceHeight":3}`), os.WriteFile(job.Output.Path, []byte("x"), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	write := func(name string) (string, string) {
		path := filepath.Join(directory, name)
		if err := os.WriteFile(path, []byte(name), 0600); err != nil {
			t.Fatal(err)
		}
		fingerprint, err := storage.Fingerprint(context.Background(), path)
		if err != nil {
			t.Fatal(err)
		}
		return path, storage.PhotoKey(path, fingerprint)
	}
	record := func(key string) int {
		doc, err := a.store.Load(key)
		if err != nil || doc == nil {
			t.Fatal("找不到照片紀錄", err)
		}
		return doc.RAWRendering
	}
	old, oldKey := write("old.nef")
	recipe := a.defaults["filmPortra400"]
	if err := a.store.Save(oldKey, storage.Document{Version: 1, Selected: "filmPortra400", Recipes: map[string]contract.Recipe{"filmPortra400": recipe}}); err != nil {
		t.Fatal(err)
	}
	fresh, freshKey := write("new.nef")
	for _, item := range []struct {
		path, key string
		want      int
	}{{old, oldKey, 0}, {fresh, freshKey, currentRAWRendering}} {
		if err := a.OpenImage(item.path); err != nil {
			t.Fatal(err)
		}
		a.workers.Wait()
		if got := seen[filepath.Base(item.path)]; got != item.want || record(item.key) != item.want {
			t.Fatal("開圖的顯影版本不符", item.path, got, record(item.key))
		}
	}
	out := t.TempDir()
	if err := a.batchPhotos([]string{old, fresh}, "export", out); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if seen["old.nef"] != 0 || seen["new.nef"] != currentRAWRendering {
		t.Fatal("批次匯出混用了顯影版本", seen)
	}
	for _, step := range []struct {
		operation string
		path      string
	}{{"copy", old}, {"apply", fresh}} {
		if err := a.batchPhotos([]string{step.path}, step.operation, ""); err != nil {
			t.Fatal(err)
		}
		a.workers.Wait()
	}
	if record(freshKey) != 0 {
		t.Fatal("貼上舊照片的外觀應沿用其顯影版本")
	}
	if err := a.batchPhotos([]string{old}, "reset", ""); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if record(oldKey) != currentRAWRendering {
		t.Fatal("重設後應使用最新顯影版本")
	}
}
