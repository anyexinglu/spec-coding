# 测试 Superpowers

Superpowers 有两类截然不同的测试，各自位于独立的目录中：

- **`tests/`** — plugin 的非 LLM 代码是否正常工作？针对 brainstorm-server JS、OpenCode plugin 加载、codex-plugin 同步和分析工具的 Bash + node + python 集成测试。
- **`evals/`** — agent 在真实 LLM 会话中行为是否正确？Python harness 驱动真实的 Claude Code / Codex / Gemini CLI 的 tmux 会话，配有一个 LLM actor 和 verifier 来判定 skill 合规性。

## Plugin 测试

位于 `tests/`。当前包括：

- `tests/brainstorm-server/` — brainstorm server JS 代码的 node 测试套件。
- `tests/opencode/` — 针对 OpenCode plugin 加载、bootstrap 缓存和工具注册的 bash 测试。
- `tests/codex-plugin-sync/` — bash 同步验证。
- `tests/kimi/` — 针对 Kimi plugin manifest 接线的 bash/Python 检查。
- `tests/claude-code/test-helpers.sh`、`analyze-token-usage.py` — 其余 bash 测试使用的工具。
- `tests/claude-code/test-subagent-driven-development.sh` — agent 能否描述 SDD 的测试（无 drill 对应项；测试描述召回，而非行为）。
- `tests/claude-code/test-subagent-driven-development-integration.sh` — 扩展的 SDD 集成与 token 分析（drill 覆盖 YAGNI 子集；bash 新增 commit 计数、Claude Code 任务追踪和 token 遥测断言）。
- `tests/claude-code/test-worktree-native-preference.sh` — worktree skill 的 RED-GREEN-REFACTOR 验证（drill 覆盖 PRESSURE 阶段；bash 还覆盖 RED/GREEN 基线）。
- `tests/explicit-skill-requests/` — Haiku 专属、多轮以及 skill 名称触发的测试，未被 drill 覆盖。

通过相应目录的 `run-*.sh` 或 `npm test` 运行 plugin 测试。

## Skill 行为 evals

位于 `evals/`。Drill 是 harness；场景位于 `evals/scenarios/*.yaml`。参见 `evals/README.md` 了解配置。快速开始：

```bash
cd evals
uv sync --extra dev
export ANTHROPIC_API_KEY=sk-...
uv run drill run triggering-test-driven-development -b claude
```

Drill 场景运行缓慢（每个 3-30 分钟以上）并且运行真实 LLM 会话。它们目前不属于 CI；自然的后续工作是分层模型（PR 上运行快速子集，夜间运行完整扫描 + 按需触发）。
