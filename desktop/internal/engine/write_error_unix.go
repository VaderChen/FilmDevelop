//go:build !windows

package engine

import "syscall"

var diskFullErrors = []error{syscall.ENOSPC, syscall.EDQUOT}
var readOnlyErrors = []error{syscall.EROFS}
