package storage

import (
	"context"
	"os"
	"sync"
	"time"
)

// 檔案系統時間的精度與寫回延遲都可能讓剛寫入的檔案在同一刻度內再次變更；靜置夠久才採信。
var stampSettle = 2 * time.Second

type knownFingerprint struct {
	stamp fileStamp
	hash  string
}

// 只供預覽使用：同一張照片在編輯期間會反覆確認內容，不必每次讀完整個 RAW。
// 移轉、封存與匯入的完整性檢查仍使用 Fingerprint 實際讀取。
var fingerprints = struct {
	sync.Mutex
	entries []knownFingerprint
}{}

const knownFingerprintLimit = 8

// KnownFingerprint 傳回先前算過的內容雜湊；檔案有任何寫入、取代或屬性變更，或檔案系統不可靠時為 false。
func KnownFingerprint(path string) (string, bool) {
	info, err := os.Stat(path)
	if err != nil {
		return "", false
	}
	stamp, ok := stampOf(path, info)
	if !ok {
		return "", false
	}
	fingerprints.Lock()
	defer fingerprints.Unlock()
	for _, entry := range fingerprints.entries {
		if entry.stamp == stamp {
			return entry.hash, true
		}
	}
	return "", false
}

// RememberFingerprint 記住剛讀完的內容。info 須在讀取前由同一個開啟的檔案取得，started 為讀取開始的時間。
func RememberFingerprint(path string, info os.FileInfo, started time.Time, hash string) {
	stamp, ok := stampOf(path, info)
	if !ok || started.Sub(stamp.changed()) < stampSettle {
		return
	}
	fingerprints.Lock()
	defer fingerprints.Unlock()
	for i, entry := range fingerprints.entries {
		if entry.stamp == stamp {
			fingerprints.entries = append(fingerprints.entries[:i], fingerprints.entries[i+1:]...)
			break
		}
	}
	if len(fingerprints.entries) >= knownFingerprintLimit {
		fingerprints.entries = fingerprints.entries[1:]
	}
	fingerprints.entries = append(fingerprints.entries, knownFingerprint{stamp, hash})
}

// PreviewFingerprint 與 Fingerprint 相同，但檔案未變時沿用已知結果。
func PreviewFingerprint(ctx context.Context, path string) (string, error) {
	if hash, ok := KnownFingerprint(path); ok {
		return hash, nil
	}
	return Fingerprint(ctx, path)
}
