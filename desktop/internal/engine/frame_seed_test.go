package engine

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestFrameSeedFollowsPhoto(t *testing.T) {
	c, folder := helper("ok"), t.TempDir()
	recipe := func(fields string) contract.Recipe {
		return contract.Recipe{Adjustment: json.RawMessage(`{"filmEffects":{` + fields + `}}`)}
	}
	photo := func(name string, header, image []byte) string {
		path := filepath.Join(folder, name)
		if err := os.WriteFile(path, append(bytes.Clone(header), image...), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	seed := func(path string) int {
		t.Helper()
		value := c.frameSeed(path, recipe(`"frame_variation":1`))
		if value == nil || *value < 1 || *value > 0xffffffff {
			t.Fatal("沒有照片編號", value)
		}
		return *value
	}
	first, second := bytes.Repeat([]byte("甲"), frameSeedBytes), bytes.Repeat([]byte("乙"), frameSeedBytes)
	path := photo("一.nef", []byte("拍攝資料"), first)
	original := seed(path)
	if again := seed(path); again != original {
		t.Fatal("同一張照片的編號改變", original, again)
	}
	if other := seed(photo("二.nef", []byte("拍攝資料"), second)); other == original {
		t.Fatal("不同照片得到相同編號")
	}
	// 改名、搬移或改寫前段的拍攝資料後，仍是同一張照片。
	if moved := seed(photo("三.nef", []byte("改過的拍攝資料與評分"), first)); moved != original {
		t.Fatal("改寫拍攝資料後編號改變", original, moved)
	}
	// 同一路徑換成另一張照片時，不能沿用前一張的編號。
	seed(path)
	photo("一.nef", []byte("拍攝資料"), second)
	later := time.Now().Add(time.Minute)
	if err := os.Chtimes(path, later, later); err != nil {
		t.Fatal(err)
	}
	if replaced := seed(path); replaced == original {
		t.Fatal("換了照片仍沿用舊編號")
	}
	if small := seed(photo("小.jpg", nil, []byte("x"))); small < 1 {
		t.Fatal("小檔案沒有編號")
	}
	for name, fields := range map[string]string{"舊照片": `"grain_size":1`, "關閉": `"frame_variation":0`} {
		if value := c.frameSeed(path, recipe(fields)); value != nil {
			t.Fatal(name, "不應帶入編號", *value)
		}
	}
	if value := c.frameSeed(filepath.Join(folder, "不存在.jpg"), recipe(`"frame_variation":1`)); value != nil {
		t.Fatal("讀不到的檔案不應有編號")
	}
}
