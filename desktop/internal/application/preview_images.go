package application

import (
	"encoding/json"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// 引擎以此代替與成品逐位元相同的編輯圖，不必把同一張圖再傳一次。
const sameAsOutput = "output"

// 原圖比較只隨照片、裁切與預覽尺寸改變。宿主依引擎給的識別保存最近幾張，
// 之後的預覽不必再編碼、傳送與解析同一張圖。
type sourcePreviewStore []struct{ key, image string }

const sourcePreviewLimit = 3

func (s sourcePreviewStore) get(key string) (string, bool) {
	for _, entry := range s {
		if entry.key == key {
			return entry.image, true
		}
	}
	return "", false
}

func (s *sourcePreviewStore) put(key, image string) {
	entries := make(sourcePreviewStore, 0, sourcePreviewLimit)
	for _, entry := range *s {
		if entry.key != key {
			entries = append(entries, entry)
		}
	}
	if len(entries) >= sourcePreviewLimit {
		entries = entries[1:]
	}
	*s = append(entries, struct{ key, image string }{key, image})
}

func (s sourcePreviewStore) attach(job *contract.RenderJob) {
	keys := make([]string, 0, len(s))
	for _, entry := range s {
		keys = append(keys, entry.key)
	}
	data, _ := json.Marshal(keys)
	known := json.RawMessage(data)
	job.KnownImages = &known
}

// 呼叫端持有 App.mu。不認得 knownImages 的引擎一律附上完整圖片，兩種回覆都接受。
func (a *App) adoptSourcePreview(info object) {
	key, _ := info["sourceImageKey"].(string)
	if source, ok := info["sourceImage"].(string); ok {
		a.sourcePreview = source
		if key != "" {
			a.sourcePreviews.put(key, source)
		}
	} else if source, ok := a.sourcePreviews.get(key); ok {
		a.sourcePreview = source
	}
	delete(info, "sourceImage")
	delete(info, "sourceImageKey")
	delete(info, "sourcePending")
}

// 快取的成品只記原圖比較的識別；圖片已被淘汰時須重新計算。呼叫端持有 App.mu。
func (a *App) hasSourcePreview(result json.RawMessage) bool {
	var info struct{ SourceImage, SourceImageKey string }
	if json.Unmarshal(result, &info) != nil {
		return false
	}
	_, found := a.sourcePreviews.get(info.SourceImageKey)
	return found || info.SourceImage != "" || info.SourceImageKey == ""
}

// 裁切、修復與液化用的編輯圖通常就是成品；同一張圖只送一次，由前端橋接還原。
func sharePreviewImages(payload object, output string) {
	shared := object{}
	for _, key := range []string{"cropSourceImage", "repairSourceImage", "liquifySourceImage"} {
		if value, ok := payload[key].(string); ok && value != "" && value == output {
			shared[key] = "outputImage"
			delete(payload, key)
		}
	}
	if len(shared) > 0 {
		payload["sharedPreviewImages"] = shared
	}
}
