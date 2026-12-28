package storage

import (
	"os"
	"syscall"
	"time"
)

// ctime 由核心維護，任何寫入、取代或時間戳還原都會更新，應用程式無法改回；大小與修改時間則可以。
type fileStamp struct {
	device       int32
	inode        uint64
	size         int64
	mtime, ctime syscall.Timespec
}

func (s fileStamp) changed() time.Time { return time.Unix(s.ctime.Unix()) }

const mountLocal = 0x1000 // <sys/mount.h> 的 MNT_LOCAL

// 網路與 exFAT 等磁碟的 ctime 可能粗略或由修改時間代替，一律重新讀取。
func stampOf(path string, info os.FileInfo) (fileStamp, bool) {
	stat, ok := info.Sys().(*syscall.Stat_t)
	if !ok {
		return fileStamp{}, false
	}
	var volume syscall.Statfs_t
	if syscall.Statfs(path, &volume) != nil || volume.Flags&mountLocal == 0 {
		return fileStamp{}, false
	}
	name := make([]byte, 0, len(volume.Fstypename))
	for _, c := range volume.Fstypename {
		if c == 0 {
			break
		}
		name = append(name, byte(c))
	}
	if string(name) != "apfs" && string(name) != "hfs" {
		return fileStamp{}, false
	}
	return fileStamp{stat.Dev, stat.Ino, stat.Size, stat.Mtimespec, stat.Ctimespec}, true
}
