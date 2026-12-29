package application

import (
	"github.com/VaderChen/FilmDevelop/internal/photos"
	"github.com/VaderChen/FilmDevelop/internal/storage"
)

// 軟體解碼的顯影版本。1：補上各機型的基準曝光、通用色彩對照與 DNG 標示的有效畫面。
// 已編輯的照片維持建立時的版本，升級 App 不會改變成品；還沒編輯或重設過的照片使用最新版本。
const currentRAWRendering = 1

func rawRenderingFor(path string, doc *storage.Document) int {
	if !photos.IsRAW(path) || doc == nil || doc.Fresh ||
		(doc.Selected == "original" && len(doc.Recipes) == 0 && doc.CustomID == "" && doc.CustomBase == nil) {
		return currentRAWRendering
	}
	return min(max(doc.RAWRendering, 0), currentRAWRendering)
}

// 只有 RAW 需要記錄版本；其他照片的紀錄維持原格式，舊版 App 仍可讀取。
func recordedRAWRendering(path string, rendering int) int {
	if photos.IsRAW(path) {
		return rendering
	}
	return 0
}
