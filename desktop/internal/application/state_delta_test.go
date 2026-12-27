package application

import (
	"fmt"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/photos"
)

func TestUnchangedListsAreNotResent(t *testing.T) {
	a := testApp(t)
	a.directory.Entries = []photos.Entry{{ID: "甲", Name: "甲.jpg", Path: "/甲.jpg"}, {ID: "乙", Name: "乙.jpg", Path: "/乙.jpg"}}
	// 依前端的合併方式重建畫面持有的狀態，確認省略不會留下過期內容。
	shown, sent := object{}, object{}
	a.emit = func(name string, payload any) {
		switch name {
		case "handleNativeState":
			sent = payload.(object)
			for key, value := range sent {
				shown[key] = value
			}
		case "handlePhotoDirectoryState":
			shown["photoDirectory"] = payload
		}
	}
	check := func(step string, directory, styles bool) {
		t.Helper()
		if _, ok := sent["photoDirectory"]; ok != directory {
			t.Fatalf("%s：目錄傳送＝%v", step, ok)
		}
		if _, ok := sent["styles"]; ok != styles {
			t.Fatalf("%s：底片清單傳送＝%v", step, ok)
		}
		if got, want := fmt.Sprint(shown["photoDirectory"]), fmt.Sprint(snapshotJSON(a.directoryPayload())); got != want {
			t.Fatalf("%s：前端目錄過期\n%s\n%s", step, got, want)
		}
		if got, want := fmt.Sprint(shown["styles"]), fmt.Sprint(snapshotJSON(a.stylePayloads())); got != want {
			t.Fatalf("%s：前端底片清單過期", step)
		}
	}
	// 介面就緒前的狀態可能遺失，後續狀態必須仍是完整內容。
	a.state()
	a.directoryState()
	a.state()
	check("介面尚未就緒", true, true)
	a.uiReady = true
	a.state()
	check("首次", true, true)
	a.state()
	check("沒有變更", false, false)
	a.thumbnails["甲"] = "data:縮圖"
	a.state()
	check("縮圖完成", true, false)
	a.thumbnails["乙"] = "data:縮圖"
	a.directoryState()
	a.state()
	check("目錄已單獨更新", false, false)
	a.source = "/乙.jpg"
	a.organization.Photos["甲"] = photoMetadata{Rating: 5, Tags: []string{"風景"}}
	a.state()
	check("切換照片與評分", true, false)
	a.organization.Photos["甲"].Tags[0] = "人像"
	a.state()
	check("就地改寫標籤", true, false)
	a.prompts["original"] = map[string]string{"traditionalChinese": "自訂提示詞"}
	a.state()
	check("修改提示詞", false, true)
	a.sendState(true)
	check("頁面重新載入", true, true)
}
