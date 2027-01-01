package engine

import (
	"context"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

// 測試用引擎：.nef 需要補充解碼，轉換後的 DNG 可以直接讀取；回覆實際收到的兩個路徑。
func TestSecondConversionEngine(t *testing.T) {
	if os.Getenv("FILMDEVELOP_FAKE_ENGINE") != "1" {
		t.Skip("僅供測試行程使用")
	}
	var request contract.Request
	_ = json.NewDecoder(os.Stdin).Decode(&request)
	response := contract.Response{Version: contract.Version, ID: request.ID, Kind: "result"}
	fail := func(code string) {
		response.Kind, response.Payload, response.Error = "error", json.RawMessage("null"), &contract.EngineError{Code: code, Message: code}
	}
	if request.Method == "rawProbe" {
		var file contract.FileRequest
		_ = json.Unmarshal(request.Payload, &file)
		converted := strings.HasSuffix(file.Path, ".dng")
		response.Payload = json.RawMessage(fmt.Sprintf(`{"recognized":true,"supported":%t,"dng":%t,"mosaic":true,"width":6,"height":4}`, converted, converted))
	} else {
		var job contract.AnalysisRequest
		_ = json.Unmarshal(request.Payload, &job)
		response.Payload, _ = json.Marshal(map[string]string{"main": job.Input.Path, "decoder": job.Input.RawDecoder, "second": job.Input.SecondExposure.Path})
		if strings.HasSuffix(job.Input.Path, ".nef") {
			fail("rawConversionRequired")
		} else if strings.HasSuffix(job.Input.SecondExposure.Path, ".nef") {
			fail("secondConversionRequired")
		}
	}
	_ = json.NewEncoder(os.Stdout).Encode(response)
	os.Exit(0)
}

func TestSecondExposureRAWConversion(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("測試用轉檔器為 shell script")
	}
	directory := t.TempDir()
	converter := filepath.Join(directory, "converter")
	log := filepath.Join(directory, "count")
	script := "#!/bin/sh\necho x >> '" + log + "'\nwhile [ $# -gt 1 ]; do [ \"$1\" = -d ] && folder=$2; shift; done\ncat \"$1\" > \"$folder/image.dng\"\n"
	if err := os.WriteFile(converter, []byte(script), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("FILMDEVELOP_DNG_CONVERTER", converter)
	write := func(name string) string {
		path := filepath.Join(directory, name)
		if err := os.WriteFile(path, []byte(name), 0600); err != nil {
			t.Fatal(err)
		}
		return path
	}
	jpeg, first, second := write("main.jpg"), write("first.nef"), write("second.nef")
	c := &Client{Executable: os.Args[0], command: func(ctx context.Context) *exec.Cmd {
		cmd := exec.CommandContext(ctx, os.Args[0], "-test.run=TestSecondConversionEngine$")
		cmd.Env = append(os.Environ(), "FILMDEVELOP_FAKE_ENGINE=1")
		return cmd
	}}
	defer func() {
		if c.rawConversions != nil {
			c.rawConversions.close()
		}
	}()
	for _, item := range []struct {
		name, main, second string
		mainConverted      bool
		conversions        int
	}{
		{"圖檔疊 RAW", jpeg, second, false, 1},
		{"沿用轉換結果", jpeg, second, false, 1},
		{"兩張都是 RAW", first, second, true, 2},
		{"兩張都沿用", first, second, true, 2},
		{"圖檔疊圖檔", jpeg, jpeg, false, 2},
	} {
		request := contract.AnalysisRequest{Input: contract.ImageInput{Path: item.main, RawDecoder: "system", SecondExposure: &contract.SecondExposure{Path: item.second, Share: 50, Scale: 100}}}
		data, err := c.callWithRAWConversion(context.Background(), "analysis", request, nil)
		if err != nil {
			t.Fatal(item.name, err)
		}
		var got struct{ Main, Decoder, Second string }
		_ = json.Unmarshal(data, &got)
		if item.mainConverted != strings.HasSuffix(got.Main, "image.dng") || strings.HasSuffix(item.second, ".nef") != strings.HasSuffix(got.Second, "image.dng") || got.Main == got.Second && item.main != item.second {
			t.Fatal(item.name, got)
		}
		if item.mainConverted != (got.Decoder == "software") {
			t.Fatal(item.name, "解析設定不符", got.Decoder)
		}
		if request.Input.SecondExposure.Path != item.second {
			t.Fatal(item.name, "不應改寫照片自己的設定")
		}
		runs, _ := os.ReadFile(log)
		if count := strings.Count(string(runs), "x"); count != item.conversions {
			t.Fatal(item.name, "轉換次數", count)
		}
	}
}
