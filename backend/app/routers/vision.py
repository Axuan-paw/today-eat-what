"""V3.0 M3-g：图片识别路由 POST /api/vision/parse

入参 {image_base64, mime}（也兼容带 data:image/...;base64, 前缀的写法）：
- base64 可解码、解码后 ≤5MB、mime 必须是 image/*，否则 4xx + 中文 detail
- 不落盘原图；只把 data URI 交给视觉模型，不写日志/数据库
- 调 llm.complete_vision_json（统一治理：超时 30s/重试/限流/llm_call_log purpose=vision）
- 解析校验后返回 {items:[{name, price, note}], scene, source, note?}；最多 12 道
- 模型不可用/返回异常时降级为空结果（source=rule + 中文 note），由前端提示用户手动输入
- mock（LLM_PROVIDER=mock）：返回 [{"name":"示例菜","price":25}] / scene="外卖截图"
"""

from __future__ import annotations

import base64
import binascii
from typing import Any

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from .. import llm, prompts

router = APIRouter(prefix="/api/vision", tags=["vision"])

MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_ITEMS = 12


class VisionParseRequest(BaseModel):
    image_base64: str
    mime: str


def _validate_image(image_base64: str, mime: str) -> tuple[bytes, str]:
    """校验并解码图片，返回 (bytes, 纯 base64)；不合法抛 HTTPException(4xx)。"""
    mime = (mime or "").strip().lower()
    if not mime.startswith("image/") or len(mime) > 60:
        raise HTTPException(status_code=400, detail="只支持 image/* 类型的图片")
    raw = (image_base64 or "").strip()
    if not raw:
        raise HTTPException(status_code=400, detail="图片内容为空（image_base64 不能为空）")
    # 兼容前端直接传 data URI 的情况
    if raw.startswith("data:"):
        head, sep, body = raw.partition(",")
        if not sep or ";base64" not in head:
            raise HTTPException(status_code=400, detail="图片 data URI 格式不正确")
        raw = body.strip()
        head_mime = head[5:].split(";", 1)[0].strip().lower()
        if head_mime and not head_mime.startswith("image/"):
            raise HTTPException(status_code=400, detail="只支持 image/* 类型的图片")
    if len(raw) > (MAX_IMAGE_BYTES * 4 // 3) + 1024:
        raise HTTPException(status_code=413, detail="图片不能超过 5MB，请压缩后再上传")
    try:
        data = base64.b64decode(raw, validate=True)
    except (binascii.Error, ValueError):
        raise HTTPException(status_code=400, detail="图片 base64 无法解码") from None
    if not data:
        raise HTTPException(status_code=400, detail="图片内容为空")
    if len(data) > MAX_IMAGE_BYTES:
        raise HTTPException(status_code=413, detail="图片不能超过 5MB，请压缩后再上传")
    if not _looks_like_image(data):
        raise HTTPException(status_code=400, detail="图片内容不是支持的格式（支持 PNG/JPEG/WebP/GIF/BMP）")
    return data, raw


def _looks_like_image(data: bytes) -> bool:
    """按文件头校验常见图片格式，避免把改了 mime 的任意文本当图片发给视觉模型。"""
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return True
    if data.startswith(b"\xff\xd8\xff"):
        return True
    if data.startswith((b"GIF87a", b"GIF89a")):
        return True
    if len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return True
    if data.startswith(b"BM"):
        return True
    return False


def _clean_price(value: Any) -> float | None:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    price = float(value)
    if price < 0 or price > 100000:
        return None
    return round(price, 2)


def _clean_result(data: Any) -> tuple[list[dict], str]:
    """把模型 JSON 收敛成安全结构：非法条目丢弃，字段截断。"""
    if not isinstance(data, dict):
        return [], ""
    items_out: list[dict] = []
    raw_items = data.get("items")
    if isinstance(raw_items, list):
        for raw in raw_items:
            if len(items_out) >= MAX_ITEMS:
                break
            if not isinstance(raw, dict):
                continue
            name = raw.get("name")
            if not isinstance(name, str):
                continue
            name = " ".join(name.split())[:30].strip()
            if not name:
                continue
            note = raw.get("note")
            note = " ".join(note.split())[:30].strip() if isinstance(note, str) else ""
            items_out.append(
                {
                    "name": name,
                    "price": _clean_price(raw.get("price")),
                    "note": note,
                }
            )
    scene = data.get("scene")
    scene = " ".join(scene.split())[:60].strip() if isinstance(scene, str) else ""
    return items_out, scene


@router.post("/parse", summary="识别外卖/菜单截图中的菜品（不落盘原图）")
def parse_vision_image(req: VisionParseRequest):
    _, pure_b64 = _validate_image(req.image_base64, req.mime)
    mime = req.mime.strip().lower()
    data_uri = f"data:{mime};base64,{pure_b64}"

    # mock 模式下按 meta 返回确定性结果；真实模式由 VISION_MODEL（缺省复用 LLM_MODEL）识别
    meta = {"items": [{"name": "示例菜", "price": 25}], "scene": "外卖截图"}
    try:
        data = llm.complete_vision_json(
            prompts.SYSTEM_VISION,
            "请识别这张图片里的菜品，按约定 JSON 输出。",
            data_uri,
            meta=meta,
            purpose="vision",
            timeout=30,
        )
    except llm.LLMError as exc:
        # 降级：空结果 + 说明；模型/网络错误不阻塞用户，前端仍可手动输入
        reason = str(exc)[:80]
        return {
            "items": [],
            "scene": "",
            "source": "rule",
            "note": f"图片识别暂不可用（{reason}），请直接输入想吃的菜名",
        }
    except Exception:
        return {
            "items": [],
            "scene": "",
            "source": "rule",
            "note": "图片识别暂不可用，请直接输入想吃的菜名",
        }

    items, scene = _clean_result(data)
    return {"items": items, "scene": scene, "source": "llm"}
