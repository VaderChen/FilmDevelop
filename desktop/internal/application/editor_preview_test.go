package application

import (
	"bytes"
	"context"
	"encoding/json"
	"image"
	"image/png"
	"os"
	"path/filepath"
	"reflect"
	"sync"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/host"
)

// 清晰預覽先發布成品，再補算未裁切編輯圖；快取合併後不重複補算。
func TestEditorImagesFollowSettledPreview(t *testing.T) {
	a := testApp(t)
	var bitmap bytes.Buffer
	_ = png.Encode(&bitmap, image.NewRGBA(image.Rect(0, 0, 4, 3)))
	path := filepath.Join(t.TempDir(), "照片.png")
	if err := os.WriteFile(path, bitmap.Bytes(), 0600); err != nil {
		t.Fatal(err)
	}
	var mu sync.Mutex
	var modes []string
	var shown []string
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return bitmap.Bytes(), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			mode := ""
			if job.EditorImage != nil {
				mode = *job.EditorImage
			}
			mu.Lock()
			modes = append(modes, mode)
			mu.Unlock()
			fields := object{"sourceWidth": 4, "sourceHeight": 3, "sourceImage": "原圖"}
			if mode == "omit" {
				fields["editorSkipped"] = true
			} else {
				a.mu.Lock()
				shown = append(shown, a.outputPreview, a.cropPreview)
				a.mu.Unlock()
				fields["cropImage"], fields["liquifyImage"] = "未裁切", "未液化"
			}
			result, _ := json.Marshal(fields)
			return result, os.WriteFile(job.Output.Path, bitmap.Bytes(), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	if err := a.OpenImage(path); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if len(modes) != 2 || modes[0] != "omit" || modes[1] != "only" {
		t.Fatal("清晰預覽應先略過、再補算編輯圖", modes)
	}
	if shown[0] == "" || shown[1] != "" {
		t.Fatal("補算前必須已發布成品", shown)
	}
	if a.cropPreview != "未裁切" || a.liquifyPreview != "未液化" || a.renderInfo["editorSkipped"] != nil || a.rendering {
		t.Fatal("編輯圖未更新", a.cropPreview, a.liquifyPreview, a.renderInfo)
	}
	a.mu.Lock()
	a.cropPreview, a.liquifyPreview = "", ""
	a.mu.Unlock()
	a.preview()
	a.workers.Wait()
	if len(modes) != 2 || a.cropPreview != "未裁切" || a.liquifyPreview != "未液化" {
		t.Fatal("快取應包含補算後的編輯圖", modes, a.cropPreview)
	}
}

func TestEditorImagesDuringDragging(t *testing.T) {
	a := testApp(t)
	a.source, a.generation = "照片.png", "1"
	begin := func(id string, visible bool) contract.RenderJob {
		a.beginAdjustment(object{"interactionID": id, "photoGeneration": a.generation, "style": a.selected, "editorVisible": visible})
		if a.interaction != id {
			t.Fatal("手勢未開始")
		}
		return a.job("", a.recipes[a.selected], true)
	}
	if job := begin("一", false); job.EditorImage == nil || *job.EditorImage != "omit" {
		t.Fatal("未顯示編輯圖時應略過")
	}
	if job := begin("二", true); job.EditorImage != nil {
		t.Fatal("裁切編輯中須同步更新編輯圖")
	}
	// 略過時保留上一張；一般回覆缺少液化圖時仍沿用裁切圖。
	a.cropPreview, a.liquifyPreview = "舊裁切", "舊液化"
	a.adoptEditorImages(object{"cropImage": "新裁切", "editorSkipped": true})
	if a.cropPreview != "新裁切" || a.liquifyPreview != "舊液化" {
		t.Fatal("略過的液化圖被清除")
	}
	// 剛開啟已液化的照片：補算完成前不得以已液化的圖代替編輯來源。
	a.cropPreview, a.liquifyPreview = "", ""
	a.adoptEditorImages(object{"cropImage": "已液化", "editorSkipped": true})
	if a.liquifySource() != "" {
		t.Fatal("已液化的圖被當成編輯來源", a.liquifySource())
	}
	a.adoptEditorImages(object{"cropImage": "已液化", "liquifyImage": "未液化"})
	if a.liquifySource() != "未液化" {
		t.Fatal("補算後未提供編輯來源", a.liquifySource())
	}
	a.adoptEditorImages(object{"cropImage": "相容"})
	if a.liquifySource() != "相容" {
		t.Fatal("一般回覆應清除過期液化圖")
	}
}

// RAW 先以一份顯影發布成品，停留後才補齊原圖比較；補齊前的快取不算完整，快速換圖則不補齊。
func TestSourcePreviewFollowsFirstPreview(t *testing.T) {
	a := testApp(t)
	var bitmap bytes.Buffer
	_ = png.Encode(&bitmap, image.NewRGBA(image.Rect(0, 0, 4, 3)))
	path := filepath.Join(t.TempDir(), "照片.png")
	if err := os.WriteFile(path, bitmap.Bytes(), 0600); err != nil {
		t.Fatal(err)
	}
	var mu sync.Mutex
	var modes, shown []string
	published := make(chan struct{}, 8)
	backend := previewBackend{
		thumbnail: func(context.Context, string) ([]byte, error) { return bitmap.Bytes(), nil },
		render: func(_ context.Context, job contract.RenderJob) (json.RawMessage, error) {
			mode := *job.EditorImage
			a.mu.Lock()
			output, source := a.outputPreview, a.sourcePreview
			a.mu.Unlock()
			mu.Lock()
			modes = append(modes, mode)
			mu.Unlock()
			fields := object{"sourceWidth": 4, "sourceHeight": 3, "sourceImageKey": "照片:2048"}
			switch mode {
			case "source":
				shown = append(shown, output, source)
				fields = object{"sourceImageKey": "照片:2048", "sourceImage": "原圖"}
			case "only":
				if source != "原圖" {
					t.Error("編輯圖應在原圖比較之後補算")
				}
				fields["cropImage"], fields["liquifyImage"] = "未裁切", "未液化"
			default:
				fields["sourcePending"], fields["editorSkipped"] = true, true
				published <- struct{}{}
			}
			result, _ := json.Marshal(fields)
			return result, os.WriteFile(job.Output.Path, bitmap.Bytes(), 0600)
		},
	}
	a.services, _ = host.New(backend)
	a.thumbnailServices, _ = host.New(backend)
	if err := a.OpenImage(path); err != nil {
		t.Fatal(err)
	}
	a.workers.Wait()
	if !reflect.DeepEqual(modes, []string{"omit", "source", "only"}) {
		t.Fatal("應先發布成品，再依序補齊原圖比較與編輯圖", modes)
	}
	if shown[0] == "" || shown[1] != "" {
		t.Fatal("補齊前必須已發布成品", shown)
	}
	if a.sourcePreview != "原圖" || a.cropPreview != "未裁切" || a.renderInfo["sourcePending"] != nil {
		t.Fatal("原圖比較未更新", a.sourcePreview, a.cropPreview, a.renderInfo)
	}
	a.mu.Lock()
	a.sourcePreview = ""
	a.mu.Unlock()
	a.preview()
	a.workers.Wait()
	if len(modes) != 3 || a.sourcePreview != "原圖" {
		t.Fatal("補齊後的快取應可直接沿用", modes, a.sourcePreview)
	}
	// 尚未補齊就換到下一個工作：取消後不再解碼另一份顯影，快取也不能當成完整成品。
	a.mu.Lock()
	a.sourcePreviews, a.previewResults = nil, previewResultCache{}
	a.mu.Unlock()
	for len(published) > 0 {
		<-published
	}
	modes = nil
	a.preview()
	<-published
	a.preview()
	a.workers.Wait()
	if !reflect.DeepEqual(modes, []string{"omit", "omit", "source", "only"}) {
		t.Fatal("快速切換時不應逐張補齊", modes)
	}
}
