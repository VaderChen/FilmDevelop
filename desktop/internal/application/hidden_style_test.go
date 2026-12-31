package application

import (
	"context"
	"encoding/json"
	"testing"
)

func TestCustomFilmFromHiddenStyleRemainsVisible(t *testing.T) {
	a := testApp(t)
	if err := a.saveFilm("舊相機配方", a.recipes["gr3-sky-orange"], ""); err != nil {
		t.Fatal(err)
	}
	id := a.customFilms[0].ID
	visible, hidden := false, false
	for _, raw := range a.stylePayloads() {
		s := raw.(object)
		if s["id"] == "gr3-sky-orange" {
			hidden = s["isHiddenFromCatalog"] == true
		}
		if s["id"] == id {
			visible = s["isHiddenFromCatalog"] == false && s["isCustom"] == true
		}
	}
	if !hidden || !visible {
		t.Fatal("隱藏相容配方與自訂底片的可見性不正確")
	}
	if err := a.selectStyle(id); err != nil {
		t.Fatal(err)
	}
	if a.selected != "gr3-sky-orange" {
		t.Fatal("自訂底片未沿用原相機配方")
	}
}

func TestMCPListsTheSameFilmsAsTheMenu(t *testing.T) {
	a := testApp(t)
	list := func() map[string]bool {
		t.Helper()
		reply, err := a.handleMCP(context.Background(), "list_styles", object{})
		if err != nil {
			t.Fatal(err)
		}
		data, _ := json.Marshal(reply)
		var result struct {
			Content []struct {
				Text string `json:"text"`
			} `json:"content"`
		}
		var body struct {
			Styles []struct {
				ID string `json:"id"`
			} `json:"styles"`
		}
		if json.Unmarshal(data, &result) != nil || len(result.Content) == 0 || json.Unmarshal([]byte(result.Content[0].Text), &body) != nil {
			t.Fatalf("回覆格式不符：%.200s", data)
		}
		ids := map[string]bool{}
		for _, style := range body.Styles {
			ids[style.ID] = true
		}
		return ids
	}
	if ids := list(); !ids["filmTriX400"] || ids["filmHP5"] || ids["gr3-sky-orange"] {
		t.Fatal("清單應只列代表款，不列相近與隱藏的底片")
	}
	if err := a.selectStyle("filmHP5"); err != nil {
		t.Fatal(err)
	}
	if !list()["filmHP5"] {
		t.Fatal("照片正在使用的底片應列在清單")
	}
	if err := a.selectStyle("filmTriX400"); err != nil {
		t.Fatal(err)
	}
	a.preferences.ShowAllFilms = true
	if ids := list(); !ids["filmHP5"] || ids["gr3-sky-orange"] {
		t.Fatal("顯示所有底片時應列出已收起的底片")
	}
}
