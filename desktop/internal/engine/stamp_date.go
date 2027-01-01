package engine

import (
	"bytes"
	"context"
	"encoding/json"
	"os"
	"sync"
	"time"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/exifmeta"
)

// 連續調整同一張照片時不重讀檔案；內容或時間改變即失效。
type captureDates struct {
	sync.Mutex
	path, date string
	size       int64
	modified   time.Time
}

// stampDate 傳回要印在照片上的拍攝日期；配方沒有選用，或照片沒有紀錄時為 nil，由引擎印處理當天。
func (c *Client) stampDate(ctx context.Context, path string, recipe contract.Recipe) *string {
	if !bytes.Contains(recipe.Adjustment, []byte(`"dateSource"`)) {
		return nil
	}
	var fields struct {
		DateEnabled bool   `json:"dateEnabled"`
		DateSource  string `json:"dateSource"`
	}
	if json.Unmarshal(recipe.Adjustment, &fields) != nil || !fields.DateEnabled || fields.DateSource != "captured" {
		return nil
	}
	info, err := os.Stat(path)
	if err != nil {
		return nil
	}
	known := &c.captured
	known.Lock()
	defer known.Unlock()
	if known.path != path || known.size != info.Size() || !known.modified.Equal(info.ModTime()) {
		metadata, err := exifmeta.Read(ctx, path)
		if err != nil {
			return nil
		}
		date, ok := metadata.CaptureDate()
		if !ok {
			data, err := c.Call(ctx, "metadata", contract.FileRequest{Path: path}, nil)
			if ctx.Err() != nil {
				return nil
			}
			var properties map[string]any
			if err == nil && json.Unmarshal(data, &properties) == nil {
				metadata.FillProperties(properties)
				date, _ = metadata.CaptureDate()
			}
		}
		known.path, known.date, known.size, known.modified = path, date, info.Size(), info.ModTime()
	}
	if known.date == "" {
		return nil
	}
	date := known.date
	return &date
}
