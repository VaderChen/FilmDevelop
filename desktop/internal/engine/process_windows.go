package engine

import (
	"os/exec"
	"syscall"
)

const exportSessionSupported = false

func configureCommand(cmd *exec.Cmd) { cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true} }

func configureEngine(cmd *exec.Cmd) { configureCommand(cmd) }
