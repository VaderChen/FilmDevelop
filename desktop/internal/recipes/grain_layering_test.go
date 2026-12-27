package recipes

import (
	"encoding/json"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestGrainLayeringIsOptional(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	if strings.Contains(string(recipe.Adjustment), "grain_layering") {
		t.Fatal("未使用的分層不應寫入既有配方")
	}
	edited, err := library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"grainLayering","value":60}]`)})
	if err != nil {
		t.Fatal(err)
	}
	fields, err := library.Project(edited)
	if err != nil || fields["grainLayering"] != float64(60) {
		t.Fatal("分層未套用", fields["grainLayering"], err)
	}
	if _, err = library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(`[{"key":"grainLayering","value":101}]`)}); err == nil {
		t.Fatal("超出範圍的分層被接受")
	}
}
