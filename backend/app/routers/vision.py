"""V3.0 M3-g：图片识别路由 POST /api/vision/parse

入参 {image_base64, mime}（也兼容带 data:image/...;base64, 前缀的写法）：
- base64 可解码、解码后 ≤5MB、mime 必须是 image/*，否则 4xx + 中文 detail
- 不落盘原图；只把 data URI 交给视觉模型，不写日志/数据库
- 调 llm.complete_vision_json（统一治理：超时 30s/重试/限流/llm_call_log purpose=vision）
- 视觉只走云端 OpenAI 兼容 API：未配置视觉模型/Key、或视觉 Provider 指向本地 Ollama 时，
  直接返回明确中文提示 + 空 items（source=rule），不编造结果、不 500
- 解析校验后返回 {items:[{name, price, note}], scene, source, note?}；最多 12 道
- 模型不可用/返回异常时降级为空结果（source=rule + 中文 note），由前端提示用户手动输入
- mock（LLM_PROVIDER=mock）：返回 [{"name":"示例菜","price":25}] / scene="外卖截图"
"""

from __future__ import annotations

import base64
import binascii
import re
from typing import Any

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

from .. import llm, prompts, settings

router = APIRouter(prefix="/api/vision", tags=["vision"])

MAX_IMAGE_BYTES = 5 * 1024 * 1024
MAX_ITEMS = 12

# 常见非菜品/界面/促销词：模型偶尔会把它们当菜名返回，后端再兜底过滤一次
_JUNK_WORDS = {
    "首页", "外卖", "我的", "搜索", "购物车", "消息", "推荐", "关注", "全部", "筛选",
    "去使用", "去开卡", "立即购买", "加入购物车", "到手价", "月卡价", "一口价", "起送价",
    "优惠券", "满减", "超级餐补券", "超级吃货卡", "进店暴涨", "秒送", "自营秒送",
    "京东秒送", "淘宝闪购", "闪购", "特价", "新品", "点餐", "菜单", "店铺", "非菜品图片",
}
_STORE_NAME_RE = re.compile(r"(?:[（(][^（()）]*店[）)]$|店$|旗舰店$|广场店$)")
_TRAILING_NOISE_RE = re.compile(
    r"(?:\s*(?:月卡价|到手价|一口价|起送价|本店复购第\d+|本店热销第\d+|1份可送|减\d+(?:\.\d+)?元))*\s*$"
)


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


def _clean_name(value: Any) -> str:
    """清洗模型给出的菜名：去控制字符/多余空白/尾随促销词，过滤明显的界面词与店名。"""
    if not isinstance(value, str):
        return ""
    name = " ".join(value.replace("\r", " ").replace("\n", " ").split())
    name = name.strip(" \t-—–·•*#：:，,。.;；|")
    name = _TRAILING_NOISE_RE.sub("", name).strip()
    name = re.sub(r"^(?:招牌|热销|好评|推荐|爆品|新品)\s+", "", name)
    if not name or len(name) < 2 or len(name) > 30:
        return ""
    if name in _JUNK_WORDS:
        return ""
    if name.startswith(("¥", "￥", "$")) or re.fullmatch(r"[\d\s.¥￥元+-]+", name):
        return ""
    if _STORE_NAME_RE.search(name):
        return ""
    # 必须包含至少一个中文或英文字母，排除纯符号/表情
    if not re.search(r"[\u4e00-\u9fffA-Za-z]", name):
        return ""
    return name


def _clean_result(data: Any) -> tuple[list[dict], str]:
    """把模型 JSON 收敛成安全结构：非法/重复/非菜品条目丢弃，字段截断。"""
    if not isinstance(data, dict):
        return [], ""
    items_out: list[dict] = []
    seen: set[str] = set()
    raw_items = data.get("items")
    if isinstance(raw_items, list):
        for raw in raw_items:
            if len(items_out) >= MAX_ITEMS:
                break
            if not isinstance(raw, dict):
                continue
            name = _clean_name(raw.get("name"))
            if not name:
                continue
            key = name.lower()
            if key in seen:
                continue
            seen.add(key)
            note = raw.get("note")
            note = " ".join(note.split())[:20].strip() if isinstance(note, str) else ""
            items_out.append(
                {
                    "name": name,
                    "price": _clean_price(raw.get("price")),
                    "note": note,
                }
            )
    scene = data.get("scene")
    scene = " ".join(scene.split())[:60].strip() if isinstance(scene, str) else ""
    if scene in _JUNK_WORDS:
        scene = ""
    return items_out, scene


def _vision_config_note() -> str:
    """视觉只走云端 API：配置不足或指向本地 Ollama 时，直接给出明确中文提示。"""
    cfg = settings.get_llm_runtime()
    provider = (cfg.get("provider") or "").lower()
    if provider == "mock":
        return ""
    vision_provider = (cfg.get("vision_provider") or "").lower()
    if vision_provider == "ollama":
        return "外卖识图只支持云端视觉 API，不启用本地 Ollama 视觉模型；请在「模型设置」把视觉 Provider 改为支持图片的云端服务，并填写视觉模型和视觉 Key。"
    vision_model = (cfg.get("vision_model") or "").strip()
    vision_key = (cfg.get("vision_api_key") or "").strip()
    text_key = (cfg.get("api_key") or "").strip()
    text_model = (cfg.get("model") or "").strip()

    if vision_provider and vision_provider != provider:
        # 独立视觉 Provider：不回退文本 Key，必须单独配置
        if not vision_model:
            return "未配置视觉模型名：请在「模型设置」填写云端视觉模型（如 gpt-4o-mini 或服务商支持图片的模型）后再试。"
        if not vision_key:
            return "未配置视觉 API Key：请在「模型设置」填写云端视觉服务的视觉 API Key 后再试。"
        if vision_provider == "custom" and not (cfg.get("vision_base_url") or "").strip():
            return "未配置视觉 Base URL：请自定义视觉服务地址后再试。"
        return ""

    # 视觉 Provider 留空（复用文本 Provider）或与文本 Provider 相同
    if provider == "ollama":
        return "未配置云端视觉模型/Key：外卖识图只支持云端视觉 API（本地 Ollama 仅用于文本推荐），请在「模型设置」选择支持图片的云端视觉 Provider、视觉模型和视觉 Key 后再试。"
    if provider in ("deepseek", "kimi") and not vision_model:
        return (
            "未配置云端视觉模型：当前文本模型（" + (text_model or provider) +
            "）不支持看图，请在「模型设置」配置支持图片的云端视觉模型和视觉 Key 后再试。"
        )
    if provider in ("deepseek", "kimi") and not (vision_key or text_key):
        return "未配置视觉 API Key：请在「模型设置」填写云端视觉服务的 API Key 后再试。"
    effective_model = vision_model or text_model
    effective_key = vision_key or text_key
    if not effective_model:
        return "未配置视觉模型名：请在「模型设置」填写支持图片的云端视觉模型后再试。"
    if not effective_key:
        return "未配置视觉 API Key：请在「模型设置」填写云端视觉服务的 API Key 后再试。"
    return ""


@router.post("/parse", summary="识别外卖/菜单截图中的菜品（不落盘原图）")
def parse_vision_image(req: VisionParseRequest):
    _, pure_b64 = _validate_image(req.image_base64, req.mime)
    mime = req.mime.strip().lower()
    data_uri = f"data:{mime};base64,{pure_b64}"

    config_note = _vision_config_note()
    if config_note:
        return {"items": [], "scene": "", "source": "rule", "note": config_note}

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
    out = {"items": items, "scene": scene, "source": "llm"}
    if not items:
        if scene == "非菜品图片":
            out["note"] = "这张图看起来不是外卖/菜单截图，没有识别到菜品；可以换一张外卖截图或直接输入想吃的菜。"
        else:
            out["note"] = "没有识别到菜品（可能菜名太小、被遮挡或不是外卖截图），可以换一张清晰截图，或直接输入想吃的菜。"
    return out
