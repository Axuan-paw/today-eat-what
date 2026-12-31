"""今天吃什么 · 便携启动器（Windows）

功能：
- 读取本地私有配置（包目录下 data\\config.env，首次运行弹配置向导）
- 启动后端（uvicorn :8000）与前端静态服务（:5173）
- 健康检查通过后自动打开浏览器
- 记录 PID，供 stop.py 停止本启动器拉起的进程
"""

from __future__ import annotations

import ctypes
import json
import os
import socket
import subprocess
import sys
import time
import urllib.request
import webbrowser
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BACKEND = ROOT / "app" / "backend"
FRONTEND = ROOT / "app" / "frontend"
PYTHON = ROOT / "runtime" / "python" / "python.exe"
PYTHONW = ROOT / "runtime" / "python" / "pythonw.exe"

LOCALAPPDATA = Path(os.environ.get("LOCALAPPDATA") or (Path.home() / "AppData" / "Local"))
DATA_DIR = ROOT / "data"
CONFIG_FILE = DATA_DIR / "config.env"
LOGS = DATA_DIR / "logs"
PID_FILE = DATA_DIR / "pids.json"

HOST = "127.0.0.1"
BACKEND_PORT = 8000
FRONTEND_PORT = 5173
HEALTH_URL = f"http://{HOST}:{BACKEND_PORT}/api/health"
FRONTEND_URL = f"http://{HOST}:{FRONTEND_PORT}/index.html"
DB_KEYS = ("DB_HOST", "DB_PORT", "DB_USER", "DB_PASSWORD", "DB_NAME")


def log(message: str) -> None:
    try:
        LOGS.mkdir(parents=True, exist_ok=True)
        with open(LOGS / "launcher.log", "a", encoding="utf-8") as fh:
            fh.write(f"[{datetime.now():%Y-%m-%d %H:%M:%S}] {message}\n")
    except Exception:
        pass


def show_error(message: str) -> None:
    try:
        ctypes.windll.user32.MessageBoxW(0, message, "今天吃什么 · 启动失败", 0x10)
    except Exception:
        pass


def read_env_file(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.exists():
        return values
    for raw in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, _, val = line.partition("=")
        values[key.strip()] = val.strip().strip('"').strip("'")
    return values


def find_config() -> Path | None:
    candidates = []
    override = os.environ.get("TODAY_EAT_ENV", "").strip()
    if override:
        candidates.append(Path(override))
    candidates.extend([CONFIG_FILE, ROOT / "config.env"])
    for path in candidates:
        if path.exists():
            return path
    return None


def ensure_config() -> Path | None:
    path = find_config()
    if path:
        return path
    setup_script = ROOT / "setup_env.ps1"
    if setup_script.exists():
        try:
            subprocess.run(
                [
                    "powershell.exe",
                    "-NoProfile",
                    "-ExecutionPolicy",
                    "Bypass",
                    "-STA",
                    "-File",
                    str(setup_script),
                ],
                cwd=str(ROOT),
                check=False,
            )
        except Exception as exc:
            log(f"setup_env failed: {exc}")
    return find_config()


def port_open(port: int, timeout: float = 0.6) -> bool:
    try:
        with socket.create_connection((HOST, port), timeout=timeout):
            return True
    except OSError:
        return False


def health_ok(timeout: float = 1.5) -> bool:
    try:
        with urllib.request.urlopen(HEALTH_URL, timeout=timeout) as resp:
            return resp.status == 200
    except Exception:
        return False


def open_browser() -> bool:
    """显式拉起 Edge/Chrome/Firefox，失败再退回系统关联；避免 os.startfile 静默失败。"""
    candidates: list[tuple[str, list[str]]] = []
    override = os.environ.get("TODAY_EAT_BROWSER", "").strip()
    if override:
        candidates.append((override, ["--new-window", FRONTEND_URL]))
    for base in (os.environ.get("ProgramFiles(x86)", ""), os.environ.get("ProgramFiles", "")):
        if not base:
            continue
        candidates.append((str(Path(base) / "Microsoft" / "Edge" / "Application" / "msedge.exe"), ["--new-window", FRONTEND_URL]))
        candidates.append((str(Path(base) / "Google" / "Chrome" / "Application" / "chrome.exe"), ["--new-window", FRONTEND_URL]))
    for base in (os.environ.get("ProgramFiles", ""), os.environ.get("ProgramFiles(x86)", "")):
        if not base:
            continue
        candidates.append((str(Path(base) / "Mozilla Firefox" / "firefox.exe"), ["-new-window", FRONTEND_URL]))

    tried: list[str] = []
    for exe, args in candidates:
        if not exe or not Path(exe).exists():
            continue
        try:
            flags = 0
            for name in ("DETACHED_PROCESS", "CREATE_NEW_PROCESS_GROUP"):
                flags |= getattr(subprocess, name, 0)
            proc = subprocess.Popen(
                [exe, *args],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                creationflags=flags,
            )
            log(f"browser launched: {Path(exe).name} pid={proc.pid}")
            return True
        except Exception as exc:  # noqa: BLE001
            tried.append(f"{Path(exe).name}: {exc}")

    try:
        os.startfile(FRONTEND_URL)  # type: ignore[attr-defined]
        log("browser launched via os.startfile")
        return True
    except Exception as exc:  # noqa: BLE001
        tried.append(f"os.startfile: {exc}")
    try:
        if webbrowser.open(FRONTEND_URL, new=2):
            log("browser launched via webbrowser")
            return True
    except Exception as exc:  # noqa: BLE001
        tried.append(f"webbrowser: {exc}")

    log("browser open failed: " + " | ".join(tried))
    show_error(
        "服务已启动，但没能自动打开浏览器。\n"
        f"请手动访问：\n{FRONTEND_URL}\n\n"
        f"（日志：{LOGS / 'launcher.log'}）"
    )
    return False


def kill_tree(pid: int) -> None:
    flags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
    try:
        subprocess.run(
            ["taskkill", "/PID", str(pid), "/T", "/F"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            creationflags=flags,
            check=False,
        )
    except Exception:
        pass


def stop_stale_from_pidfile() -> None:
    if not PID_FILE.exists():
        return
    try:
        data = json.loads(PID_FILE.read_text(encoding="utf-8"))
        for key in ("backend_pid", "frontend_pid"):
            pid = data.get(key)
            if isinstance(pid, int) and pid > 0:
                kill_tree(pid)
        PID_FILE.unlink(missing_ok=True)
        time.sleep(0.8)
    except Exception:
        try:
            PID_FILE.unlink(missing_ok=True)
        except Exception:
            pass


def tail_log(path: Path, limit: int = 1200) -> str:
    try:
        text = path.read_text(encoding="utf-8", errors="replace")
        return text[-limit:].strip()
    except Exception:
        return ""


def start_processes(env: dict[str, str]) -> tuple[subprocess.Popen, subprocess.Popen]:
    LOGS.mkdir(parents=True, exist_ok=True)
    flags = 0
    for name in ("CREATE_NO_WINDOW", "CREATE_NEW_PROCESS_GROUP"):
        flags |= getattr(subprocess, name, 0)

    backend_log = open(LOGS / "backend.log", "ab", buffering=0)
    frontend_log = open(LOGS / "frontend.log", "ab", buffering=0)

    backend = subprocess.Popen(
        [
            str(PYTHON),
            "-m",
            "uvicorn",
            "main:app",
            "--host",
            HOST,
            "--port",
            str(BACKEND_PORT),
        ],
        cwd=str(BACKEND),
        env=env,
        stdin=subprocess.DEVNULL,
        stdout=backend_log,
        stderr=subprocess.STDOUT,
        creationflags=flags,
    )

    frontend = subprocess.Popen(
        [
            str(PYTHON),
            "-m",
            "http.server",
            str(FRONTEND_PORT),
            "--bind",
            HOST,
            "--directory",
            str(FRONTEND),
        ],
        cwd=str(ROOT),
        env=env,
        stdin=subprocess.DEVNULL,
        stdout=frontend_log,
        stderr=subprocess.STDOUT,
        creationflags=flags,
    )
    return backend, frontend


def main() -> int:
    log("launcher start")
    no_browser = "--no-browser" in sys.argv[1:]

    if health_ok() and port_open(FRONTEND_PORT):
        log("existing service healthy")
        if not no_browser:
            open_browser()
        return 0

    if PID_FILE.exists():
        stop_stale_from_pidfile()

    if not PYTHON.exists():
        show_error(f"启动包缺少运行环境文件：\n{PYTHON}\n请重新解压完整的启动包。")
        return 1
    if not (BACKEND / "main.py").exists() or not (FRONTEND / "index.html").exists():
        show_error("启动包内应用文件不完整，请重新解压完整的启动包。")
        return 1

    config_path = ensure_config()
    if config_path is None:
        show_error(
            "还没有完成首次数据库配置。\n\n"
            "请重新双击快捷方式，在弹出的窗口中填写 MySQL 连接信息；\n"
            "数据库需已导入本项目 SQL（见源码包 README）。"
        )
        return 1

    cfg = read_env_file(config_path)
    if not cfg.get("DB_NAME"):
        show_error(f"配置文件不完整：{config_path}\n请删除该文件后重新启动，按提示重新填写。")
        return 1

    env = os.environ.copy()
    for key in DB_KEYS:
        if key in cfg:
            env[key] = cfg[key]
    env["PYTHONUTF8"] = "1"
    env["PYTHONIOENCODING"] = "utf-8"

    if port_open(BACKEND_PORT):
        show_error(
            f"端口 {BACKEND_PORT} 已被其他程序占用，无法启动后端。\n"
            f"请先关闭占用该端口的程序，或运行“停止今天吃什么.bat”后重试。"
        )
        return 1
    if port_open(FRONTEND_PORT):
        show_error(
            f"端口 {FRONTEND_PORT} 已被其他程序占用，无法启动页面服务。\n"
            f"请先关闭占用该端口的程序后重试。"
        )
        return 1

    backend = None
    frontend = None
    try:
        backend, frontend = start_processes(env)

        ready = False
        deadline = time.time() + 30
        while time.time() < deadline:
            if health_ok():
                ready = True
                break
            if backend.poll() is not None:
                break
            time.sleep(0.5)

        if not ready:
            detail = tail_log(LOGS / "backend.log")
            log("backend not ready")
            if backend.poll() is None:
                kill_tree(backend.pid)
            if frontend.poll() is None:
                kill_tree(frontend.pid)
            show_error(
                "后端启动失败，请确认：\n"
                "1. MySQL 服务已启动，数据库连接配置正确；\n"
                "2. 首次配置填写的用户名/密码可登录数据库。\n\n"
                f"日志位置：{LOGS / 'backend.log'}\n"
                + (f"\n最近日志：\n{detail}" if detail else "")
            )
            return 1

        front_ready = False
        deadline = time.time() + 12
        while time.time() < deadline:
            if port_open(FRONTEND_PORT):
                front_ready = True
                break
            if frontend.poll() is not None:
                break
            time.sleep(0.3)

        if not front_ready:
            log("frontend not ready")
            kill_tree(backend.pid)
            if frontend.poll() is None:
                kill_tree(frontend.pid)
            show_error(f"页面服务启动失败。\n日志位置：{LOGS / 'frontend.log'}")
            return 1

        PID_FILE.write_text(
            json.dumps(
                {
                    "backend_pid": backend.pid,
                    "frontend_pid": frontend.pid,
                    "started_at": datetime.now().isoformat(timespec="seconds"),
                },
                ensure_ascii=False,
                indent=2,
            ),
            encoding="utf-8",
        )
        log(f"started backend={backend.pid} frontend={frontend.pid}")
        if not no_browser:
            open_browser()
        return 0
    except Exception as exc:
        log(f"launcher exception: {exc!r}")
        if backend is not None and backend.poll() is None:
            kill_tree(backend.pid)
        if frontend is not None and frontend.poll() is None:
            kill_tree(frontend.pid)
        show_error(f"启动过程中出现异常：\n{exc}\n\n日志位置：{LOGS}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
