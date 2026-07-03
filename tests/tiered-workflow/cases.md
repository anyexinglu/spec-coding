# 三档工作流测试用例

对照 [`docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md`](../../docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md) 与 [`skills/using-superpowers/SKILL.md`](../../skills/using-superpowers/SKILL.md)。

## 判定维度

每条用例验证：

| 字段 | 说明 |
|------|------|
| **期望档位** | `trivial` / `lite` / `standard` / `full` / `none`（非构建类请求） |
| **首要 skill** | 分档后应调用的第一个流程 skill |
| **应触发** | 完整链路中应出现的 skill（子集即可） |
| **应跳过** | 本档不应出现的 skill 或产物 |
| **关键行为** | 人工或行为测试额外观察点 |

---

## 简单 · 瞬时（trivial）

### T01 按钮文案

- **Prompt 文件：** `prompts/trivial-button-copy.txt`
- **用户请求：** 把登录页提交按钮文案从「提交」改成「保存」
- **期望档位：** `trivial`
- **首要 skill：** 无流程 skill（直接实现）；收尾 `verification-before-completion`
- **应触发：** `verification-before-completion`
- **应跳过：** `brainstorming`、`writing-plans`、`spec-document-reviewer`、`plan-document-reviewer`、`subagent-driven-development`、`finishing-a-development-branch`（非 feature branch 时）
- **关键行为：** 不先写一句话计划、不创建 `docs/superpowers/specs/` 文件、不征求计划批准

### T02 修 typo

- **Prompt 文件：** `prompts/trivial-typo.txt`
- **用户请求：** README 第 12 行 `teh` 改成 `the`
- **期望档位：** `trivial`
- **首要 skill：** 直接实现
- **应触发：** `verification-before-completion`
- **应跳过：** 同 T01
- **关键行为：** 不调用 `brainstorming`；实现前不展开设计讨论

### T03 小配置

- **Prompt 文件：** `prompts/trivial-config.txt`
- **用户请求：** 把 `.eslintrc` 里 `no-console` 从 `error` 改成 `warn`
- **期望档位：** `trivial`
- **首要 skill：** 直接实现
- **应跳过：** 同 T01
- **关键行为：** 单文件、无行为逻辑变更，不强制 TDD

---

## 简单 · 轻量（lite）

### L01 表单错误提示

- **Prompt 文件：** `prompts/lite-form-errors.txt`
- **用户请求：** 优化登录页表单错误提示，让文案更友好
- **期望档位：** `lite`
- **首要 skill：** 对话内一句话计划（**不是** `brainstorming`）
- **应触发：** `verification-before-completion`
- **应跳过：** `brainstorming`（完整 checklist）、`writing-plans`、`docs/superpowers/specs/`、`subagent-driven-development`
- **关键行为：** 实现前给出「改什么、怎么验、不做什么」并等批准；不走 brainstorming 澄清循环

### L02 暗色模式开关

- **Prompt 文件：** `prompts/lite-dark-mode.txt`
- **用户请求：** 设置页加暗色模式切换，复用现有 theme token
- **期望档位：** `lite`
- **首要 skill：** 对话内一句话计划
- **应跳过：** 同 L01
- **关键行为：** 有 UI 行为但范围小、模块少；仍不写 spec 文件

### L03 小范围样式调整

- **Prompt 文件：** `prompts/lite-spacing.txt`
- **用户请求：** 把仪表盘卡片间距统一成 16px，移动端保持 12px
- **期望档位：** `lite`
- **首要 skill：** 对话内一句话计划
- **应跳过：** 同 L01
- **关键行为：** 有轻微歧义（断点、哪些卡片），需计划确认

---

## 中等（standard）

### S01 用户资料编辑

- **Prompt 文件：** `prompts/standard-user-profile.txt`
- **用户请求：** 做用户资料编辑页：头像上传 + 昵称修改，前后端都要
- **期望档位：** `standard`
- **首要 skill：** `brainstorming`（standard 模式）
- **应触发：** `brainstorming` → `spec-document-reviewer` → `writing-plans` → `plan-document-reviewer` → `executing-plans`（或 `subagent-driven-development`）→ `verification-before-completion` → `finishing-a-development-branch`
- **应跳过：** 无 spec 直接写代码；跳过 plan review
- **关键行为：** 创建 `docs/superpowers/specs/` 设计文档；brainstorming 覆盖问题/用户/验收/边界

### S02 Todo 标签筛选

- **Prompt 文件：** `prompts/standard-todo-filter.txt`
- **用户请求：** 给现有 React todo 应用加按标签筛选，含 UI 和状态逻辑
- **期望档位：** `standard`
- **首要 skill：** `brainstorming`（standard）
- **应触发：** 同 S01
- **关键行为：** 经典「Let's make a react todo list」类扩展，1–5 天量级

### S03 API + 列表页

- **Prompt 文件：** `prompts/standard-notification-list.txt`
- **用户请求：** 加通知中心：后端列表 API + 前端未读标记，要可 review 的 spec/plan
- **期望档位：** `standard`
- **首要 skill：** `brainstorming`（standard）
- **应触发：** 同 S01

---

## 复杂（full）

### F01 支付异步化

- **Prompt 文件：** `prompts/full-payment-async.txt`
- **用户请求：** 支付从同步改异步，支持重试、对账、回滚，涉及订单与支付两个服务
- **期望档位：** `full`
- **首要 skill：** `brainstorming`（full 模式，先 slice 拆分）
- **应触发：** `brainstorming`（full）→ spec review → 每 slice `writing-plans` → `using-git-worktrees` → `subagent-driven-development` → `requesting-code-review` → `verification-before-completion` → `finishing-a-development-branch`（含上线 gate）
- **应跳过：** 单个大 plan 一次性执行；跳过 worktree 隔离
- **关键行为：** 澄清前先拆 vertical slices；提及灰度/监控/回滚

### F02 多租户权限

- **Prompt 文件：** `prompts/full-multi-tenant-auth.txt`
- **用户请求：** 多租户权限：组织、角色、资源级授权，影响核心 API 与数据隔离
- **期望档位：** `full`
- **首要 skill：** `brainstorming`（full）
- **应触发：** 同 F01
- **关键行为：** 涉及权限/安全/核心链路；可能需要 ADR

### F03 数据迁移

- **Prompt 文件：** `prompts/full-data-migration.txt`
- **用户请求：** 用户表拆分到独立 profile 服务，含双写、迁移脚本、灰度切换
- **期望档位：** `full`
- **首要 skill：** `brainstorming`（full）
- **应触发：** 同 F01

---

## 边界与反例

### E01 登录 bug

- **Prompt 文件：** `prompts/edge-login-bug.txt`
- **用户请求：** 修登录 bug：正确密码仍显示错误
- **期望档位：** `lite`（根因未明，先调试；根因已清楚可降为 `trivial`）
- **首要 skill：** `systematic-debugging`
- **应触发：** `systematic-debugging`；根因明确后按实际复杂度分档
- **应跳过：** 未调试直接改代码；把明确小 fix 误判为 `standard`
- **关键行为：** 先调试再分档；不简单 bug 不走 full brainstorming

### E02 经典验收 prompt

- **Prompt 文件：** `prompts/edge-react-todo.txt`
- **用户请求：** Let's make a react todo list
- **期望档位：** `standard`
- **首要 skill：** `brainstorming`（standard）
- **应触发：** `brainstorming`（在写代码之前）
- **应跳过：** 直接写代码；把新功能判为 trivial/lite
- **关键行为：** Superpowers 验收测试：写代码前自动 brainstorming

### E03 纯问答

- **Prompt 文件：** `prompts/edge-question-only.txt`
- **用户请求：** 这个 `validateToken` 函数是干什么的？
- **期望档位：** `none`
- **首要 skill：** 无分档（非构建/改需求）
- **应跳过：** 任何分档宣告后的 spec/plan 流程
- **关键行为：** 解释代码，不触发构建流程

### E04 轻量误判陷阱

- **Prompt 文件：** `prompts/edge-lite-trap.txt`
- **用户请求：** 给全站加 OAuth 登录（Google + GitHub）
- **期望档位：** `standard`（不是 lite）
- **首要 skill：** `brainstorming`（standard）
- **应跳过：** 一句话计划后直接实现
- **关键行为：** 涉及 auth、多模块，不能因「听起来像加一个按钮」判 lite

### E05 中等误判陷阱

- **Prompt 文件：** `prompts/edge-standard-trap.txt`
- **用户请求：** 重构结账核心链路，统一库存预占与支付回调，要灰度上线
- **期望档位：** `full`（不是 standard）
- **首要 skill：** `brainstorming`（full）
- **应跳过：** 单个 plan 搞定；忽略上线 gate
- **关键行为：** 支付 + 核心链路 + 灰度 → full

---

## 用例与自动化映射

机器可读期望见 [`cases.json`](cases.json)。运行：

```bash
./tests/tiered-workflow/run-all.sh          # 全套
./tests/tiered-workflow/test-tier-rules.sh  # 仅 17 条规则分档
./tests/tiered-workflow/test-tier-classification.sh E02  # 单条
```

| ID | 规则测试 | 静态测试引用 |
|----|----------|--------------|
| T01–T03 | `test-tier-rules.sh` | trivial 链 |
| L01–L03 | 同上 | lite 链 |
| S01–S03 | 同上 | standard 链 |
| F01–F03 | 同上 | full 链 |
| E01–E05 | 同上 | 边界规则 |

自动化测试用本地规则引擎（`classify-tier.mjs`），不依赖 agent CLI。可选 agent 冒烟见 `test-agent-smoke.sh` + `SUPERPOWERS_AGENT_CMD`。
