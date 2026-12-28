package application

import (
	"encoding/json"
	"reflect"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestSourcePreviewReusedByKey(t *testing.T) {
	a := &App{}
	// 舊引擎不傳回識別，圖片仍直接採用。
	info := object{"sourceImage": "legacy"}
	a.adoptSourcePreview(info)
	if a.sourcePreview != "legacy" || len(a.sourcePreviews) != 0 || len(info) != 0 {
		t.Fatalf("舊引擎回覆處理錯誤：%q %v", a.sourcePreview, info)
	}
	for _, key := range []string{"a", "b", "c", "d"} {
		a.adoptSourcePreview(object{"sourceImage": "image-" + key, "sourceImageKey": key})
	}
	var job contract.RenderJob
	a.sourcePreviews.attach(&job)
	var keys []string
	if err := json.Unmarshal(*job.KnownImages, &keys); err != nil || !reflect.DeepEqual(keys, []string{"b", "c", "d"}) {
		t.Fatalf("宿主應只保留最近三張：%v %v", keys, err)
	}
	a.adoptSourcePreview(object{"sourceImageKey": "b"})
	if a.sourcePreview != "image-b" {
		t.Fatalf("應沿用已保存的圖片：%q", a.sourcePreview)
	}
	for result, want := range map[string]bool{
		`{"sourceImageKey":"c"}`:                   true,
		`{"sourceImageKey":"a"}`:                   false,
		`{"sourceImageKey":"a","sourceImage":"x"}`: true,
		`{}`: true,
	} {
		if got := a.hasSourcePreview(json.RawMessage(result)); got != want {
			t.Errorf("%s：%v", result, got)
		}
	}
}

func TestEditorImagesReferToOutput(t *testing.T) {
	a := &App{outputPreview: "finished"}
	a.adoptEditorImages(object{"cropImage": sameAsOutput, "liquifyImage": sameAsOutput})
	if a.cropPreview != "finished" || a.liquifyPreview != "finished" {
		t.Fatalf("記號應換成成品：%q %q", a.cropPreview, a.liquifyPreview)
	}
	payload := object{"cropSourceImage": "finished", "repairSourceImage": "finished", "liquifySourceImage": "other"}
	sharePreviewImages(payload, "finished")
	want := object{"liquifySourceImage": "other", "sharedPreviewImages": object{"cropSourceImage": "outputImage", "repairSourceImage": "outputImage"}}
	if !reflect.DeepEqual(payload, want) {
		t.Fatalf("相同圖片應只送一次：%v", payload)
	}
	empty := object{"cropSourceImage": ""}
	sharePreviewImages(empty, "")
	if !reflect.DeepEqual(empty, object{"cropSourceImage": ""}) {
		t.Fatalf("清空圖片不應改成引用：%v", empty)
	}
}
