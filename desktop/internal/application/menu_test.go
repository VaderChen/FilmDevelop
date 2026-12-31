package application

import (
	"github.com/wailsapp/wails/v2/pkg/menu"
	"github.com/wailsapp/wails/v2/pkg/menu/keys"
	"strings"
	"testing"
)

func TestDesktopMenuUsesEditorCommandsAndPlatformShortcuts(t *testing.T) {
	a := testApp(t)
	commands := map[string]string{}
	a.emit = func(name string, value any) {
		if name != "handleDesktopCommand" {
			t.Fatal(name)
		}
		commands[value.(string)] = value.(string)
	}
	var walk func(*menu.Menu)
	walk = func(m *menu.Menu) {
		for _, item := range m.Items {
			if item.SubMenu != nil {
				walk(item.SubMenu)
				continue
			}
			if item.Click == nil || item.Accelerator == nil || item.Accelerator.Key == "q" {
				continue
			}
			item.Click(&menu.CallbackData{MenuItem: item})
			if len(item.Accelerator.Modifiers) == 0 || item.Accelerator.Modifiers[0] != keys.CmdOrCtrlKey {
				t.Fatal("快捷鍵未對應平台", item.Label)
			}
		}
	}
	walk(a.Menu())
	for _, expected := range []string{"browsePhotoDirectory", "browseFiles", "exportImage", "settings", "runAI", "zoomIn", "zoomOut", "zoomFit", "home", "ai", "films"} {
		if commands[expected] == "" {
			t.Fatal("系統選單遺漏", expected)
		}
	}
}

func TestNativeOpenWaitsForUIAndActiveWork(t *testing.T) {
	a := testApp(t)
	var delivered []string
	a.emit = func(name string, value any) {
		if name == "handleNativeFileOpen" {
			delivered = append(delivered, value.(object)["id"].(string))
		}
	}
	a.OpenFileFromOS("/fixture.png")
	a.requestNativeFile()
	if len(delivered) != 0 {
		t.Fatal("畫面就緒前不得遺失開檔事件")
	}
	a.uiReady = true
	a.computing = true
	a.requestNativeFile()
	if len(delivered) != 0 {
		t.Fatal("AI 工作期間不得切換照片")
	}
	a.computing = false
	a.requestNativeFile()
	a.requestNativeFile()
	if len(delivered) != 1 || a.pendingNativeFile != "/fixture.png" {
		t.Fatal("原生開檔未保留或重複發送")
	}
}

// 介面與提示詞可以是不同語言；選單、原生對話框與批次摘要只看介面語言。
func TestNativeTextFollowsInterfaceLanguage(t *testing.T) {
	a := testApp(t)
	a.preferences.Language, a.preferences.PromptLanguage = "japanese", "english"
	if title := a.Menu().Items; title[len(title)-2].Label == "Photo" || a.localizer()("選取照片") != "写真を選択" {
		t.Fatal("選單誤用提示詞語言", a.localizer()("選取照片"))
	}
	a.preferences.Language, a.systemLanguage = "automatic", "korean"
	if a.localizer()("選取照片") != "사진 선택" {
		t.Fatal("未跟隨系統語言", a.localizer()("選取照片"))
	}
	a.preferences.Language = "traditionalChinese"
	if a.localizer()("選取照片") != "選取照片" {
		t.Fatal("繁體中文不應翻譯")
	}
	failures := make([]string, 9)
	for i := range failures {
		failures[i] = "照片.jpg：無法解碼來源照片"
	}
	if lines := strings.Split(batchSummary(1, 10, failures).Error(), "\n"); len(lines) != 8 || lines[7] != "另有 3 項未完成。" {
		t.Fatal("批次摘要不符", lines)
	}
	if batchSummary(3, 3, nil).Error() != "已完成 3／3 張照片。" {
		t.Fatal("全部完成時只顯示一行")
	}
}
