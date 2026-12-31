package engine

import "golang.org/x/sys/windows"

var diskFullErrors = []error{windows.ERROR_DISK_FULL, windows.ERROR_HANDLE_DISK_FULL}
var readOnlyErrors = []error{windows.ERROR_WRITE_PROTECT}
