//go:build !darwin

package storage

import (
	"os"
	"time"
)

// 其他平台尚無已驗證的變更時間來源，每次都讀取完整內容。
type fileStamp struct{}

func (fileStamp) changed() time.Time                { return time.Time{} }
func stampOf(string, os.FileInfo) (fileStamp, bool) { return fileStamp{}, false }
