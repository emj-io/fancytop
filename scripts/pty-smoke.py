#!/usr/bin/env python3
"""Run fancytop in a pseudo-terminal and check it quits and restores the terminal on each signal,
and that it doesn't outlive a terminal that closes.

usage: scripts/pty-smoke.py target/release/fancytop
"""
import os
import pty
import select
import signal
import sys
import time

ALT_SCREEN_OFF = b"\x1b[?1049l"
MOUSE_OFF = b"\x1b[?1000l"


def run(binary, how):
    pid, fd = pty.fork()
    if pid == 0:
        os.execv(binary, [binary])
    time.sleep(2)
    if how == "q":
        os.write(fd, b"q")
    elif how == "ctrl-c":
        os.write(fd, b"\x03")
    else:
        os.kill(pid, getattr(signal, how))
    out = b""
    end = time.time() + 5
    while time.time() < end:
        ready, _, _ = select.select([fd], [], [], 0.2)
        if ready:
            try:
                chunk = os.read(fd, 65536)
            except OSError:
                break
            if not chunk:
                break
            out += chunk
        done, status = os.waitpid(pid, os.WNOHANG)
        if done:
            return os.waitstatus_to_exitcode(status), out
    # The pty closing ends the read loop first; give the process a moment to be reaped.
    while time.time() < end:
        done, status = os.waitpid(pid, os.WNOHANG)
        if done:
            return os.waitstatus_to_exitcode(status), out
        time.sleep(0.05)
    os.kill(pid, signal.SIGKILL)
    os.waitpid(pid, 0)
    return None, out


def close_terminal(binary, fps):
    """Close the terminal under fancytop: "ok" if it then exits by itself, without crashing."""
    pid, fd = pty.fork()
    if pid == 0:
        os.execv(binary, [binary, "--fps", fps])
    end = time.time() + 2.5  # halfway between two frames at 1 fps
    while time.time() < end:
        if select.select([fd], [], [], 0.1)[0]:
            os.read(fd, 65536)
    os.close(fd)
    end = time.time() + 6
    while time.time() < end:
        done, status = os.waitpid(pid, os.WNOHANG)
        if done:
            code = os.waitstatus_to_exitcode(status)
            return "ok" if code in (0, 1) else f"crashed ({code})"
        time.sleep(0.05)
    os.kill(pid, signal.SIGKILL)
    os.waitpid(pid, 0)
    return "still running"


failed = False
for how in ["q", "ctrl-c", "SIGINT", "SIGTERM", "SIGHUP"]:
    code, out = run(sys.argv[1], how)
    ok = code == 0 and ALT_SCREEN_OFF in out and MOUSE_OFF in out
    print(f"{how:8} exit={code} restored={ALT_SCREEN_OFF in out and MOUSE_OFF in out} {'ok' if ok else 'FAIL'}")
    failed |= not ok
# At 1 fps it is nearly always waiting for input when the terminal goes, at 30 often drawing.
for fps in ["1", "30"]:
    results = [close_terminal(sys.argv[1], fps) for _ in range(3)]
    ok = results == ["ok"] * 3
    print(f"closed at {fps} fps: {', '.join(results)} {'ok' if ok else 'FAIL'}")
    failed |= not ok
sys.exit(failed)
