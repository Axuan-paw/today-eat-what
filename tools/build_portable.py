"""构建 Windows 一键启动包（便携 Python + 后端 + 前端 + 启动器）。

用法（仓库根目录）：
    backend\\.venv\\Scripts\\python.exe tools\\build_portable.py

产物：
    dist\\今天吃什么-v4.6-便携启动包\\
    dist\\今天吃什么-v4.6-便携启动包.zip

说明：不打包 backend/.env、frontend/config.local.js、截图、.tmpcheck、docs、tests、db。
"""

from __future__ import annotations

import os
import shutil
import stat
import subprocess
import sys
import time
import urllib.request
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PKG_NAME = "今天吃什么-v4.6-便携启动包"
DIST = ROOT / "dist"
OUT = DIST / PKG_NAME
ZIP_PATH = DIST / f"{PKG_NAME}.zip"
EMBED_ZIP = ROOT / ".tmpcheck" / "python-3.14.0-embed-amd64.zip"
EMBED_URLS = [
    "https://mirrors.huaweicloud.com/python/3.14.0/python-3.14.0-embed-amd64.zip",
    "https://npmmirror.com/mirrors/python/3.14.0/python-3.14.0-embed-amd64.zip",
    "https://www.python.org/ftp/python/3.14.0/python-3.14.0-embed-amd64.zip",
]


def ensure_embed_zip() -> None:
    if EMBED_ZIP.exists() and EMBED_ZIP.stat().st_size > 1_000_000:
        return
    EMBED_ZIP.parent.mkdir(parents=True, exist_ok=True)
    last_err: Exception | None = None
    for url in EMBED_URLS:
        try:
            print(f"downloading runtime: {url}")
            with urllib.request.urlopen(url, timeout=60) as resp, open(EMBED_ZIP, "wb") as fh:
                shutil.copyfileobj(resp, fh)
            if EMBED_ZIP.stat().st_size > 1_000_000:
                return
        except Exception as exc:  # noqa: BLE001
            last_err = exc
            print(f"  failed: {exc}")
    raise RuntimeError(f"unable to download Python embed zip: {last_err}")


def copy_backend() -> None:
    src = ROOT / "backend"
    dst = OUT / "app" / "backend"
    dst.mkdir(parents=True, exist_ok=True)
    for name in ("main.py", "requirements.txt", ".env.example"):
        if (src / name).exists():
            shutil.copy2(src / name, dst / name)
    for py in sorted((src / "app").rglob("*.py")):
        if "__pycache__" in py.parts:
            continue
        rel = py.relative_to(src)
        target = dst / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(py, target)


def copy_frontend() -> None:
    src = ROOT / "frontend"
    dst = OUT / "app" / "frontend"
    dst.mkdir(parents=True, exist_ok=True)
    for name in ("index.html", "config.example.js"):
        if (src / name).exists():
            shutil.copy2(src / name, dst / name)


def prepare_runtime() -> None:
    runtime = OUT / "runtime" / "python"
    runtime.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(EMBED_ZIP) as zf:
        zf.extractall(runtime)

    src_sp = ROOT / "backend" / ".venv" / "Lib" / "site-packages"
    dst_sp = runtime / "Lib" / "site-packages"
    dst_sp.mkdir(parents=True, exist_ok=True)

    def ignore(_dir: str, names: list[str]) -> set[str]:
        skipped = set()
        for n in names:
            if n == "__pycache__" or n.startswith("pip"):
                skipped.add(n)
            elif n.endswith((".pyc", ".pyo")):
                skipped.add(n)
        return skipped

    for item in src_sp.iterdir():
        if item.name == "__pycache__" or item.name.startswith("pip"):
            continue
        target = dst_sp / item.name
        if item.is_dir():
            shutil.copytree(item, target, ignore=ignore, dirs_exist_ok=True)
        elif item.name.endswith((".pyc", ".pyo")):
            continue
        else:
            shutil.copy2(item, target)

    pth_files = list(runtime.glob("python*._pth"))
    if not pth_files:
        raise RuntimeError("python*._pth not found in embeddable runtime")
    pth = pth_files[0]
    zip_name = pth.name.replace("._pth", ".zip")
    pth.write_text(
        "\n".join(
            [
                zip_name,
                ".",
                r"Lib\site-packages",
                r"..\..\app\backend",
                "import site",
                "",
            ]
        ),
        encoding="utf-8",
    )


def copy_launcher() -> None:
    src = ROOT / "launcher"
    rename = {
        "start.bat": "启动今天吃什么.bat",
        "stop.bat": "停止今天吃什么.bat",
        "create_shortcut.bat": "创建桌面快捷方式.bat",
    }
    for item in src.iterdir():
        if not item.is_file():
            continue
        if item.suffix.lower() in (".pyc", ".pyo", ".log") or item.name.startswith("."):
            continue
        target_name = rename.get(item.name, item.name)
        shutil.copy2(item, OUT / target_name)


def verify_and_zip() -> None:
    py = OUT / "runtime" / "python" / "python.exe"
    if not py.exists():
        raise RuntimeError("runtime python missing")
    chk = subprocess.run(
        [
            str(py),
            "-c",
            "import fastapi, uvicorn, pymysql, pydantic; print('RUNTIME_IMPORT_OK')",
        ],
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
    )
    print(chk.stdout.strip() or chk.stderr.strip())
    if chk.returncode != 0 or "RUNTIME_IMPORT_OK" not in chk.stdout:
        raise RuntimeError("portable runtime import check failed")

    if ZIP_PATH.exists():
        ZIP_PATH.unlink()
    with zipfile.ZipFile(ZIP_PATH, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for p in sorted(OUT.rglob("*")):
            if not p.is_file():
                continue
            rel = p.relative_to(OUT)
            if rel.parts and rel.parts[0] == "data":
                continue
            arc = f"{PKG_NAME}/{rel.as_posix()}"
            zf.write(p, arcname=arc)
    with zipfile.ZipFile(ZIP_PATH) as zf:
        names = zf.namelist()
    bad = [
        n
        for n in names
        if n.endswith(("/.env", "/config.local.js"))
        or "/截图/" in n
        or "/.tmpcheck/" in n
        or "/__pycache__/" in n
        or "/data/" in n
        or n.endswith(("/data", "/config.env"))
        or n.endswith((".pyc", ".pyo"))
    ]
    if bad:
        raise RuntimeError(f"forbidden entries in zip: {bad[:5]}")
    total = sum(p.stat().st_size for p in OUT.rglob("*") if p.is_file())
    print(f"package_dir={OUT} files={len(names)} dir_mb={total / 1024 / 1024:.1f} zip_mb={ZIP_PATH.stat().st_size / 1024 / 1024:.1f}")


def remove_tree(path: Path) -> None:
    """Windows 下偶尔遇到只读/占用文件，重试清理。"""
    if not path.exists():
        return
    for _ in range(5):
        try:
            for root, _dirs, files in os.walk(path):
                for name in files:
                    p = Path(root) / name
                    try:
                        os.chmod(p, stat.S_IWRITE | stat.S_IREAD)
                    except OSError:
                        pass
            shutil.rmtree(path)
            if not path.exists():
                return
        except Exception:
            time.sleep(0.3)
    try:
        shutil.rmtree(path, ignore_errors=True)
    except Exception:
        pass
    if path.exists():
        env = os.environ.copy()
        env["TARGET_PATH"] = str(path)
        subprocess.run(
            [
                "powershell.exe",
                "-NoProfile",
                "-Command",
                "Remove-Item -LiteralPath $env:TARGET_PATH -Recurse -Force -ErrorAction SilentlyContinue",
            ],
            env=env,
            check=False,
        )
    if path.exists():
        raise RuntimeError(f"failed to remove old directory: {path}")


def main() -> int:
    data_src = OUT / "data"
    data_backup = DIST / ".portable-data-backup"
    remove_tree(data_backup)
    if data_src.exists():
        shutil.copytree(data_src, data_backup)
    remove_tree(OUT)
    OUT.mkdir(parents=True, exist_ok=True)
    if data_backup.exists():
        shutil.copytree(data_backup, OUT / "data", dirs_exist_ok=True)
        remove_tree(data_backup)
    ensure_embed_zip()
    copy_backend()
    copy_frontend()
    copy_launcher()
    prepare_runtime()
    verify_and_zip()
    return 0


if __name__ == "__main__":
    sys.exit(main())
