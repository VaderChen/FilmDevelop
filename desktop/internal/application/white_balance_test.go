package application

import (
	"context"
	"encoding/json"
	"errors"
	"image"
	_ "image/jpeg"
	_ "image/png"
	"math"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

// 模擬白平衡之後把偏色放大的底片：每次求解只當作沒有放大。
func castFilm(gain, neutral float64) (func([3]float64, whiteBalance) (whiteBalance, error), func(whiteBalance) ([3]float64, error), *int) {
	renders := 0
	solve := func(rgb [3]float64, at whiteBalance) (whiteBalance, error) {
		return whiteBalance{Warmth: max(-100, min(100, at.Warmth-(rgb[0]-.5)*200)), Tint: at.Tint}, nil
	}
	rendered := func(at whiteBalance) ([3]float64, error) {
		renders++
		return [3]float64{.5 + (at.Warmth-neutral)/200*gain, .5, .5}, nil
	}
	return solve, rendered, &renders
}

func TestRefineWhiteBalance(t *testing.T) {
	solve, rendered, renders := castFilm(.7, -40)
	first, _ := solve([3]float64{.5 + 40./200*.7, .5, .5}, whiteBalance{})
	result := refineWhiteBalance(first, solve, rendered)
	if math.Abs(result.Warmth+40) > math.Abs(first.Warmth+40)*.3 || result.Reached == nil || !*result.Reached || *renders > 3 {
		t.Fatalf("複查後應更接近 -40：%v → %v（%d 次）", first.Warmth, result.Warmth, *renders)
	}
	solve, rendered, _ = castFilm(1.3, -140)
	if result = refineWhiteBalance(whiteBalance{Warmth: -100}, solve, rendered); result.Warmth != -100 || result.Reached == nil || *result.Reached {
		t.Fatalf("調整到上限仍不中性時須回報：%+v", result)
	}
	failing := func(whiteBalance) ([3]float64, error) { return [3]float64{}, errors.New("算圖失敗") }
	if result = refineWhiteBalance(first, solve, failing); result != first {
		t.Fatal("算圖失敗時應沿用原本的求解")
	}
	// 越解越差時保留最好的一組。
	calls := 0
	worse := func(whiteBalance) ([3]float64, error) {
		calls++
		return [3]float64{.5 + float64(calls)*.05, .5, .5}, nil
	}
	if result = refineWhiteBalance(first, solve, worse); result.Warmth != first.Warmth {
		t.Fatal("沒有改善時不應採用")
	}
}

// FILMDEVELOP_NATIVE_SMOKE_ENGINE 指定引擎、FILMDEVELOP_WHITE_BALANCE_IMAGES 指定照片（以 : 分隔）時，走完整個滴管流程。
func TestNativeWhiteBalancePicker(t *testing.T) {
	binary, images := os.Getenv("FILMDEVELOP_NATIVE_SMOKE_ENGINE"), os.Getenv("FILMDEVELOP_WHITE_BALANCE_IMAGES")
	if binary == "" || images == "" {
		t.Skip("需指定本機原生引擎與照片")
	}
	t.Setenv("FILMDEVELOP_DATA_DIR", t.TempDir())
	a, err := New(binary)
	if err != nil {
		t.Fatal(err)
	}
	a.ctx, a.emit = context.Background(), func(string, any) {}
	close(a.ready)
	for _, load := range []func() error{a.loadCatalog, a.loadUserLibrary, a.loadOrganization} {
		if err = load(); err != nil {
			t.Fatal(err)
		}
	}
	spread := func(rgb [3]float64) float64 { return (max(rgb[0], rgb[1], rgb[2]) - min(rgb[0], rgb[1], rgb[2])) * 255 }
	before, after, direct, worst, count, elapsed := 0., 0., 0., 0., 0., time.Duration(0)
	for _, path := range strings.Split(images, ":") {
		for _, style := range []string{"filmKodachrome64", "filmEktar100", "filmVelvia50", "original"} {
			a.source, a.generation = path, "test"
			a.rendering, a.interaction = false, ""
			if err = a.resetStyleForTest(style); err != nil {
				t.Fatal(err)
			}
			job := a.job(filepath.Join(t.TempDir(), "o.png"), clone(a.recipes[a.selected]), true)
			job.Output.Format = "png"
			if _, err = a.services.Render(a.ctx, job, nil); err != nil {
				t.Fatal(err)
			}
			file, _ := os.Open(job.Output.Path)
			picture, _, err := image.Decode(file)
			file.Close()
			if err != nil {
				t.Fatal(err)
			}
			x, y, rgb, ok := neutralCandidate(picture)
			if !ok {
				continue
			}
			message := object{"rgb": []any{rgb[0], rgb[1], rgb[2]}, "photoGeneration": "test", "style": style, "previewRevision": float64(a.revision), "customFilmID": ""}
			pick := func() float64 {
				if err := a.resetStyleForTest(style); err != nil {
					t.Fatal(err)
				}
				a.rendering = false
				message["previewRevision"] = float64(a.revision)
				if err := a.sampleWhiteBalance(message); err != nil {
					t.Fatal(err)
				}
				a.workers.Wait()
				a.rendering = false
				w, _ := a.ui[style]["whiteBalanceWarmth"].(float64)
				tint, _ := a.ui[style]["whiteBalanceTint"].(float64)
				result, err := a.renderedColor(a.job("", clone(a.recipes[style]), true), whiteBalance{Warmth: w, Tint: tint}, x, y)
				if err != nil {
					t.Fatal(err)
				}
				return spread(result)
			}
			old := pick()
			message["x"], message["y"] = x, y
			started := time.Now()
			now := pick()
			elapsed += time.Since(started)
			delete(message, "x")
			t.Logf("%s %s 取樣處三色差 %.1f → 一次求解 %.1f → 複查 %.1f", filepath.Base(path), style, spread(rgb), old, now)
			if now > old+1.5 {
				t.Errorf("複查後變差")
			}
			before, direct, after, worst, count = before+spread(rgb), direct+old, after+now, max(worst, now), count+1
		}
	}
	t.Logf("平均 %.1f → %.1f → %.1f，最差 %.1f，每次約 %v（含重新預覽）", before/count, direct/count, after/count, worst, elapsed/time.Duration(count))
}

func (a *App) resetStyleForTest(style string) error {
	a.mu.Lock()
	defer a.mu.Unlock()
	a.selected, a.selectedCustom = style, ""
	fields := recipeFields(a.recipes[style])
	fields["whiteBalanceWarmth"], fields["whiteBalanceTint"] = 0., 0.
	a.recipes[style] = withFields(a.recipes[style], fields)
	a.ui[style]["whiteBalanceWarmth"], a.ui[style]["whiteBalanceTint"] = 0., 0.
	_, err := json.Marshal(fields)
	return err
}

// 找一塊平坦、亮度中等且略帶偏色的地方，如同使用者會選的灰色。
func neutralCandidate(picture image.Image) (x, y float64, rgb [3]float64, ok bool) {
	b := picture.Bounds()
	for step := 0; step < 6000; step++ {
		px, py := 8+(step*7919)%(b.Dx()-16), 8+(step*104729/7)%(b.Dy()-16)
		var sum, low, high [3]float64
		low = [3]float64{1, 1, 1}
		for j := -2; j < 3; j++ {
			for i := -2; i < 3; i++ {
				r, g, bl, _ := picture.At(b.Min.X+px+i, b.Min.Y+py+j).RGBA()
				for c, v := range [3]uint32{r, g, bl} {
					f := float64(v) / 65535
					sum[c] += f / 25
					low[c], high[c] = min(low[c], f), max(high[c], f)
				}
			}
		}
		mean, spread := (sum[0]+sum[1]+sum[2])/3, max(sum[0], sum[1], sum[2])-min(sum[0], sum[1], sum[2])
		flat := max(high[0]-low[0], high[1]-low[1], high[2]-low[2]) < .07
		if flat && mean > .3 && mean < .8 && spread > .05 && spread < .17 {
			return (float64(px) + .5) / float64(b.Dx()), (float64(py) + .5) / float64(b.Dy()), sum, true
		}
	}
	return
}
