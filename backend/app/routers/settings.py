"""设置路由：/api/settings/llm

GET  /api/settings/llm        读取模型配置（api_key 只回 api_key_set，不回字面量）
PUT  /api/settings/llm        局部更新 backend/.env 中的 LLM_* / VISION_* 键
POST /api/settings/llm/test   发一个最小 chat 请求测试连通性（≤10s），返回 {ok, detail}
"""

from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from .. import llm, settings

router = APIRouter(prefix="/api/settings", tags=["settings"])


class LLMSettingsPatch(BaseModel):
    provider: Optional[str] = Field(default=None, max_length=20)
    base_url: Optional[str] = Field(default=None, max_length=300)
    api_key: Optional[str] = Field(default=None, max_length=300)
    model: Optional[str] = Field(default=None, max_length=100)
    vision_model: Optional[str] = Field(default=None, max_length=100)
    vision_base_url: Optional[str] = Field(default=None, max_length=300)
    vision_api_key: Optional[str] = Field(default=None, max_length=300)


@router.get("/llm", summary="读取模型配置（脱敏，不回显 key）")
def get_llm_settings():
    return settings.get_llm_settings()


@router.put("/llm", summary="保存模型配置到 backend/.env（只改传入的键）")
def put_llm_settings(patch: LLMSettingsPatch):
    data = patch.model_dump(exclude_unset=True)
    try:
        return settings.update_llm_settings(data)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from None


@router.post("/llm/test", summary="测试模型连接（当前配置或本次传入的覆盖参数）")
def test_llm_settings(patch: Optional[LLMSettingsPatch] = None):
    cfg = settings.get_llm_runtime()
    # mock 模式（测试环境）：直接成功，不联网
    if (cfg["provider"] or "").lower() == "mock":
        return {"ok": True, "detail": "连接成功（mock 模式：未联网，仅自检）"}

    overrides = patch.model_dump(exclude_unset=True) if patch else {}
    provider = (overrides.get("provider") or cfg["provider"] or "").lower()
    base_url = overrides.get("base_url") or cfg["base_url"]
    model = overrides.get("model") or cfg["model"]
    api_key = overrides.get("api_key") if overrides.get("api_key") else cfg["api_key"]
    if provider == "mock":
        return {"ok": True, "detail": "连接成功（mock 模式：未联网，仅自检）"}

    try:
        reply = llm.chat(
            [{"role": "user", "content": "请只回复 ok"}],
            timeout=10,
            model=model,
            base_url=base_url,
            api_key=api_key,
            provider=provider,
        )
        snippet = reply.replace("\n", " ")[:40]
        return {"ok": True, "detail": f"连接成功（{model or '默认模型'}）：{snippet}"}
    except llm.LLMError as exc:
        return {"ok": False, "detail": str(exc)}
    except Exception as exc:  # 兜底：任何异常都以 {ok:false} 返回，不抛 500
        return {"ok": False, "detail": f"连接失败：{exc}"}
