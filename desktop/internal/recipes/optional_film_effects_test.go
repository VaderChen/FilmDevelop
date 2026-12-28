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
	for key, stored := range map[string]string{"grainLayering": "grain_layering", "interimageAmount": "interimage_amount", "halationRing": "halation_ring"} {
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
