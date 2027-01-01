package recipes

import (
	"encoding/json"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestDateSourceDefaults(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	edit := func(from contract.Recipe, changes string) contract.Recipe {
		t.Helper()
		result, err := library.Edit(contract.EditorRequest{Recipe: from, Changes: json.RawMessage(changes)})
		if err != nil {
			t.Fatal(err)
		}
		return result
	}
	source := func(r contract.Recipe) any {
		t.Helper()
		fields, err := library.Project(r)
		if err != nil {
			t.Fatal(err)
		}
		return fields["dateSource"]
	}
	if source(recipe) != nil || source(edit(recipe, `[{"key":"frameEnabled","value":true}]`)) != nil {
		t.Fatal("沒有使用日期的配方不應出現日期來源")
	}
	on := edit(recipe, `[{"key":"dateEnabled","value":true}]`)
	if source(on) != "captured" {
		t.Fatal("新開啟的日期印字未採用拍攝日期")
	}
	if normalized, err := library.Normalize(on); err != nil || source(normalized) != "captured" {
		t.Fatal("正規化遺失日期來源", err)
	}
	today := edit(on, `[{"key":"dateSource","value":"today"}]`)
	if again := edit(edit(today, `[{"key":"dateEnabled","value":false}]`), `[{"key":"dateEnabled","value":true}]`); source(again) != "today" {
		t.Fatal("重新開啟日期改掉了使用者的選擇")
	}
	if source(edit(recipe, `[{"key":"dateSource","value":"today"},{"key":"dateEnabled","value":true}]`)) != "today" {
		t.Fatal("同一批指定的日期來源被覆寫")
	}
	// 先前已開啟日期的照片沒有這個欄位，調整其他項目時仍印處理當天。
	var fields object
	_ = json.Unmarshal(recipe.Adjustment, &fields)
	fields["dateEnabled"] = true
	saved := recipe
	saved.Adjustment, _ = json.Marshal(fields)
	if source(edit(saved, `[{"key":"frameStyle","value":"film35"},{"key":"dateStyle","value":"dateBack"}]`)) != nil {
		t.Fatal("舊照片的日期來源被改動")
	}
	if _, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"dateSource","value":"modified"}]`)}); err == nil {
		t.Fatal("未知的日期來源被接受")
	}
}
