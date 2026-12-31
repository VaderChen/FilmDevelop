//go:build darwin || linux

package transfer

import (
	"os"

	"golang.org/x/sys/unix"
)

// exFAT、FAT32 與部分網路磁碟沒有「不可覆寫」的改名。先建立空目錄占住名稱（已存在就失敗），再以改名取代它：
// 系統只允許取代空目錄（os.Rename 一律拒絕，所以直接呼叫系統），別的程式在中間放進檔案時會失敗，不會覆寫。
func publishOverEmpty(from, to string) error {
	if err := os.Mkdir(to, 0700); err != nil {
		return err
	}
	if err := unix.Rename(from, to); err != nil {
		_ = os.Remove(to)
		return err
	}
	return nil
}
