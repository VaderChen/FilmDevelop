package application

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"time"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// 裁切、修復與液化工具顯示未裁切的來源編輯圖。裁切或液化使用中時，
// 這張圖要另外完整顯影一次；拖曳期間略過，放開後先顯示成品再補算。
var editorImageOmit, editorImageOnly, editorImageSource = "omit", "only", "source"

// 連續切換照片時不必為每一張補齊；停在某張照片超過此時間才開始。
const sourceCompletionDelay = 150 * time.Millisecond

// 開啟 RAW 時引擎先只解出成品需要的一份顯影，照片可以提早顯示；
// 原圖比較與另一份顯影在成品發布後由同一工作補齊。取消或失敗時，下一次清晰預覽會再嘗試。
// 回傳補齊後的結果，供後續補算編輯圖時一起保存。
func (a *App) finishSourcePreview(ctx context.Context, revision uint64, job contract.RenderJob, cacheKey string, result json.RawMessage) json.RawMessage {
	var fields map[string]json.RawMessage
	if json.Unmarshal(result, &fields) != nil || string(fields["sourcePending"]) != "true" {
		return result
	}
	timer := time.NewTimer(sourceCompletionDelay)
	defer timer.Stop()
	select {
	case <-timer.C:
	case <-ctx.Done():
		return result
	}
	folder, err := os.MkdirTemp("", "filmdevelop-preview-")
	if err != nil {
		return result
	}
	defer os.RemoveAll(folder)
	job.Output.Path = filepath.Join(folder, "source."+job.Output.Format)
	job.EditorImage = &editorImageSource
	source, err := a.services.Render(ctx, job, nil)
	if err != nil {
		return result
	}
	info := object{}
	if json.Unmarshal(source, &info) != nil {
		return result
	}
	key, _ := json.Marshal(info["sourceImageKey"])
	fields["sourceImageKey"] = key
	delete(fields, "sourcePending")
	merged, err := json.Marshal(fields)
	if err != nil {
		return result
	}
	a.mu.Lock()
	if revision != a.revision {
		a.mu.Unlock()
		return result
	}
	a.adoptSourcePreview(info)
	if entry, found := a.previewResults.get(cacheKey); found {
		entry.result = merged
		a.previewResults.put(entry)
	}
	a.mu.Unlock()
	a.state()
	return merged
}

// 呼叫端持有 App.mu。略過補算時保留上一張編輯圖，不以已液化或裁切的成品代替。
func (a *App) adoptEditorImages(info object) {
	skipped := info["editorSkipped"] == true
	for _, key := range []string{"cropImage", "liquifyImage"} {
		if info[key] == sameAsOutput {
			info[key] = a.outputPreview
		}
	}
	if crop, ok := info["cropImage"].(string); ok {
		a.cropPreview = crop
	}
	if source, ok := info["liquifyImage"].(string); ok {
		a.liquifyPreview, a.liquifyPending = source, false
	} else if skipped {
		a.liquifyPending = a.liquifyPreview == ""
	} else {
		a.liquifyPreview, a.liquifyPending = "", false
	}
	delete(info, "cropImage")
	delete(info, "liquifyImage")
	delete(info, "editorSkipped")
}

// 成品已發布後在同一工作內補算；新的編輯、換圖或關閉都會取消並捨棄結果。
// 失敗不影響已顯示的成品，下一次清晰預覽會再嘗試。
func (a *App) finishEditorImages(ctx context.Context, revision uint64, job contract.RenderJob, cacheKey string, result json.RawMessage) {
	var fields map[string]json.RawMessage
	if json.Unmarshal(result, &fields) != nil || string(fields["editorSkipped"]) != "true" || ctx.Err() != nil {
		return
	}
	folder, err := os.MkdirTemp("", "filmdevelop-preview-")
	if err != nil {
		return
	}
	defer os.RemoveAll(folder)
	a.mu.Lock()
	if revision != a.revision {
		a.mu.Unlock()
		return
	}
	// 首次偵測的主體遮罩已保存；補算沿用同一份，不重新推論。
	if a.validSubjectMask(a.subjectMask, a.sourceIdentity, job.Recipe) {
		job.SubjectMask = &contract.SubjectMaskInput{Path: a.store.MaskPath(a.subjectMask), Sha256: a.subjectMask.SHA256}
	}
	a.mu.Unlock()
	job.Output.Path = filepath.Join(folder, "editor."+job.Output.Format)
	job.EditorImage = &editorImageOnly
	editor, err := a.services.Render(ctx, job, nil)
	if err != nil {
		return
	}
	var images map[string]json.RawMessage
	if json.Unmarshal(editor, &images) != nil || images["cropImage"] == nil {
		return
	}
	// 補算工作的「成品」就是編輯圖本身，須換成實際內容才能與主要成品一起保存。
	for _, key := range []string{"cropImage", "liquifyImage"} {
		if string(images[key]) != `"`+sameAsOutput+`"` {
			continue
		}
		data, err := previewData(job.Output.Path)
		if err != nil {
			return
		}
		images[key], _ = json.Marshal(data)
	}
	fields["cropImage"], fields["liquifyImage"] = images["cropImage"], images["liquifyImage"]
	delete(fields, "editorSkipped")
	merged, err := json.Marshal(fields)
	if err != nil {
		return
	}
	info := object{}
	for _, key := range []string{"cropImage", "liquifyImage"} {
		var value string
		if json.Unmarshal(images[key], &value) == nil && value != "" {
			info[key] = value
		}
	}
	a.mu.Lock()
	if revision != a.revision {
		a.mu.Unlock()
		return
	}
	a.adoptEditorImages(info)
	if entry, found := a.previewResults.get(cacheKey); found {
		entry.result = merged
		a.previewResults.put(entry)
	}
	a.mu.Unlock()
	a.state()
}
