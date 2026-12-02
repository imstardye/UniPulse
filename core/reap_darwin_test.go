package core

import (
	"os"
	"os/exec"
	"path/filepath"
	"syscall"
	"testing"
	"time"

	"golang.org/x/sys/unix"
)

const reapHelperEnv = "UNIPULSE_REAP_HELPER_SLEEP"

func TestReapHelperProcess(t *testing.T) {
	sleep := os.Getenv(reapHelperEnv)
	if sleep == "" {
		t.Skip("runs only as a child of the reap tests")
	}
	duration, _ := time.ParseDuration(sleep)
	time.Sleep(duration)
	os.Exit(0)
}

func startReapChild(t *testing.T, name string, sleep time.Duration) int {
	t.Helper()
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	named := filepath.Join(t.TempDir(), name)
	if err := os.Link(self, named); err != nil {
		t.Fatal(err)
	}
	cmd := exec.Command(named, "-test.run=^TestReapHelperProcess$")
	cmd.Env = append(os.Environ(), reapHelperEnv+"="+sleep.String())
	if err := cmd.Start(); err != nil {
		t.Fatal(err)
	}
	return cmd.Process.Pid
}

func TestReapChildrenTakesOnlyNamedChildren(t *testing.T) {
	exited := startReapChild(t, "reap-exited", 0)
	other := startReapChild(t, "reap-other", 0)
	t.Cleanup(func() { _, _ = syscall.Wait4(other, nil, 0, nil) })
	deadline := time.Now().Add(10 * time.Second)
	for !isReapZombie(t, exited) || !isReapZombie(t, other) {
		if time.Now().After(deadline) {
			t.Fatal("children did not exit")
		}
		time.Sleep(10 * time.Millisecond)
	}
	reapChildren("reap-exited")
	for syscall.Kill(exited, 0) == nil {
		if time.Now().After(deadline) {
			t.Fatal("named child was not reaped")
		}
		time.Sleep(10 * time.Millisecond)
	}
	if syscall.Kill(other, 0) != nil {
		t.Fatal("child with another name was reaped")
	}
}

func isReapZombie(t *testing.T, pid int) bool {
	t.Helper()
	proc, err := unix.SysctlKinfoProc("kern.proc.pid", pid)
	if err != nil {
		t.Fatal(err)
	}
	return proc.Proc.P_stat == 5
}
