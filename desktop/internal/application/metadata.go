package application

import (
	"encoding/json"
	"fmt"
	"math"
	"path/filepath"
	"sort"
	"strconv"
	"strings"

	"github.com/VaderChen/FilmDevelop/internal/contract"
	"github.com/VaderChen/FilmDevelop/internal/exifmeta"
)

func (a *App) showEXIF(path string) error {
	data, err := a.services.Native(a.ctx, "metadata", contract.FileRequest{Path: path}, nil)
	if err != nil {
		return err
	}
	var properties object
	if err = json.Unmarshal(data, &properties); err != nil {
		return err
	}
	a.reply("handlePhotoEXIF", object{"filename": filepath.Base(path), "groups": metadataGroups(properties)})
	return nil
}
func metadataGroups(properties object) []object {
	labels := map[string]string{"Make": "相機廠牌", "Model": "相機型號", "LensModel": "鏡頭型號", "DateTimeOriginal": "拍攝時間", "ExposureTime": "曝光時間", "FNumber": "光圈", "ISOSpeedRatings": "ISO", "FocalLength": "焦距", "ExposureBiasValue": "曝光補償", "DateTime": "修改時間", "DateTimeDigitized": "數位化時間", "Software": "軟體版本", "BodySerialNumber": "機身序號", "LensSerialNumber": "鏡頭序號", "LensMake": "鏡頭廠牌", "Orientation": "影像方向", "Compression": "壓縮格式", "ColorSpace": "色彩空間", "Flash": "閃光燈", "MeteringMode": "測光模式", "ExposureProgram": "曝光模式", "WhiteBalance": "白平衡", "ShutterSpeedValue": "快門值（APEX）", "ApertureValue": "光圈值（APEX）", "BrightnessValue": "亮度值", "FocalLenIn35mmFilm": "35mm 等效焦距",
		"LensSpecification": "鏡頭規格", "ExposureMode": "曝光方式", "LightSource": "光源", "SceneCaptureType": "場景類型", "SubjectDistance": "對焦距離", "MaxApertureValue": "最大光圈值（APEX）", "DigitalZoomRatio": "數位變焦"}
	groups := map[string][]object{}
	seen := map[string][]string{}
	if w, ok := properties["PixelWidth"]; ok {
		groups["影像資訊"] = append(groups["影像資訊"], object{"label": "影像尺寸", "value": fmt.Sprintf("%v × %v px", w, properties["PixelHeight"])})
	}
	for _, group := range []string{"{TIFF}", "{Exif}", "{ExifAux}", "{GPS}"} {
		fields, _ := properties[group].(object)
		keys := []string{}
		for k := range fields {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		for _, originalKey := range keys {
			value := fields[originalKey]
			key := originalKey
			if group == "{ExifAux}" {
				switch key {
				case "LensInfo":
					key = "LensSpecification"
				case "SerialNumber":
					key = "BodySerialNumber"
				}
			}
			identity := "EXIF:" + key
			if group == "{GPS}" {
				identity = "GPS:" + key
			}
			formatted, coded, ok := metadataText(key, value)
			// 同一欄位在標準 EXIF 與廠商註記各有一份時，以顯示的文字判斷是否重複；小數誤差與尾端空白不算不同。
			if !ok || contains(seen[identity], formatted) {
				continue
			}
			seen[identity] = append(seen[identity], formatted)
			category := "其他資訊"
			switch {
			case group == "{GPS}":
				category = "GPS"
			case strings.Contains(key, "Date") || strings.Contains(key, "OffsetTime") || strings.Contains(key, "SubsecTime"):
				category = "日期與時間"
			case key == "Make" || key == "Model" || key == "Software" || strings.Contains(key, "Lens") || strings.Contains(key, "Serial") || strings.Contains(key, "Owner"):
				category = "相機與鏡頭"
			case contains(strings.Fields("Compression Orientation PhotometricInterpretation ColorSpace ComponentsConfiguration CFAPattern PixelXDimension PixelYDimension XResolution YResolution ResolutionUnit ExifVersion FlashPixVersion CompressedBitsPerPixel"), key):
				category = "影像資訊"
			case group == "{Exif}":
				category = "拍攝設定"
			}
			label := labels[key]
			if label == "" {
				label = key
			}
			row := object{"label": label, "value": formatted}
			if coded {
				row["localized"] = true
			}
			groups[category] = append(groups[category], row)
		}
	}
	result := []object{}
	for _, title := range []string{"相機與鏡頭", "拍攝設定", "日期與時間", "影像資訊", "GPS", "其他資訊"} {
		if len(groups[title]) > 0 {
			result = append(result, object{"title": title, "rows": groups[title]})
		}
	}
	return result
}

// EXIF 以代碼記錄的欄位；沒有列出的代碼照原樣顯示數字。
var metadataCodes = map[string]map[int]string{
	"ExposureProgram":  {1: "手動", 2: "程式自動", 3: "光圈先決", 4: "快門先決", 5: "創意程式", 6: "動態程式", 7: "人像模式", 8: "風景模式"},
	"MeteringMode":     {1: "平均測光", 2: "中央重點測光", 3: "點測光", 4: "多點測光", 5: "多區測光", 6: "局部測光"},
	"WhiteBalance":     {0: "自動", 1: "手動"},
	"ExposureMode":     {0: "自動曝光", 1: "手動曝光", 2: "包圍曝光"},
	"SceneCaptureType": {0: "標準", 1: "風景", 2: "人像", 3: "夜景"},
	"LightSource":      {0: "未知", 1: "日光", 2: "螢光燈", 3: "鎢絲燈", 4: "閃光燈", 9: "晴天", 10: "陰天", 11: "陰影"},
	"ColorSpace":       {1: "sRGB", 65535: "未校正"},
	"Orientation":      {1: "正常", 2: "水平翻轉", 3: "旋轉 180°", 4: "垂直翻轉", 5: "水平翻轉並逆時針 90°", 6: "順時針 90°", 7: "水平翻轉並順時針 90°", 8: "逆時針 90°"},
}

// 回傳顯示文字，以及文字是否為需要翻譯的代碼說明。
func metadataText(key string, value any) (string, bool, bool) {
	n, number := value.(float64)
	if number && (!exifmeta.Plausible(key, n) || key == "SubjectDistance" && n == 0) {
		return "", false, false
	}
	if number && key == "Flash" {
		if int(n)&1 != 0 {
			return "有閃光", true, true
		}
		return "未閃光", true, true
	}
	if number && n == math.Trunc(n) {
		if text, ok := metadataCodes[key][int(n)]; ok {
			return text, text != "sRGB", true
		}
	}
	if text, ok := lensRange(key, value); ok {
		return text, false, true
	}
	formatted, ok := metadataValue(value)
	if number {
		switch key {
		case "ExposureTime":
			formatted = shutterText(n)
		case "FNumber":
			formatted = "f/" + formatted
		case "FocalLength", "FocalLenIn35mmFilm":
			formatted += " mm"
		case "SubjectDistance":
			formatted += " m"
		case "Latitude", "Longitude", "DestLatitude", "DestLongitude":
			formatted = strconv.FormatFloat(math.Round(n*1e6)/1e6, 'f', -1, 64)
		}
	}
	return formatted, false, ok && formatted != ""
}

// 1/4 秒以上的快門多半不是整數分之一（0.3、0.6、0.8 秒），取整數分母會顯示成錯誤的 1/2 或 1/1 秒。
func shutterText(seconds float64) string {
	if inverse := 1 / seconds; seconds < 0.25 || seconds < 1 && math.Abs(inverse-math.Round(inverse)) < 0.02*inverse {
		return fmt.Sprintf("1/%.0f s", inverse)
	}
	return strconv.FormatFloat(math.Round(seconds*100)/100, 'f', -1, 64) + " s"
}

// 鏡頭規格依序為最短、最長焦距與兩端的最大光圈；光圈為 0 代表未知。
func lensRange(key string, value any) (string, bool) {
	list, ok := value.([]any)
	if key != "LensSpecification" || !ok || len(list) != 4 {
		return "", false
	}
	v := [4]float64{}
	for i, x := range list {
		n, ok := x.(float64)
		if !ok || i < 2 && !exifmeta.Plausible("FocalLength", n) {
			return "", false
		}
		v[i] = n
	}
	span := func(a, b float64, digits float64) string {
		text := func(n float64) string { return strconv.FormatFloat(math.Round(n*digits)/digits, 'f', -1, 64) }
		if text(a) == text(b) {
			return text(a)
		}
		return text(a) + "–" + text(b)
	}
	result := span(v[0], v[1], 100) + " mm"
	if exifmeta.Plausible("FNumber", v[2]) && exifmeta.Plausible("FNumber", v[3]) {
		result += " f/" + span(v[2], v[3], 10)
	}
	return result, true
}
func metadataValue(value any) (string, bool) {
	switch v := value.(type) {
	case string:
		r := []rune(strings.TrimRight(v, " \x00"))
		if len(r) > 4096 {
			r = r[:4096]
		}
		return string(r), true
	case float64:
		return strconv.FormatFloat(math.Round(v*100)/100, 'f', -1, 64), true
	case []any:
		parts := []string{}
		for i, x := range v {
			if i >= 32 {
				break
			}
			p, ok := metadataValue(x)
			if ok {
				parts = append(parts, p)
			}
		}
		return strings.Join(parts, ", "), true
	}
	return "", false
}
