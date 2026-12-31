package engine

import (
	"errors"
	"fmt"
	"io/fs"
	"path/filepath"
)

// 使用者能自行處理的寫入失敗：保留原始錯誤供判斷，但只顯示原因與作法，不顯示暫存路徑與系統錯誤原文。
type writeError struct {
	message string
	cause   error
}

func (e *writeError) Error() string { return e.message }
func (e *writeError) Unwrap() error { return e.cause }

func describeDiskFull(err error) error {
	if err == nil {
		return nil
	}
	var native *NativeError
	full := errors.As(err, &native) && native.Code == "diskFull"
	for _, code := range diskFullErrors {
		full = full || errors.Is(err, code)
	}
	if !full {
		return err
	}
	return &writeError{"磁碟空間不足。請清出空間，或改用其他位置。", err}
}

// DescribeWriteError 說明無法在指定資料夾建立檔案的原因。
func DescribeWriteError(err error, directory string) error {
	denied := errors.Is(err, fs.ErrPermission)
	for _, code := range readOnlyErrors {
		denied = denied || errors.Is(err, code)
	}
	if denied {
		return &writeError{fmt.Sprintf("無法寫入「%s」。請確認資料夾權限，或改用其他位置。", filepath.Base(directory)), err}
	}
	return describeDiskFull(err)
}
