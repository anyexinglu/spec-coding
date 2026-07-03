# 本地 P2C 三档流程设计

## 目标

在 Superpowers 既有 skill 链内，按需求大小调节流程深度。让 agent 在处理简单、中等、复杂需求时选择不同厚度的流程，既保留 Superpowers 的执行纪律，又避免把轻量需求套进过重流程。

## 原则

- 所有计划、说明、评审、收尾反馈默认使用中文。
- 所有修改遵循最小改动原则，先证明必要性，再选择影响面最小、可验证、可回滚的方案。
- 在 Superpowers 既有 skill 链内按需求大小调节深度，不引入平行框架。
- 当需求影响用户可见行为时，必须保留验收证据；UI 需求优先包含浏览器验证。

## 简单需求

适用场景：

- 文案、样式、小配置、小 bug。
- 单文件或少量文件修改。
- 无数据迁移、权限、安全、支付、兼容性风险。
- 预期半天内完成。

**与 Plan Mode 的关系：** 简单需求的本质就是 Plan Mode——在对话里形成计划、获批准、执行、验证。不需要 spec 文件、不需要 `writing-plans`、不需要 SDD。Superpowers 在此档只保留**执行纪律**（先批准再动手、验证先于声称完成），不保留完整流程仪式。

简单需求再分两档（按明显程度，不单独增加第四「总档」）：

### 瞬时（trivial）

用户指令已足够明确，无歧义、无回归风险。例如：「把这个按钮文案改成保存」「修这个 typo」。

流程（≈ Plan Mode 无计划阶段）：

1. 直接实现。
2. `verification-before-completion`：跑最小验证命令，带证据汇报。
3. 一句话交付摘要（改了什么、验证结果）。

**跳过：** 分档宣告、brainstorming、mini-spec、TDD（除非改动行为逻辑）、`finishing-a-development-branch` 四选项菜单（除非当前在待合并的 feature branch 上）。

### 轻量（lite）

有小范围歧义或回归风险，需要一句计划确认。例如：「优化这个表单的错误提示」。

流程（≈ Plan Mode 标准路径）：

1. 在对话内用**一句话计划**确认：改什么、怎么验、不做什么；等用户批准。
2. 最小实现（行为逻辑变更用 TDD 或 `systematic-debugging`，纯文案/样式可跳过 TDD）。
3. `verification-before-completion`。
4. 简短交付摘要。

**跳过：** spec 文件、`writing-plans`、subagent review、`finishing-a-development-branch`（同瞬时，除非在 feature branch 上）。

一句话计划示例（不必套 mini-spec 五字段模板）：

```text
把登录页「登陆」改为「登录」，跑 lint；不改其他文案。
```

可选：若需留痕，把一句话计划贴进 issue 或 PR 描述，**不必**单独写 mini-spec 文档。

Superpowers skill 对应：

| 子档 | 触发 skill |
|------|------------|
| 瞬时 | `verification-before-completion`（必须）；实现时按需 `systematic-debugging` |
| 轻量 | 对话内计划确认（**不**走 brainstorming 完整 checklist）→ 实现 → `verification-before-completion` |
| 在 feature branch 上收尾时 | 才调用 `finishing-a-development-branch` |

不建议：

- 不为简单需求新增 `docs/superpowers/specs` 文档。
- 不调用 `writing-plans`。
- 不启动完整 `subagent-driven-development`。
- 不为改文案、调样式强制走 TDD 全套。
- 不在瞬时/轻量需求结束时弹出 merge/PR 四选项菜单（除非用户已在 feature branch 上且明确要合并）。

## 中等需求

适用场景：

- 1 到 5 天可完成。
- 涉及 UI + API、2 到 5 个模块，或有明确回归风险。
- 需要多人 review，但不需要跨团队治理。

流程：

1. 分档判定为 standard。
2. 使用 `brainstorming` standard 形成设计（澄清问题覆盖 PRD 要点：问题、用户、场景、验收、边界、风险）。
3. 保存设计到 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`。
4. `spec-document-reviewer` 审查循环，直至批准。
5. 使用 `writing-plans` 生成 `docs/superpowers/plans/YYYY-MM-DD-<topic>.md`。
6. `plan-document-reviewer` 审查循环，直至批准。
7. 视任务独立性选择 `executing-plans`（默认）或 `subagent-driven-development`。
8. 对行为变更执行 TDD；对 bug 先做系统化调试。
9. 本地验证，UI 需求包含浏览器或 Playwright 证据。
10. `verification-before-completion`（对照 spec 验收标准）+ 可选 `requesting-code-review` + `finishing-a-development-branch`。

设计文档建议包含：

```text
背景：
问题：
受影响能力：
非目标：
设计方案：
任务边界：
验收标准：
风险与回滚：
验证证据：
```

Superpowers skill 对应：

- 背景/问题/非目标 → `brainstorming` 澄清问题 + spec 文件字段
- 设计方案 → `brainstorming` 呈现设计 + spec 文件
- 任务边界/验收标准 → `writing-plans` 计划头部 + spec 文件
- 受影响能力 → spec 文件字段（能力变化说明，无需独立 delta 或归档流程）
- 规格审查 → `spec-document-reviewer`
- 计划审查 → `plan-document-reviewer`
- 实施 → `executing-plans` 或 `subagent-driven-development`
- 验证 → `verification-before-completion`
- 收尾 → `finishing-a-development-branch` + 收尾检查清单

## 复杂需求

适用场景：

- 跨团队、跨服务、长期项目。
- 涉及权限、支付、安全、数据一致性、迁移、核心链路。
- 需要灰度、监控、回滚和上线计划。

流程：

1. 分档判定为 full。
2. 使用 `brainstorming` full：澄清通过后，先拆分为可独立交付的 vertical slices。
3. 写总体设计文档，必要时增加 ADR。
4. `spec-document-reviewer` 审查循环，直至批准。
5. 每个 slice 单独使用 `writing-plans` 写 plan，避免一次性执行大包任务。
6. 每个 plan 走 `plan-document-reviewer` 审查循环。
7. 使用 `using-git-worktrees` 隔离实施。
8. 默认使用 `subagent-driven-development`，每个任务后做规格合规和代码质量审查。
9. 每个 slice 都必须有测试、浏览器或集成验证证据。
10. 合并前使用 `requesting-code-review` 做最终 branch review。
11. 上线前准备 preview、灰度、监控、回滚方案。
12. `verification-before-completion` + `finishing-a-development-branch`（含上线 gate 与文档沉淀决策）。

复杂需求 gate：

```text
Gate 0：brainstorming 澄清通过（问题、用户、验收、风险）
Gate 1：总体设计通过
Gate 2：架构或 ADR 通过
Gate 3：slice plan 通过
Gate 4：每个 slice 的 TDD、review、验证通过
Gate 5：本地浏览器闭环通过
Gate 6：CI / Preview 通过
Gate 7：灰度、监控、回滚方案通过
```

## 收尾检查

每个需求完成前都必须回答（在 `verification-before-completion` 和 `finishing-a-development-branch` 中执行）：

- 是否满足验收标准？
- 验证命令是什么，结果是什么？
- 是否有浏览器、截图、trace、日志或 CI 证据？
- 是否存在未解决风险？
- 是否需要更新长期文档、runbook、API 文档或监控说明？
- 是否需要回写 PRD、issue 或 release note？

## 推荐 skill 链

- **简单·瞬时**：直接实现 → `verification-before-completion` → 一句话摘要
- **简单·轻量**：对话内一句话计划 → 批准 → 实现 → `verification-before-completion` → 简短摘要
- **中等**：`brainstorming` standard → spec review → `writing-plans` → plan review → `executing-plans` → `verification-before-completion` → `finishing-a-development-branch`
- **复杂**：`brainstorming` full（slice 拆分）→ spec review → `writing-plans` ×N → plan review → `subagent-driven-development` + worktree → branch review → `verification-before-completion` → `finishing-a-development-branch`（含上线 gate）

一句话：简单需求 ≈ Plan Mode + 验证纪律；中等及以上才走完整 Superpowers 链路。
