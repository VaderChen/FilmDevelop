package exifmeta

import (
	"bytes"
	"strings"
	"time"
)

// CaptureDate 傳回拍攝日期（yyyy-MM-dd）。只採用拍攝時間，不以修改或掃描時間代替；相機未設定時鐘的全零日期視為沒有。
func (m Metadata) CaptureDate() (string, bool) {
	e, ok := m.photo[36867]
	if !ok {
		return "", false
	}
	text := strings.TrimSpace(string(bytes.Trim(e.data, "\x00")))
	if len(text) < 10 {
		return "", false
	}
	day, err := time.Parse("2006:01:02", text[:10])
	if err != nil {
		// 少數軟體以連字號寫入日期。
		if day, err = time.Parse("2006-01-02", text[:10]); err != nil {
			return "", false
		}
	}
	return day.Format("2006-01-02"), day.Year() > 1
}
