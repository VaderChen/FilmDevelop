package application

import "testing"

func metadataRows(properties object) map[string]object {
	rows := map[string]object{}
	for _, group := range metadataGroups(properties) {
		for _, row := range group["rows"].([]object) {
			label := row["label"].(string)
			if _, ok := rows[label]; ok {
				label += "（重複）"
			}
			rows[label] = row
		}
	}
	return rows
}

func TestMetadataShowsReadableValues(t *testing.T) {
	rows := metadataRows(object{
		"{TIFF}": object{"Make": "Canon ", "Orientation": 6.0},
		"{Exif}": object{"ExposureTime": 0.6, "FNumber": 2.799999952316284, "FocalLength": 19.350000381513386, "ExposureBiasValue": -0.6666666666666666,
			"ExposureProgram": 3.0, "MeteringMode": 5.0, "Flash": 16.0, "WhiteBalance": 0.0, "ColorSpace": 1.0, "ISOSpeedRatings": []any{200.0},
			"LensModel": "24-70mm", "LensSpecification": []any{24.0, 70.0, 2.799999952316284, 4.0}, "SceneCaptureType": 9.0},
		"{ExifAux}": object{"LensModel": "24-70mm        ", "LensInfo": []any{24.0, 70.0, 2.8, 4.0}},
		"{GPS}":     object{"Latitude": 34.05960833333334},
	})
	for label, want := range map[string]string{"相機廠牌": "Canon", "影像方向": "順時針 90°", "曝光時間": "0.6 s", "光圈": "f/2.8", "焦距": "19.35 mm", "曝光補償": "-0.67",
		"曝光模式": "光圈先決", "測光模式": "多區測光", "閃光燈": "未閃光", "白平衡": "自動", "色彩空間": "sRGB", "ISO": "200", "鏡頭型號": "24-70mm",
		"鏡頭規格": "24–70 mm f/2.8–4", "場景類型": "9", "Latitude": "34.059608"} {
		if rows[label] == nil || rows[label]["value"] != want {
			t.Errorf("%s 顯示為 %v，應為 %s", label, rows[label], want)
		}
	}
	for label := range rows {
		if len(label) > 9 && label[len(label)-len("（重複）"):] == "（重複）" {
			t.Errorf("同一欄位重複列出：%s", label)
		}
	}
	// 只有代碼說明需要翻譯；相機寫入的文字若剛好與介面詞彙相同，不得被翻譯。
	if rows["曝光模式"]["localized"] != true || rows["相機廠牌"]["localized"] != nil || rows["色彩空間"]["localized"] != nil {
		t.Error("需要翻譯的欄位標示錯誤")
	}
}

func TestMetadataHidesUnknownValues(t *testing.T) {
	rows := metadataRows(object{"{Exif}": object{"FNumber": 2147483647.0, "ApertureValue": 2147483647.0, "FocalLength": 0.0, "ExposureTime": 0.0, "LensModel": "   ",
		"SubjectDistance": 0.0, "LensSpecification": []any{0.0, 0.0, 0.0, 0.0}, "ISOSpeedRatings": []any{100.0}}})
	for _, label := range []string{"光圈", "光圈值（APEX）", "焦距", "曝光時間", "鏡頭型號", "對焦距離"} {
		if rows[label] != nil {
			t.Errorf("未知的%s仍顯示 %v", label, rows[label])
		}
	}
	if rows["ISO"] == nil {
		t.Error("有效欄位被移除")
	}
}

func TestShutterText(t *testing.T) {
	for seconds, want := range map[float64]string{0.00017998559: "1/5556 s", 0.005: "1/200 s", 0.23255814611918946: "1/4 s", 0.25: "1/4 s", 0.3: "0.3 s", 1.0 / 3: "1/3 s",
		0.4: "0.4 s", 0.5: "1/2 s", 0.625: "0.63 s", 0.8: "0.8 s", 1: "1 s", 1.3: "1.3 s", 30: "30 s"} {
		if got := shutterText(seconds); got != want {
			t.Errorf("%v 秒顯示為 %s，應為 %s", seconds, got, want)
		}
	}
}
