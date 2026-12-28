package storage

import (
	"context"
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestKnownFingerprintFollowsFileContent(t *testing.T) {
	settle := stampSettle
	t.Cleanup(func() { stampSettle = settle })
	path := filepath.Join(t.TempDir(), "photo.raw")
	if err := os.WriteFile(path, []byte("first content"), 0o600); err != nil {
		t.Fatal(err)
	}
	// 剛寫入的檔案不採信，避免同一時間刻度內再次變更。
	first, err := PreviewFingerprint(context.Background(), path)
	if err != nil {
		t.Fatal(err)
	}
	if _, ok := KnownFingerprint(path); ok {
		t.Fatal("剛寫入的檔案不應採信")
	}
	stampSettle = 0
	if _, err = Fingerprint(context.Background(), path); err != nil {
		t.Fatal(err)
	}
	known, ok := KnownFingerprint(path)
	if !ok {
		t.Skip("此檔案系統不提供可靠的變更時間，一律重新讀取")
	}
	if known != first {
		t.Fatalf("沿用的雜湊不符：%s、%s", known, first)
	}
	// 內容改變但大小與修改時間都還原，仍須由變更時間察覺。
	info, err := os.Stat(path)
	if err != nil {
		t.Fatal(err)
	}
	time.Sleep(10 * time.Millisecond)
	if err = os.WriteFile(path, []byte("other content"), 0o600); err != nil {
		t.Fatal(err)
	}
	if err = os.Chtimes(path, info.ModTime(), info.ModTime()); err != nil {
		t.Fatal(err)
	}
	if _, ok = KnownFingerprint(path); ok {
		t.Fatal("內容改變後不應沿用舊雜湊")
	}
	changed, err := PreviewFingerprint(context.Background(), path)
	if err != nil {
		t.Fatal(err)
	}
	if changed == first {
		t.Fatal("內容改變後雜湊必須不同")
	}
	// 以同名檔案取代也必須重算。
	other := path + ".new"
	if err = os.WriteFile(other, []byte("third content"), 0o600); err != nil {
		t.Fatal(err)
	}
	if err = os.Rename(other, path); err != nil {
		t.Fatal(err)
	}
	if hash, known := KnownFingerprint(path); known && hash == changed {
		t.Fatal("檔案被取代後不應沿用舊雜湊")
	}
}
