//go:build !windows

package engine

import (
	"os"
	"os/exec"
)

// macOS 引擎可連續匯出；Windows 引擎仍為每張照片啟動獨立程序。
const exportSessionSupported = true

func configureCommand(*exec.Cmd) {}

// macOS 的配置器預設會保留已釋放的大型區塊，解碼後約有 170 MiB 不會歸還，直到程序結束。
// 這是系統未列入說明的設定；若日後失效，只會回到原本的記憶體用量，不影響成品。
func configureEngine(cmd *exec.Cmd) {
	configureCommand(cmd)
	if cmd.Env == nil {
		cmd.Env = os.Environ()
	}
	cmd.Env = append(cmd.Env, "MallocLargeCache=0")
}
