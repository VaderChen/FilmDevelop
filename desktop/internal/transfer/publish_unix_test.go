//go:build darwin || linux

package transfer

import (
	"os"
	"path/filepath"
	"testing"
)

// exFAT 等檔案系統沒有不可覆寫的改名；備援方式仍不得取代已有的目錄。
func TestPublishOverEmptyNeverReplacesExisting(t *testing.T) {
	root := t.TempDir()
	stage := func() string {
		path := filepath.Join(root, "stage")
		if err := os.MkdirAll(path, 0700); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(filepath.Join(path, "模型.gguf"), []byte("新"), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	target := filepath.Join(root, "模型")
	if err := publishOverEmpty(stage(), target); err != nil {
		t.Fatal(err)
	}
	if data, err := os.ReadFile(filepath.Join(target, "模型.gguf")); err != nil || string(data) != "新" {
		t.Fatal("發布遺失內容", err)
	}
	if err := os.WriteFile(filepath.Join(target, "使用者.txt"), []byte("保留"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := publishOverEmpty(stage(), target); !os.IsExist(err) {
		t.Fatal("不得取代已有目錄", err)
	}
	if _, err := os.Stat(filepath.Join(target, "使用者.txt")); err != nil {
		t.Fatal(err)
	}
}
