package application

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"reflect"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/host"
	"github.com/VaderChen/FilmDevelop/internal/photos"
	"github.com/VaderChen/FilmDevelop/internal/storage"
)

// 舊照片停在當時的計算；選「更新計算」後只換版本，其他數值不變，並且可以復原。
func TestUpdateCalculation(t *testing.T) {
	a, directory := testApp(t), t.TempDir()
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return []byte("x"), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			return json.RawMessage(`{"sourceWidth":4,"sourceHeight":3}`), os.WriteFile(job.Output.Path, []byte("x"), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	latest := a.currentEffectsRevision()
	if latest < 4 {
		t.Fatal("預設風格沒有使用最新的效果計算", latest)
	}
	edited := func(revision float64) contract.Recipe {
		fields := recipeFields(a.defaults["filmGold200"])
		fields["filmEffects"].(object)["effects_revision"] = revision
		fields["exposure"], fields["contrast"] = float64(12), float64(-7)
		return withFields(a.defaults["filmGold200"], fields)
	}
	save := func(name string, doc storage.Document) (string, string) {
		path := filepath.Join(directory, name)
		if err := os.WriteFile(path, []byte(name), 0600); err != nil {
			t.Fatal(err)
		}
		fingerprint, err := storage.Fingerprint(context.Background(), path)
		if err != nil {
			t.Fatal(err)
		}
		key := storage.PhotoKey(path, fingerprint)
		if err := a.store.Save(key, doc); err != nil {
			t.Fatal(err)
		}
		return path, key
	}
	document := func(rendering int) storage.Document {
		return storage.Document{Version: 1, Selected: "filmGold200", RAWRendering: rendering, Recipes: map[string]contract.Recipe{"filmGold200": edited(3)}}
	}
	first, firstKey := save("first.nef", document(2))
	second, secondKey := save("second.nef", document(2))
	plain, plainKey := save("plain.jpg", document(0))
	scanned, err := photos.Scan(context.Background(), directory)
	if err != nil {
		t.Fatal(err)
	}
	a.installDirectory(scanned)
	if err := a.OpenImage(first); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	state := func() (float64, int, bool) {
		a.mu.Lock()
		defer a.mu.Unlock()
		return effectsRevisionOf(recipeFields(a.recipes["filmGold200"])), a.rawRendering, a.calculationOutdated()
	}
	if revision, rendering, outdated := state(); revision != 3 || rendering != 2 || !outdated {
		t.Fatal("開啟舊照片時改變了計算", revision, rendering, outdated)
	}
	before := recipeFields(a.recipes["filmGold200"])
	if err := a.handle(object{"action": "updateCalculation"}); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if revision, rendering, outdated := state(); revision != latest || rendering != currentRAWRendering || outdated {
		t.Fatal("沒有更新計算", revision, rendering, outdated)
	}
	after := recipeFields(a.recipes["filmGold200"])
	after["filmEffects"].(object)["effects_revision"] = float64(3)
	if !reflect.DeepEqual(before, after) {
		t.Fatal("更新計算改變了其他數值")
	}
	if err := a.handle(object{"action": "undoEdit"}); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if revision, rendering, outdated := state(); revision != 3 || rendering != 2 || !outdated {
		t.Fatal("復原後沒有回到原本的計算", revision, rendering, outdated)
	}
	// 多選：每張照片各自更新；一般照片不記錄 RAW 版本。
	a.mu.Lock()
	a.installDirectory(scanned)
	ids := []any{}
	for id, entry := range a.directory.ByID {
		if name := filepath.Base(entry.Path); name == filepath.Base(first) || name == filepath.Base(second) || name == filepath.Base(plain) {
			ids = append(ids, id)
		}
	}
	a.mu.Unlock()
	if len(ids) != 3 {
		t.Fatal("測試目錄的照片數量不符", len(ids))
	}
	if err := a.handle(object{"action": "updateCalculation", "ids": ids}); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if err := a.persist(); err != nil {
		t.Fatal(err)
	}
	for _, item := range []struct {
		key  string
		want int
	}{{firstKey, currentRAWRendering}, {secondKey, currentRAWRendering}, {plainKey, 0}} {
		doc, err := a.store.Load(item.key)
		if err != nil || doc == nil {
			t.Fatal("找不到照片紀錄", err)
		}
		fields := recipeFields(doc.Recipes["filmGold200"])
		if doc.RAWRendering != item.want || effectsRevisionOf(fields) != latest || fields["exposure"] != float64(12) || fields["contrast"] != float64(-7) {
			t.Fatal("批次更新的紀錄不符", doc.RAWRendering, effectsRevisionOf(fields), fields["exposure"], fields["contrast"])
		}
	}
}
