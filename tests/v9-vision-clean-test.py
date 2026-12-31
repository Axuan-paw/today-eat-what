"""V4.6 外卖识图清洗与配置提示单元测试（不调用网络/模型；mock 保持兼容）。"""

from __future__ import annotations

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "backend"))

from app.routers import vision  # noqa: E402

passed = 0
failed: list[str] = []


def check(name: str, cond: bool, detail: str = "") -> None:
    global passed
    if cond:
        passed += 1
        print(f"PASS | {name}")
    else:
        failed.append(name)
        print(f"FAIL | {name} | {detail}")


def main() -> int:
    # 1. 正常外卖菜品保留；去空白/尾随促销词；价格与备注清洗
    items, scene = vision._clean_result({
        "scene": "外卖列表截图",
        "items": [
            {"name": "  鱼豆腐过桥米线  月卡价 ", "price": "14.4", "note": "  单人份  "},
            {"name": "香辣鸡排堡", "price": 27.1, "note": "含薯条可乐"},
            {"name": "手工水饺（牛肉韭黄）", "price": None, "note": ""},
        ],
    })
    check("保留 3 道正常菜品", len(items) == 3, str(items))
    check("鱼豆腐过桥米线清洗正确", items and items[0]["name"] == "鱼豆腐过桥米线", str(items))
    check("非数字价格置空", items and items[0]["price"] is None, str(items))
    check("备注去空白", items and items[0]["note"] == "单人份", str(items))
    check("价格数字保留", len(items) > 1 and items[1]["price"] == 27.1, str(items))
    check("带括号的菜名规格保留", len(items) > 2 and "手工水饺" in items[2]["name"], str(items))
    check("scene 保留", scene == "外卖列表截图", scene)

    # 2. 界面词/店名/纯价格/半截垃圾被过滤
    items2, _ = vision._clean_result({
        "scene": "外卖列表截图",
        "items": [
            {"name": "外卖", "price": None},
            {"name": "首页", "price": None},
            {"name": "去使用", "price": None},
            {"name": "月卡价", "price": None},
            {"name": "¥14.4", "price": None},
            {"name": "果千言·自定义千层（咸阳吾悦店）", "price": None},
            {"name": "鸡柳大人(沣西吾悦广场店)", "price": None},
            {"name": "过桥米线黄焖鸡", "price": 20},
            {"name": "A", "price": None},
            {"name": "香辣鸡排堡", "price": 16},
        ],
    })
    names2 = [x["name"] for x in items2]
    check("过滤界面词/纯价格/店名/过短项", names2 == ["过桥米线黄焖鸡", "香辣鸡排堡"], str(names2))

    # 3. 去重 + 最多 12 道
    dup = {"items": [{"name": "番茄肥牛汤", "price": 25}, {"name": "番茄肥牛汤 ", "price": 25}]}
    items3, _ = vision._clean_result(dup)
    check("同名菜品去重", len(items3) == 1, str(items3))
    many = {"items": [{"name": f"测试菜{i}", "price": 10} for i in range(20)]}
    items4, _ = vision._clean_result(many)
    check("最多返回 12 道", len(items4) == 12, str(len(items4)))

    # 4. 非 JSON 结构安全返回
    check("非 dict 输入返回空", vision._clean_result("bad") == ([], ""))
    check("items 非 list 返回空数组", vision._clean_result({"items": "x", "scene": 1}) == ([], ""))

    # 5. 配置提示：视觉只走云端 API；本地 Ollama 明确拒绝；无视觉 Key 如实提示；mock 不受影响
    orig = vision.settings.get_llm_runtime
    try:
        vision.settings.get_llm_runtime = lambda: {
            "provider": "deepseek", "model": "deepseek-chat", "api_key": "sk-test",
            "vision_provider": "", "vision_model": "", "vision_base_url": "", "vision_api_key": "",
        }
        note = vision._vision_config_note()
        check(
            "DeepSeek 文本模型未配视觉模型 → 明确提示不编造",
            "未配置云端视觉模型" in note and "不支持看图" in note and "qwen" not in note.lower(),
            note,
        )

        vision.settings.get_llm_runtime = lambda: {
            "provider": "deepseek", "model": "deepseek-chat", "api_key": "sk-test",
            "vision_provider": "openai", "vision_model": "gpt-4o-mini",
            "vision_base_url": "https://api.openai.com/v1", "vision_api_key": "",
        }
        note = vision._vision_config_note()
        check(
            "独立视觉 Provider 未填视觉 Key → 提示填 Key（不静默复用文本 Key）",
            "未配置视觉 API Key" in note,
            note,
        )

        vision.settings.get_llm_runtime = lambda: {
            "provider": "deepseek", "model": "deepseek-chat", "api_key": "sk-test",
            "vision_provider": "openai", "vision_model": "gpt-4o-mini",
            "vision_base_url": "https://api.openai.com/v1", "vision_api_key": "sk-vision",
        }
        check("云端独立视觉 Provider + 模型 + Key 配置完整 → 放行", vision._vision_config_note() == "", vision._vision_config_note())

        vision.settings.get_llm_runtime = lambda: {
            "provider": "ollama", "model": "qwen2.5:7b-instruct", "api_key": "",
            "vision_provider": "", "vision_model": "", "vision_base_url": "", "vision_api_key": "",
        }
        note = vision._vision_config_note()
        check(
            "默认本地 Ollama 文本 → 提示未配置云端视觉模型/Key，不引导本地视觉",
            "未配置云端视觉模型/Key" in note and "本地 Ollama 仅用于文本推荐" in note and "qwen2.5vl" not in note,
            note,
        )

        vision.settings.get_llm_runtime = lambda: {
            "provider": "deepseek", "model": "deepseek-chat", "api_key": "sk-test",
            "vision_provider": "ollama", "vision_model": "qwen2.5vl:3b",
            "vision_base_url": "http://127.0.0.1:11434/v1", "vision_api_key": "",
        }
        note = vision._vision_config_note()
        check(
            "视觉 Provider 指向本地 Ollama → 明确拒绝本地视觉",
            "只支持云端视觉 API" in note and "不启用本地 Ollama 视觉模型" in note,
            note,
        )

        vision.settings.get_llm_runtime = lambda: {
            "provider": "openai", "model": "gpt-4o-mini", "api_key": "sk-test",
            "vision_provider": "", "vision_model": "", "vision_base_url": "", "vision_api_key": "",
        }
        check("文本模型本身支持图片（OpenAI + Key）→ 复用放行", vision._vision_config_note() == "", vision._vision_config_note())

        vision.settings.get_llm_runtime = lambda: {
            "provider": "mock", "model": "mock", "api_key": "",
            "vision_provider": "", "vision_model": "", "vision_base_url": "", "vision_api_key": "",
        }
        check("mock 模式不拦截", vision._vision_config_note() == "", vision._vision_config_note())
    finally:
        vision.settings.get_llm_runtime = orig

    print(f"\n合计 {passed}/{passed + len(failed)} 通过")
    return 0 if not failed else 1


if __name__ == "__main__":
    raise SystemExit(main())
