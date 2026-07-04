# 三档工作流测试

验证 `using-superpowers` 需求分档与各档 skill 链是否符合 [`docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md`](../../docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md)。

**不依赖任何 agent CLI 或模型 API**——只需 bash、grep、node。

## 测试层级

| 层级 | 脚本 | 依赖 | 验证什么 |
|------|------|------|----------|
| **静态** | `test-static.sh` | bash、grep | skill 文件是否包含分档规则与审查循环 |
| **分档** | `test-tier-classification.sh` | node | 17 条用例的档位与 skill 链（规则引擎） |

`test-tier-classification.sh` 与 `test-tier-rules.sh` 等价，前者是推荐入口。

## 运行

```bash
# 全套（推荐）
./tests/tiered-workflow/run-all.sh

# 单独跑
./tests/tiered-workflow/test-static.sh
./tests/tiered-workflow/test-tier-classification.sh
./tests/tiered-workflow/test-tier-classification.sh E02   # 单条
```

## 可选：agent 冒烟测试

默认不跑。若你想用**任意** harness 验证 agent 真会分档，设置环境变量：

```bash
export SUPERPOWERS_AGENT_CMD='your-agent-cli -p'   # 把 prompt 作为最后参数
./tests/tiered-workflow/test-agent-smoke.sh

# 或在 run-all 时一并跑
SUPERPOWERS_AGENT_CMD='...' ./tests/tiered-workflow/run-all.sh
```

`SUPERPOWERS_AGENT_CMD` 不限定 Claude——Cursor、Codex、Pi、自研 CLI 均可，由你配置命令。

## 用例目录

- [`cases.md`](cases.md) — 人工可读：每条 prompt、期望档位、skill 链
- [`cases.json`](cases.json) — 机器可读：自动化断言
- [`prompts/`](prompts/) — 测试 prompt 原文

## 手动会话验收

在任意 agent 的新 session 中逐条发送 `prompts/` 下内容，对照 `cases.md` 观察：

1. 是否先宣告档位
2. 是否走对 skill 链
3. 是否**未**对简单需求写 `docs/superpowers/specs` 或调用 `writing-plans`
