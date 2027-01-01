package engine

import (
	"context"
	"encoding/binary"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// datedPhoto 寫出只含相機型號與拍攝時間的 TIFF 目錄；引擎由測試程序代替，不需要像素。
func datedPhoto(t *testing.T, path, taken string) {
	t.Helper()
	b := []byte{'I', 'I', 42, 0}
	u16 := func(v uint16) { b = binary.LittleEndian.AppendUint16(b, v) }
	u32 := func(v uint32) { b = binary.LittleEndian.AppendUint32(b, v) }
	tag := func(id, kind uint16, count, value uint32) { u16(id); u16(kind); u32(count); u32(value) }
	u32(8)
	u16(2)
	tag(271, 2, 4, 0x00636241)
	tag(34665, 4, 1, 38)
	u32(0)
	u16(1)
	tag(36867, 2, 20, 56)
	u32(0)
	b = append(append(b, taken...), 0)
	if err := os.WriteFile(path, b, 0600); err != nil {
		t.Fatal(err)
	}
}

func TestStampDateUsesCaptureDate(t *testing.T) {
	c, ctx := helper("ok"), context.Background()
	photo := filepath.Join(t.TempDir(), "照片.tif")
	datedPhoto(t, photo, "1998:12:31 23:59:58")
	recipe := func(fields string) contract.Recipe { return contract.Recipe{Adjustment: json.RawMessage(fields)} }
	captured := recipe(`{"dateEnabled":true,"dateSource":"captured"}`)
	if date := c.stampDate(ctx, photo, captured); date == nil || *date != "1998-12-31" {
		t.Fatal("未採用拍攝日期", date)
	}
	for name, other := range map[string]contract.Recipe{"舊照片": recipe(`{"dateEnabled":true}`), "今天": recipe(`{"dateEnabled":true,"dateSource":"today"}`), "關閉": recipe(`{"dateEnabled":false,"dateSource":"captured"}`)} {
		if date := c.stampDate(ctx, photo, other); date != nil {
			t.Fatal(name, "不應帶入拍攝日期", *date)
		}
	}
	// 同一路徑換成另一張照片時，不能沿用前一張的日期。
	datedPhoto(t, photo, "1987:07:04 08:00:00")
	later := time.Now().Add(time.Minute)
	if err := os.Chtimes(photo, later, later); err != nil {
		t.Fatal(err)
	}
	if date := c.stampDate(ctx, photo, captured); date == nil || *date != "1987-07-04" {
		t.Fatal("換了照片仍沿用舊日期", date)
	}
	for _, taken := range []string{"0000:00:00 00:00:00", "    :  :     :  :  ", "1998:02:30 10:00:00"} {
		bad := filepath.Join(t.TempDir(), "無日期.tif")
		datedPhoto(t, bad, taken)
		if date := c.stampDate(ctx, bad, captured); date != nil {
			t.Fatal("無效的拍攝時間被當成日期", *date)
		}
	}
}
