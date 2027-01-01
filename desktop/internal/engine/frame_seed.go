package engine

import (
	"bytes"
	"crypto/sha256"
	"encoding/binary"
	"encoding/json"
	"os"
	"sync"
	"time"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// 連續調整同一張照片時不重讀檔案；內容或時間改變即失效。
type frameSeeds struct {
	sync.Mutex
	path     string
	seed     int
	size     int64
	modified time.Time
}

// 影像資料多半在檔案末端；只取末段，改檔名、搬移或修改前段的拍攝資料都不影響結果。
const frameSeedBytes = 32 << 10

// frameSeed 傳回這張照片的編號，引擎據此排列顆粒與灰塵，每張照片各自不同、同一張照片永遠相同。
// 配方沒有選用，或讀不到檔案時為 nil，沿用所有照片共用的排列。
func (c *Client) frameSeed(path string, recipe contract.Recipe) *int {
	if !bytes.Contains(recipe.Adjustment, []byte(`"frame_variation"`)) {
		return nil
	}
	var fields struct {
		FilmEffects struct {
			FrameVariation float64 `json:"frame_variation"`
		} `json:"filmEffects"`
	}
	if json.Unmarshal(recipe.Adjustment, &fields) != nil || fields.FilmEffects.FrameVariation <= 0 {
		return nil
	}
	known := &c.frames
	known.Lock()
	defer known.Unlock()
	info, err := os.Stat(path)
	if err != nil {
		return nil
	}
	if known.path != path || known.size != info.Size() || !known.modified.Equal(info.ModTime()) {
		file, err := os.Open(path)
		if err != nil {
			return nil
		}
		defer file.Close()
		tail := make([]byte, min(info.Size(), frameSeedBytes))
		if _, err := file.ReadAt(tail, info.Size()-int64(len(tail))); err != nil {
			return nil
		}
		digest := sha256.Sum256(tail)
		known.path, known.size, known.modified = path, info.Size(), info.ModTime()
		known.seed = int(max(binary.BigEndian.Uint32(digest[:4]), 1))
	}
	seed := known.seed
	return &seed
}
