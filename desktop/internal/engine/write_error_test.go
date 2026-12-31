package engine

import (
	"errors"
	"fmt"
	"io/fs"
	"strings"
	"testing"
)

func TestWriteErrorsExplainWhatToDo(t *testing.T) {
	for _, cause := range append([]error{&NativeError{Code: "diskFull", Message: "磁碟已滿"}}, diskFullErrors...) {
		wrapped := &fs.PathError{Op: "write", Path: "/照片/.filmdevelop-work-1/source.cr3", Err: cause}
		err := describeDiskFull(fmt.Errorf("寫入 EXIF 失敗：%w", wrapped))
		if !strings.HasPrefix(err.Error(), "磁碟空間不足") || strings.Contains(err.Error(), "filmdevelop") || !errors.Is(err, cause) {
			t.Fatalf("空間不足的說明不符：%v", err)
		}
	}
	for _, cause := range append([]error{fs.ErrPermission}, readOnlyErrors...) {
		if err := DescribeWriteError(&fs.PathError{Op: "mkdir", Path: "/x", Err: cause}, "/相片/輸出"); err.Error() != "無法寫入「輸出」。請確認資料夾權限，或改用其他位置。" {
			t.Fatalf("沒有權限的說明不符：%v", err)
		}
	}
	other := errors.New("無法解碼來源照片")
	if describeDiskFull(other) != other || describeDiskFull(nil) != nil {
		t.Fatal("其他錯誤應保留原樣")
	}
	if (&NativeError{Code: "decodeFailed", Message: "無法解碼來源照片"}).Error() != "無法解碼來源照片" || (&NativeError{Code: "x"}).Error() != "x" {
		t.Fatal("引擎錯誤應只顯示說明")
	}
}
