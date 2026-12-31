"""设置路由：/api/settings/llm

GET  /api/settings/llm          读取当前身份的模型配置（api_key 只回 api_key_set，不回字面量）
PUT  /api/settings/llm          局部更新：登录用户写 user_private_settings；匿名写内存临时桶（30 分钟 TTL）
POST /api/settings/llm/test     发一个最小 chat 请求测试连通性（≤10s），返回 {ok, detail}
GET  /api/settings/llm/usage    近 N 天模型调用用量/成本（有 token 按当前用户，无 token 全局）
DELETE /api/settings/llm/temp   匿名：立即清理临时配置（“直接关闭”）
POST /api/settings/llm/temp/close  匿名：页面离开 beacon 清理（POST + ?anon_id=...，仅能删临时配置）
POST /api/settings/llm/temp/extend  匿名：把临时配置 TTL 重置为 30 分钟（“临时存 30 分钟”）
POST /api/settings/llm/claim    登录后认领当前匿名临时配置到账号私有表（已有账号配置则不覆盖）

M3-e：/test 也统一走 llm 的治理层（超时/重试/限流/llm_call_log，purpose="test"），mock 模式同样记一行日志。
"""

from __future__ import annotations

from typing import Optional

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel, Field

from .. import db, llm, settings
from ..auth import current_user_id

router = APIRouter(prefix="/api/settings", tags=["settings"])


class LLMSettingsPatch(BaseModel):
    provider: Optional[str] = Field(default=None, max_length=20)
    base_url: Optional[str] = Field(default=None, max_length=300)
    api_key: Optional[str] = Field(default=None, max_length=300)
    model: Optional[str] = Field(default=None, max_length=100)
    vision_provider: Optional[str] = Field(default=None, max_length=20)
    vision_model: Optional[str] = Field(default=None, max_length=100)
    vision_base_url: Optional[str] = Field(default=None, max_length=300)
    vision_api_key: Optional[str] = Field(default=None, max_length=300)


@router.get("/llm", summary="读取当前身份的模型配置（脱敏，不回显 key）")
def get_llm_settings():
    return settings.get_llm_settings()


@router.put("/llm", summary="保存当前身份的模型配置（登录写账号隐私表；匿名写内存临时桶）")
def put_llm_settings(patch: LLMSettingsPatch):
    data = patch.model_dump(exclude_unset=True)
    try:
        return settings.update_llm_settings(data)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from None


@router.delete("/llm/temp", summary="匿名：立即清理临时模型配置（直接关闭）")
def delete_llm_temp_settings():
    return settings.clear_anon_settings()


@router.post("/llm/temp/close", summary="匿名：页面离开 beacon 清理临时模型配置")
def close_llm_temp_settings(anon_id: Optional[str] = Query(default=None, max_length=64)):
    return settings.clear_anon_settings(anon_id)


@router.post("/llm/temp/extend", summary="匿名：把临时模型配置延长 30 分钟")
def extend_llm_temp_settings():
    return settings.extend_anon_settings()


@router.post("/llm/claim", summary="登录后把当前匿名临时配置保存/补全到账号隐私信息")
def claim_llm_settings():
    uid = current_user_id.get()
    if uid is None:
        raise HTTPException(status_code=401, detail="未登录")
    try:
        return settings.claim_anon_settings(uid)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from None


@router.post("/llm/test", summary="测试模型连接（当前配置或本次传入的覆盖参数）")
def test_llm_settings(patch: Optional[LLMSettingsPatch] = None):
    cfg = settings.get_llm_runtime()
    overrides = patch.model_dump(exclude_unset=True) if patch else {}
    provider = (overrides.get("provider") or cfg["provider"] or "").lower()
    # 环境变量/配置整体为 mock 时，测试连接一律走 mock 自检（避免页面表单里的 provider 覆盖 mock 后误连真实网络）
    if (cfg["provider"] or "").lower() == "mock":
        provider = "mock"
    base_url = overrides.get("base_url") or cfg["base_url"]
    model = overrides.get("model") or cfg["model"]
    api_key = overrides.get("api_key") if overrides.get("api_key") else cfg["api_key"]

    try:
        reply = llm.chat(
            [{"role": "user", "content": "请只回复 ok"}],
            timeout=(90 if provider == "ollama" else 10),
            model=model,
            base_url=base_url,
            api_key=api_key,
            provider=provider,
            purpose="test",
        )
        if provider == "mock":
            return {"ok": True, "detail": "连接成功（mock 模式：未联网，仅自检）"}
        snippet = reply.replace("\n", " ")[:40]
        return {"ok": True, "detail": f"连接成功（{model or '默认模型'}）：{snippet}"}
    except llm.LLMError as exc:
        detail = str(exc)
        if provider == "ollama" and str(exc).find("无法连接模型服务") >= 0:
            detail += "；可在设置页接入 API Key（DeepSeek / Kimi / OpenAI）启用大模型"
        return {"ok": False, "detail": detail}
    except Exception as exc:  # 兜底：任何异常都以 {ok:false} 返回，不抛 500
        return {"ok": False, "detail": f"连接失败：{exc}"}


@router.get("/llm/usage", summary="近 N 天模型调用用量（calls/tokens/成本/平均耗时/by_model）")
def llm_usage(days: int = Query(7, ge=1, le=90)):
    uid = current_user_id.get()
    where = "created_at >= DATE_SUB(NOW(), INTERVAL %s DAY)"
    params: list = [days]
    if uid is not None:
        where += " AND user_id = %s"
        params.append(uid)

    with db.cursor() as cur:
        cur.execute(
            "SELECT COUNT(*) AS calls, "
            "COALESCE(SUM(ok = 1), 0) AS ok_calls, "
            "COALESCE(SUM(ok = 0), 0) AS failed_calls, "
            "COALESCE(SUM(prompt_tokens), 0) AS prompt_tokens, "
            "COALESCE(SUM(completion_tokens), 0) AS completion_tokens, "
            "COALESCE(SUM(estimated_cost), 0) AS estimated_cost, "
            "AVG(latency_ms) AS avg_latency_ms "
            f"FROM llm_call_log WHERE {where}",
            params,
        )
        row = cur.fetchone() or {}
        cur.execute(
            "SELECT COALESCE(model, '(unknown)') AS model, "
            "COUNT(*) AS calls, "
            "COALESCE(SUM(COALESCE(prompt_tokens, 0) + COALESCE(completion_tokens, 0)), 0) AS tokens, "
            "COALESCE(SUM(estimated_cost), 0) AS cost "
            f"FROM llm_call_log WHERE {where} "
            "GROUP BY model ORDER BY calls DESC, model",
            params,
        )
        by_model_rows = cur.fetchall()

    avg_latency = row.get("avg_latency_ms")
    return {
        "calls": int(row.get("calls") or 0),
        "ok_calls": int(row.get("ok_calls") or 0),
        "failed_calls": int(row.get("failed_calls") or 0),
        "prompt_tokens": int(row.get("prompt_tokens") or 0),
        "completion_tokens": int(row.get("completion_tokens") or 0),
        "estimated_cost": round(float(row.get("estimated_cost") or 0), 6),
        "avg_latency_ms": int(round(float(avg_latency))) if avg_latency is not None else 0,
        "by_model": [
            {
                "model": r.get("model"),
                "calls": int(r.get("calls") or 0),
                "tokens": int(r.get("tokens") or 0),
                "cost": round(float(r.get("cost") or 0), 6),
            }
            for r in (by_model_rows or [])
        ],
    }
