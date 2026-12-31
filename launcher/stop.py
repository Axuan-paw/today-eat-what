"""停止由 launcher.py 启动的后端/前端进程。"""

from __future__ import annotations

import ctypes
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
PID_FILE = ROOT / "data" / "pids.json"


def kill_tree(pid: int) -> None:
    flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    subprocess.run(
        ["taskkill", "/PID", str(pid), "/T", "/F"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        creationflags=flags,
        check=False,
    )


def notify(msg: str, icon: int = 0x40) -> None:
    try:
        print(msg)
        return
    except Exception:
        pass
    try:
        ctypes.windll.user32.MessageBoxW(0, msg, "今天吃什么", icon)
    except Exception:
        pass


def main() -> int:
    if not PID_FILE.exists():
        notify("没有找到由启动器启动的服务（可能尚未启动，或已经停止）。")
        return 0

    try:
        data = json.loads(PID_FILE.read_text(encoding="utf-8"))
    except Exception:
        data = {}

    stopped = 0
    for key in ("backend_pid", "frontend_pid"):
        pid = data.get(key)
        if isinstance(pid, int) and pid > 0:
            kill_tree(pid)
            stopped += 1
    try:
        PID_FILE.unlink(missing_ok=True)
    except Exception:
        pass

    msg = f"已停止今天吃什么的服务（进程数：{stopped}）。"
    notify(msg)
    return 0


if __name__ == "__main__":
    sys.exit(main())
