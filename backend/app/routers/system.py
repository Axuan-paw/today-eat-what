"""系统能力检查路由：GET /api/system/capabilities

返回 {gpu, vram_gb, ram_gb, ollama:{running, models}, verdict, reasons}：
- GPU：nvidia-smi（失败/不存在 → gpu=null）
- 内存：Windows GlobalMemoryStatusEx（失败 → null）
- Ollama：GET {OLLAMA_HOST}/api/tags（timeout 1.5s；失败 → running=false）
- verdict：vram_gb ≥ 6 → local_ok；有 GPU 但显存不足 → local_limited；无 GPU → cloud_only
"""

from __future__ import annotations

import ctypes
import json
import os
import shutil
import subprocess
import urllib.request

from fastapi import APIRouter

router = APIRouter(prefix="/api/system", tags=["system"])


def _detect_gpu() -> tuple[str | None, float | None]:
    """返回 (显卡名, 显存GB)；检测不到返回 (None, None)。"""
    exe = shutil.which("nvidia-smi") or "nvidia-smi"
    try:
        kwargs: dict = {}
        if os.name == "nt":
            kwargs["creationflags"] = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        out = subprocess.run(
            [exe, "--query-gpu=name,memory.total", "--format=csv,noheader,nounits"],
            capture_output=True,
            text=True,
            timeout=3,
            **kwargs,
        )
        if out.returncode != 0:
            return None, None
        lines = [ln.strip() for ln in (out.stdout or "").splitlines() if ln.strip()]
        if not lines:
            return None, None
        first = lines[0].split(",")
        name = first[0].strip() if first else ""
        vram_gb = None
        if len(first) >= 2:
            try:
                vram_gb = round(float(first[1].strip()) / 1024.0, 1)
            except ValueError:
                vram_gb = None
        return (name or None), vram_gb
    except Exception:
        return None, None


def _detect_ram_gb() -> float | None:
    """总内存（GB）：Windows 用 GlobalMemoryStatusEx；其他系统尝试 /proc/meminfo。"""
    try:
        if os.name == "nt":
            class MEMORYSTATUSEX(ctypes.Structure):
                _fields_ = [
                    ("dwLength", ctypes.c_ulong),
                    ("dwMemoryLoad", ctypes.c_ulong),
                    ("ullTotalPhys", ctypes.c_ulonglong),
                    ("ullAvailPhys", ctypes.c_ulonglong),
                    ("ullTotalPageFile", ctypes.c_ulonglong),
                    ("ullAvailPageFile", ctypes.c_ulonglong),
                    ("ullTotalVirtual", ctypes.c_ulonglong),
                    ("ullAvailVirtual", ctypes.c_ulonglong),
                    ("ullAvailExtendedVirtual", ctypes.c_ulonglong),
                ]

            stat = MEMORYSTATUSEX()
            stat.dwLength = ctypes.sizeof(MEMORYSTATUSEX)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(stat)):
                return round(stat.ullTotalPhys / (1024 ** 3), 1)
            return None
        with open("/proc/meminfo", "r", encoding="utf-8") as fh:
            for line in fh:
                if line.startswith("MemTotal:"):
                    kb = float(line.split()[1])
                    return round(kb / (1024 ** 2), 1)
    except Exception:
        return None
    return None


def _detect_ollama() -> dict:
    """检测本地 Ollama 是否在跑，以及已拉取的模型名列表。"""
    host = (os.environ.get("OLLAMA_HOST") or "http://127.0.0.1:11434").rstrip("/")
    if not host.startswith("http"):
        host = "http://" + host
    try:
        req = urllib.request.Request(host + "/api/tags", method="GET")
        with urllib.request.urlopen(req, timeout=1.5) as resp:
            data = json.loads(resp.read().decode("utf-8", errors="replace"))
        models = []
        for item in (data.get("models") or []):
            if isinstance(item, dict):
                name = item.get("name") or item.get("model")
                if name:
                    models.append(str(name))
        return {"running": True, "models": models}
    except Exception:
        return {"running": False, "models": []}


@router.get("/capabilities", summary="本机能力检查（GPU/内存/Ollama → 本地/云端结论）")
def capabilities():
    gpu, vram_gb = _detect_gpu()
    ram_gb = _detect_ram_gb()
    ollama = _detect_ollama()

    reasons: list[str] = []
    if gpu and vram_gb is not None and vram_gb >= 6:
        verdict = "local_ok"
        reasons.append(f"显存 {vram_gb}GB，可跑 7B-Q4 本地模型")
    elif gpu:
        verdict = "local_limited"
        if vram_gb is None:
            reasons.append("检测到 NVIDIA GPU，但未能读取显存；本地可跑小模型或改用云端")
        else:
            reasons.append(f"显存仅 {vram_gb}GB，本地可跑小参数模型或较慢，建议云端")
    else:
        verdict = "cloud_only"
        reasons.append("未检测到 NVIDIA GPU，可切云端；CPU 也能跑但较慢")

    if ram_gb is not None and ram_gb < 8 and verdict == "local_ok":
        reasons.append(f"内存 {ram_gb}GB 偏小，跑本地模型可能吃紧")
    if ollama.get("running"):
        n = len(ollama.get("models") or [])
        reasons.append(f"检测到 Ollama 正在运行（已拉取 {n} 个模型）")
    else:
        reasons.append("未检测到本地 Ollama 服务（可选：装了 Ollama 后可切本地模型）")

    return {
        "gpu": gpu,
        "vram_gb": vram_gb,
        "ram_gb": ram_gb,
        "ollama": ollama,
        "verdict": verdict,
        "reasons": reasons,
    }
