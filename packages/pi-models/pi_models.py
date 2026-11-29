#!/usr/bin/env python3
"""pi-models —— 同步 pi 自定义 provider 的模型列表。

pi 的 <agent-dir>/models.json 是运行时读取的普通文件，打开 /model 时会重新加载，
因此同步后无需重启 pi，也无需重建系统。

用法:
  pi-models sync           # 拉取上游 /v1/models 并写入 models.json
  pi-models sync --pick    # 交互选择本次要同步哪些模型（只影响本次）
  pi-models sync --dry-run # 只打印将要发生的变更
  pi-models diff           # 只比较，不写入
  pi-models list           # 打印当前配置里的模型
  pi-models export-seed    # 把当前 models.json 导出为仓库种子文件
"""

from __future__ import annotations

import argparse
import fnmatch
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

# 只有这些 api 的 provider 才会尝试从 <baseUrl>/models 拉取模型列表。
# anthropic-messages 之类的端点没有等价的 /models 接口，其模型列表保持手工维护。
SYNC_APIS = {"openai-completions", "openai-responses"}

# 从上游元数据派生的字段；其余字段视为手工标注，同步时原样保留。
DERIVED = {"id", "name", "reasoning", "input", "contextWindow", "maxTokens"}

PI_INPUTS = ("text", "image")

# models.dev 聚合了各厂商模型的真实能力数据，用来补全中转站缺失的元数据。
MODELS_DEV_URL = "https://models.dev/api.json"
MODELS_DEV_TTL = 24 * 3600

# 模型 id 前缀 → models.dev 上的原厂 provider，命中多条时优先取原厂数据。
NATIVE_PROVIDERS = {
    "claude": "anthropic",
    "gpt": "openai",
    "o1": "openai",
    "o3": "openai",
    "o4": "openai",
    "deepseek": "deepseek",
    "glm": "zhipuai",
    "kimi": "moonshotai",
    "mimo": "xiaomi",
    "gemini": "google",
    "grok": "xai",
    "qwen": "alibaba",
    "minimax": "minimax",
}

# 中转站常加的渠道后缀，查询 models.dev 时逐级剥掉再试。
ROUTE_SUFFIXES = re.compile(r"-(cf|wb|1m|high|free|step\d+)$")

# 明显不支持思考的模型类型，兜底时不假设 reasoning。
NON_REASONING_PATTERN = re.compile(r"(image|embedding|tts|audio|transcribe|whisper|moderation)", re.IGNORECASE)


def agent_dir() -> Path:
    base = os.environ.get("PI_CODING_AGENT_DIR")
    if base:
        return Path(base).expanduser()
    return Path.home() / ".pi" / "agent"


def models_file() -> Path:
    return agent_dir() / "models.json"


def overrides_file() -> Path:
    return agent_dir() / "models.overrides.json"


def seed_file() -> Path:
    override = os.environ.get("PI_MODELS_SEED")
    if override:
        return Path(override).expanduser()
    return Path.home() / "Project" / "NixOS-Config" / "modules" / "dev" / "pi" / "models.seed.json"


def resolve_value(value: str | None) -> str | None:
    """按 pi 的规则解析 apiKey / headers：字面值、"$NAME" 或 "!command"。"""
    if not value:
        return None
    if value.startswith("!"):
        # pi 的 "!command" 语义就是交给 shell 执行，这里显式用 /bin/sh -c 对齐该行为。
        # 命令内容来自用户自己的 models.json，不是外部输入。
        proc = subprocess.run(["/bin/sh", "-c", value[1:]], capture_output=True, text=True, check=False)
        if proc.returncode != 0:
            raise RuntimeError(f"命令执行失败: {value}")
        return proc.stdout.strip()
    match = re.fullmatch(r"\$(?:\{(\w+)\}|(\w+))", value)
    if match:
        return os.environ.get(match.group(1) or match.group(2))
    return value


def fetch_models(provider_id: str, provider: dict) -> list[dict]:
    base = (provider.get("baseUrl") or "").rstrip("/")
    if not base:
        raise RuntimeError("缺少 baseUrl")
    if not base.startswith(("https://", "http://")):
        raise RuntimeError(f"baseUrl 不是 http(s) 地址: {base}")
    url = base + "/models"

    headers = {"Accept": "application/json", "User-Agent": "pi"}
    for name, value in (provider.get("headers") or {}).items():
        headers[name] = resolve_value(value) or value
    key = resolve_value(provider.get("apiKey"))
    if key:
        headers["Authorization"] = f"Bearer {key}"

    # scheme 已在上面限定为 http/https，不接受 file: 等协议
    request = urllib.request.Request(url, headers=headers)  # noqa: S310
    try:
        with urllib.request.urlopen(request, timeout=30) as response:  # noqa: S310 - scheme 已校验
            payload = json.load(response)
    except (json.JSONDecodeError, UnicodeDecodeError) as error:
        raise RuntimeError(f"{url} 返回的不是合法 JSON: {error}") from error

    data = payload.get("data")
    if not isinstance(data, list):
        raise RuntimeError(f"{url} 返回的不是 OpenAI 兼容的模型列表")
    return [item for item in data if isinstance(item, dict) and item.get("id")]


def load_models_dev_index() -> dict:
    """加载 models.dev 数据并构建 {规范化 id: 模型数据} 索引。

    带 24h 缓存；拉取失败时返回空索引，同步退化为纯上游模式。
    同一 id 在多个 provider 出现时，优先保留原厂（claude→anthropic 等）。
    """
    cache = agent_dir() / "models.dev-cache.json"
    payload = None
    if cache.exists() and time.time() - cache.stat().st_mtime < MODELS_DEV_TTL:
        try:
            with cache.open(encoding="utf-8") as handle:
                payload = json.load(handle)
        except (json.JSONDecodeError, OSError):
            payload = None
    if payload is None:
        request = urllib.request.Request(MODELS_DEV_URL, headers={"User-Agent": "pi"})  # noqa: S310 - 固定 https URL
        try:
            with urllib.request.urlopen(request, timeout=30) as response:  # noqa: S310
                payload = json.load(response)
            cache.parent.mkdir(parents=True, exist_ok=True)
            with cache.open("w", encoding="utf-8") as handle:
                json.dump(payload, handle)
        except (urllib.error.URLError, json.JSONDecodeError, OSError) as error:
            print(f"models.dev 拉取失败，跳过能力补全（{error}）", file=sys.stderr)
            return {}

    # 先收集全部命中，再按原厂优先挑选
    index: dict[str, dict] = {}
    for provider_id, provider in payload.items():
        for model_id, model in (provider.get("models") or {}).items():
            key = model_id.lower()
            existing = index.get(key)
            if existing is None:
                index[key] = {**model, "_provider": provider_id}
                continue
            prefix = key.split("-", 1)[0]
            native = NATIVE_PROVIDERS.get(prefix)
            if native and provider_id == native:
                index[key] = {**model, "_provider": provider_id}
    return index


def normalize_model_id(model_id: str) -> str:
    """去掉路由前缀（claude/ codex/ devin/ oc-zen/ …），取最后一段并小写。"""
    return model_id.split("/")[-1].lower()


def lookup_models_dev(index: dict, model_id: str) -> dict | None:
    """按归一化 id 查询 models.dev，逐级剥掉中转站后缀（-cf/-wb/-free/-1m…）重试。"""
    base = normalize_model_id(model_id)
    candidates = [base]
    stripped = base
    while True:
        stripped = ROUTE_SUFFIXES.sub("", stripped)
        if stripped == candidates[-1]:
            break
        candidates.append(stripped)
    for candidate in candidates:
        hit = index.get(candidate)
        if hit:
            return hit
    return None


def upstream_metadata(model: dict) -> tuple[dict, bool]:
    """优先使用 opencode_v2 元数据，退回 opencode，最后退回顶层字段。

    第二个返回值表示上游是否真的提供了能力信息：很多中转站只返回裸 id，
    这时不能把模型当成纯文本模型处理。
    """
    v2 = model.get("opencode_v2") or {}
    v1 = model.get("opencode") or {}
    caps = v2.get("capabilities") or v1.get("capabilities") or {}
    limits = v2.get("limit") or v1.get("limit") or {}
    return (
        {
            "capabilities": caps,
            "limit": limits,
            "name": v2.get("name") or v1.get("name") or model.get("display_name"),
        },
        bool(caps),
    )


def derive_entry(model: dict, existing: dict, md_entry: dict | None, stats: dict) -> dict:
    """根据上游响应、models.dev 能力库和现有条目推导一个模型条目。

    优先级：上游 capabilities > models.dev > 现有条目（手工标注）。
    手工修正想长期生效请写 models.overrides.json，它在所有来源之上。
    """
    meta, has_caps = upstream_metadata(model)
    caps = meta["capabilities"]
    limits = meta["limit"]
    md_limits = (md_entry or {}).get("limit") or {}
    md_inputs = [
        item
        for item in ((md_entry or {}).get("modalities", {}).get("input") or [])
        if item in PI_INPUTS
    ]
    md_hit = False

    entry: dict = {"id": model["id"]}

    name = meta["name"]
    if not name or name == model["id"]:
        name = (md_entry or {}).get("name")
        md_hit = md_hit or bool(name)
    if not name:
        name = existing.get("name")
    if name:
        entry["name"] = name

    reasoning = caps.get("reasoning")
    if reasoning is None and md_entry is not None and md_entry.get("reasoning") is not None:
        reasoning = md_entry["reasoning"]
        md_hit = True
    if reasoning is None:
        reasoning = existing.get("reasoning")
    if reasoning is None:
        # 三方都未知的裸 id：中转站上的模型默认按支持思考处理，
        # 这样至少能调思考等级；图像/嵌入等明显不是的除外。
        reasoning = not NON_REASONING_PATTERN.search(model["id"])
        if reasoning:
            stats["assumed"] = stats.get("assumed", 0) + 1
    if reasoning:
        entry["reasoning"] = True

    inputs = [item for item in (caps.get("input") or []) if item in PI_INPUTS]
    if inputs:
        entry["input"] = inputs
    elif md_inputs:
        entry["input"] = md_inputs
        md_hit = True
    elif existing.get("input"):
        entry["input"] = existing["input"]
    elif not has_caps:
        # 上游只给了裸 id，按多模态处理；这是中转站的常见情况
        entry["input"] = ["text", "image"]

    if limits.get("context"):
        entry["contextWindow"] = limits["context"]
    elif md_limits.get("context"):
        entry["contextWindow"] = md_limits["context"]
        md_hit = True
    elif existing.get("contextWindow"):
        entry["contextWindow"] = existing["contextWindow"]

    if limits.get("output"):
        entry["maxTokens"] = limits["output"]
    elif md_limits.get("output"):
        entry["maxTokens"] = md_limits["output"]
        md_hit = True
    elif existing.get("maxTokens"):
        entry["maxTokens"] = existing["maxTokens"]

    if md_hit:
        stats["enriched"] = stats.get("enriched", 0) + 1

    # 手工标注（promptCache、samplingParams、cost、thinkingLevelMap……）原样保留
    for key, value in existing.items():
        if key not in DERIVED and key not in entry:
            entry[key] = value

    return entry


def load_json(path: Path, default=None):
    if not path.exists():
        return default
    try:
        with path.open(encoding="utf-8") as handle:
            return json.load(handle)
    except json.JSONDecodeError as error:
        print(f"{path} 不是合法 JSON: {error}", file=sys.stderr)
        raise SystemExit(1) from error


def match_any(patterns: list[str], names: list[str]) -> bool:
    return any(fnmatch.fnmatchcase(name, pattern) for pattern in patterns for name in names)


def apply_overrides(provider_id: str, entries: list[dict], overrides: dict) -> list[dict]:
    excludes = overrides.get("exclude") or []
    rules = overrides.get("models") or {}

    kept: list[dict] = []
    for entry in entries:
        names = [entry["id"], f"{provider_id}/{entry['id']}"]
        if excludes and match_any(excludes, names):
            continue
        for pattern, patch in rules.items():
            candidates = names if "/" in pattern else [entry["id"]]
            if match_any([pattern], candidates):
                entry.update(patch)
        kept.append(entry)
    return kept


def describe(entry: dict) -> str:
    tags = []
    if entry.get("reasoning"):
        tags.append("reasoning")
    if "image" in (entry.get("input") or []):
        tags.append("image")
    if entry.get("contextWindow"):
        tags.append(f"{entry['contextWindow'] // 1024}k")
    return ", ".join(tags)


def parse_selection(text: str, total: int) -> set[int] | None:
    """解析 "1 3 5-9" 这类输入，返回 1 起始的编号集合；无法识别时返回 None。"""
    chosen: set[int] = set()
    for token in re.split(r"[\s,]+", text.strip()):
        if not token:
            continue
        match = re.fullmatch(r"(\d+)(?:-(\d+))?", token)
        if not match:
            return None
        start = int(match.group(1))
        end = int(match.group(2) or start)
        if start > end:
            start, end = end, start
        if start < 1 or end > total:
            return None
        chosen.update(range(start, end + 1))
    return chosen or None


def prompt_selection(provider_id: str, entries: list[dict], keep_ids: set[str]) -> set[str] | None:
    """打印带编号的清单让用户勾选，返回选中的 id 集合；None 表示不修改该 provider。"""
    width = max((len(entry["id"]) for entry in entries), default=0)
    kept = sum(1 for entry in entries if entry["id"] in keep_ids)
    print(f"\n{provider_id} — {len(entries)} 个上游模型（当前保留 {kept}）")
    for index, entry in enumerate(entries, 1):
        mark = "[x]" if entry["id"] in keep_ids else "[ ]"
        suffix = describe(entry)
        suffix = f"  {suffix}" if suffix else ""
        print(f"{index:>4} {mark} {entry['id']:<{width}}{suffix}")

    print("选择 [编号或范围，如 `1 3 5-9`；a=全选 n=全不选 回车=跳过该 provider]:")
    while True:
        try:
            answer = input("> ").strip()
        except (EOFError, KeyboardInterrupt):
            print()
            return None
        if not answer:
            return None
        lowered = answer.lower()
        if lowered in ("a", "all"):
            return {entry["id"] for entry in entries}
        if lowered in ("n", "none"):
            return set()
        chosen = parse_selection(answer, len(entries))
        if chosen is None:
            print(f"无法识别，请输入 1-{len(entries)} 的编号、范围、a 或 n", file=sys.stderr)
            continue
        return {entries[index - 1]["id"] for index in chosen}


def plan(config: dict, only: str | None, pick: bool = False) -> tuple[dict, dict]:
    """返回 (新的 providers 字典, 变更摘要)。"""
    overrides = load_json(overrides_file(), {}) or {}
    md_index = load_models_dev_index()
    updated: dict = {}
    report: dict = {}

    for provider_id, provider in (config.get("providers") or {}).items():
        models = list(provider.get("models") or [])
        if only and provider_id != only:
            updated[provider_id] = provider
            continue
        if provider.get("api") not in SYNC_APIS:
            updated[provider_id] = provider
            report[provider_id] = {"skipped": "非 OpenAI 兼容端点，保留手工列表"}
            continue

        try:
            upstream = fetch_models(provider_id, provider)
        except (urllib.error.URLError, RuntimeError, ValueError, OSError) as error:
            updated[provider_id] = provider
            report[provider_id] = {"error": str(error)}
            continue

        existing = {entry["id"]: entry for entry in models if entry.get("id")}
        stats: dict = {}
        entries = []
        for model in upstream:
            md_entry = lookup_models_dev(md_index, model["id"]) if md_index else None
            entries.append(derive_entry(model, existing.get(model["id"], {}), md_entry, stats))
        entries = apply_overrides(provider_id, entries, overrides)

        if pick:
            selected = prompt_selection(provider_id, entries, set(existing))
            if selected is None:
                updated[provider_id] = provider
                report[provider_id] = {"skipped": "未选择"}
                continue
            entries = [entry for entry in entries if entry["id"] in selected]

        updated[provider_id] = {**provider, "models": entries}

        before = {entry["id"]: entry for entry in models if entry.get("id")}
        after = {entry["id"]: entry for entry in entries}
        report[provider_id] = {
            "added": sorted(set(after) - set(before)),
            "removed": sorted(set(before) - set(after)),
            "changed": sorted(
                model_id for model_id in set(before) & set(after) if before[model_id] != after[model_id]
            ),
            "enriched": stats.get("enriched", 0),
            "assumed": stats.get("assumed", 0),
        }

    return updated, report


def print_report(report: dict) -> None:
    for provider_id, changes in report.items():
        if "skipped" in changes:
            print(f"{provider_id}: 跳过（{changes['skipped']}）")
            continue
        if "error" in changes:
            print(f"{provider_id}: 拉取失败，保留现有列表（{changes['error']}）")
            continue
        added, removed, changed = changes["added"], changes["removed"], changes["changed"]
        enriched = changes.get("enriched", 0)
        assumed = changes.get("assumed", 0)
        total = len(added) + len(removed) + len(changed)
        notes = []
        if enriched:
            notes.append(f"{enriched} 个由 models.dev 补全")
        if assumed:
            notes.append(f"{assumed} 个未知模型假设支持思考")
        note = f"（{'，'.join(notes)}）" if notes else ""
        if not total:
            print(f"{provider_id}: 无变化{note}")
            continue
        print(f"{provider_id}: +{len(added)} -{len(removed)} ~{len(changed)}{note}")
        for model_id in added:
            print(f"  + {model_id}")
        for model_id in removed:
            print(f"  - {model_id}")
        for model_id in changed:
            print(f"  ~ {model_id}")


def arg(args, name: str) -> str | None:
    """子命令用 default=SUPPRESS 声明选项，未给出时属性不存在。"""
    return getattr(args, name, None)


def resolve_models_path(args) -> Path:
    given = arg(args, "file")
    return Path(given).expanduser() if given else models_file()


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    with temporary.open("w", encoding="utf-8") as handle:
        json.dump(payload, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    temporary.replace(path)


def cmd_sync(args) -> int:
    path = resolve_models_path(args)
    config = load_json(path)
    if config is None:
        print(f"找不到 {path}", file=sys.stderr)
        return 1

    pick = bool(arg(args, "pick"))
    if pick and not sys.stdin.isatty():
        print("--pick 需要交互式终端，请在终端里运行（或改用 models.overrides.json 配置）", file=sys.stderr)
        return 1

    updated, report = plan(config, arg(args, "provider"), pick=pick)
    print_report(report)

    if arg(args, "dry_run"):
        return 0

    write_json(path, {**config, "providers": updated})
    print(f"已写入 {path}")
    if pick:
        print("提示：--pick 只影响本次同步；下次不带 --pick 的 sync 会重新拉取上游全部模型。")
        print("      想长期排除某些模型，请在 models.overrides.json 里配 exclude。")
    return 0


def cmd_diff(args) -> int:
    path = resolve_models_path(args)
    config = load_json(path)
    if config is None:
        print(f"找不到 {path}", file=sys.stderr)
        return 1
    _, report = plan(config, arg(args, "provider"))
    print_report(report)
    return 0


def cmd_list(args) -> int:
    path = resolve_models_path(args)
    config = load_json(path)
    if config is None:
        print(f"找不到 {path}", file=sys.stderr)
        return 1
    only = arg(args, "provider")
    for provider_id, provider in (config.get("providers") or {}).items():
        if only and provider_id != only:
            continue
        models = provider.get("models") or []
        print(f"[{provider_id}] {provider.get('api')} {provider.get('baseUrl')} — {len(models)} 个模型")
        for entry in models:
            tags = []
            if entry.get("reasoning"):
                tags.append("reasoning")
            if "image" in (entry.get("input") or []):
                tags.append("image")
            suffix = f"  ({', '.join(tags)})" if tags else ""
            print(f"  {entry['id']}{suffix}")
    return 0


def cmd_export_seed(args) -> int:
    source = resolve_models_path(args)
    seed = arg(args, "seed")
    target = Path(seed).expanduser() if seed else seed_file()
    config = load_json(source)
    if config is None:
        print(f"找不到 {source}", file=sys.stderr)
        return 1
    write_json(target, config)
    print(f"已导出 {source} -> {target}")
    return 0


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(prog="pi-models", description="同步 pi 自定义 provider 的模型列表")
    parser.add_argument("--file", default=None, help="models.json 路径，默认 <agent-dir>/models.json")
    subparsers = parser.add_subparsers(dest="command", required=True)

    for name, handler, help_text in (
        ("sync", cmd_sync, "拉取上游模型列表并写入 models.json"),
        ("diff", cmd_diff, "只比较，不写入"),
        ("list", cmd_list, "打印当前配置里的模型"),
        ("export-seed", cmd_export_seed, "把 models.json 导出为仓库种子文件"),
    ):
        subparser = subparsers.add_parser(name, help=help_text)
        # default=SUPPRESS 避免子命令把顶层 --file 覆盖成 None
        subparser.add_argument("--file", default=argparse.SUPPRESS, help="models.json 路径")
        subparser.add_argument("--provider", default=argparse.SUPPRESS, help="只处理指定 provider")
        if name == "sync":
            subparser.add_argument("--dry-run", action="store_true", help="只打印变更，不写入")
            subparser.add_argument(
                "--pick",
                "-i",
                action="store_true",
                help="交互选择本次要同步的模型（只影响本次）",
            )
        if name == "export-seed":
            subparser.add_argument("--seed", default=argparse.SUPPRESS, help="种子文件路径")
        subparser.set_defaults(handler=handler)

    args = parser.parse_args(argv)
    return args.handler(args)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
