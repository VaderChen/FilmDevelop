package recipes

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"

	"github.com/VaderChen/FilmDevelop/internal/contract"
)

func TestOptionalFilmEffects(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmPortra400")
	if err != nil {
		t.Fatal(err)
	}
	for key, stored := range map[string]string{"grainLayering": "grain_layering", "interimageAmount": "interimage_amount", "halationRing": "halation_ring", "tonerAmount": "toner_amount"} {
		change := func(value int) (contract.Recipe, error) {
			return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":%q,"value":%d}]`, key, value))})
		}
		if strings.Contains(string(recipe.Adjustment), stored) {
			t.Fatal("未使用的欄位不應寫入既有配方", key)
		}
		edited, err := change(60)
		if err != nil {
			t.Fatal(key, err)
		}
		fields, err := library.Project(edited)
		if err != nil || fields[key] != float64(60) {
			t.Fatal("數值未套用", key, fields[key], err)
		}
		if _, err = change(101); err == nil {
			t.Fatal("超出範圍的數值被接受", key)
		}
	}
}

func TestPrintToner(t *testing.T) {
	library, err := New()
	if err != nil {
		t.Fatal(err)
	}
	recipe, err := library.Default("filmHP5")
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(recipe); err != nil || fields["printToner"] != nil {
		t.Fatal("未使用的調色不應出現在既有配方", err)
	}
	change := func(value string) (contract.Recipe, error) {
		return library.Edit(contract.EditorRequest{Recipe: recipe, Changes: json.RawMessage(fmt.Sprintf(`[{"key":"printToner","value":%s}]`, value))})
	}
	edited, err := change(`"sepia"`)
	if err != nil {
		t.Fatal(err)
	}
	if fields, err := library.Project(edited); err != nil || fields["printToner"] != "sepia" {
		t.Fatal("調色未套用", err)
	}
	for _, value := range []string{`"copper"`, `1`} {
		if _, err := change(value); err == nil {
			t.Fatal("不支援的調色被接受", value)
		}
	}
}
