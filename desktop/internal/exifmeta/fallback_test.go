package exifmeta

import (
	"strings"
	"testing"
)

func TestFallbackFillsOnlyMissingCaptureFields(t *testing.T) {
	m := empty()
	for _, tag := range []uint16{271, 272} {
		m.root[tag] = entry{tag: tag, kind: 2, count: 2, data: []byte("A\x00")}
	}
	for _, tag := range []uint16{33434, 33437, 34855, 36867, 37386, 42036} {
		m.photo[tag] = entry{tag: tag, kind: 2, count: 2, data: []byte("B\x00")}
	}
	if m.NeedsFallback() {
		t.Fatal("欄位齊全時不需要備援")
	}
	delete(m.photo, 42036)
	delete(m.photo, 34855)
	if !m.NeedsFallback() {
		t.Fatal("缺少鏡頭與 ISO 時沒有啟用備援")
	}
	m.FillProperties(map[string]any{"{Exif}": map[string]any{"FNumber": 2.0, "ISOSpeedRatings": []any{200.0}, "FocalLength": 50.0},
		"{ExifAux}": map[string]any{"LensModel": "LUMIX S 20-60/F3.5-5.6     ", "SerialNumber": "123", "LensSerialNumber": "456"}})
	if got := strings.TrimRight(string(m.photo[42036].data), "\x00"); got != "LUMIX S 20-60/F3.5-5.6" {
		t.Fatalf("鏡頭名稱為 %q", got)
	}
	if e := m.photo[34855]; e.count != 1 || m.order.Uint16(e.data) != 200 {
		t.Fatal("ISO 沒有補上")
	}
	if string(m.photo[33437].data) != "B\x00" || string(m.photo[37386].data) != "B\x00" {
		t.Fatal("備援覆寫了原檔的標準欄位")
	}
	for _, tag := range []uint16{42033, 42037} {
		if _, ok := m.photo[tag]; ok {
			t.Fatal("寫出了原檔標準 EXIF 沒有公開的序號")
		}
	}
}

func TestFallbackSkipsUnknownNumbers(t *testing.T) {
	m := empty()
	m.FillProperties(map[string]any{"{TIFF}": map[string]any{"Make": "Canon"}, "{Exif}": map[string]any{"FNumber": 2147483647.0, "ApertureValue": 2147483647.0, "FocalLength": 0.0, "ExposureTime": 0.005}})
	if len(m.photo) != 1 || len(m.photo[33434].data) != 8 {
		t.Fatalf("未知數值寫入 EXIF：%v", m.photo)
	}
	if len(m.root) != 1 {
		t.Fatal("相機廠牌遺失")
	}
}
