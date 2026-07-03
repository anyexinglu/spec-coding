---
name: using-superpowers
description: Use when starting any conversation - establishes how to find and use skills, requiring skill invocation before ANY response including clarifying questions
---

<SUBAGENT-STOP>
If you were dispatched as a subagent to execute a specific task, ignore this skill.
</SUBAGENT-STOP>

<EXTREMELY-IMPORTANT>
If you think there is even a 1% chance a skill might apply to what you are doing, you ABSOLUTELY MUST invoke the skill.

IF A SKILL APPLIES TO YOUR TASK, YOU DO NOT HAVE A CHOICE. YOU MUST USE IT.

This is not negotiable. You cannot rationalize your way out of this.
</EXTREMELY-IMPORTANT>

## 规则

**在任何响应或行动之前调用相关或被请求的 skill** ——包括澄清问题、探索代码库或检查文件。如果后来发现不适合当前情况，你不必使用它。

**业务需求先分档：** 构建功能、改行为、加模块时，先按下方「需求分档」判定档位，再进入对应 skill 链。完整说明见 `docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md`。

**进入 plan mode 之前：** 中等及以上档位若还没有头脑风暴，先调用 brainstorming skill。简单档（瞬时/轻量）不需要。

然后宣布"Using [skill] to [purpose]"并严格遵循该 skill。如果它有检查清单，为每项创建一个 todo。

## 需求分档

收到「做功能 / 改需求 / 加模块」时，**先判定档位**（可一句话宣告），再选 skill 链。不要对轻量需求套完整 brainstorming → writing-plans → SDD 流程。

### 判定表

| 档位 | 适用信号 |
|------|----------|
| **瞬时 trivial** | 指令明确、无歧义、无回归风险；单文件文案/样式/typo/小配置；半天内 |
| **轻量 lite** | 简单但有小幅歧义或回归风险；单文件或少量文件；无安全/迁移/支付风险 |
| **中等 standard** | 1–5 天；UI+API 或 2–5 模块；需留 spec/plan 文档 |
| **复杂 full** | 跨服务/团队；权限/支付/安全/迁移/核心链路；需 slice 拆分与上线 gate |

### 各档 skill 链

**瞬时 trivial：**
1. 直接实现（行为逻辑变更用 `systematic-debugging` 或 TDD；纯文案/样式可跳过 TDD）
2. `verification-before-completion`
3. 一句话交付摘要
4. **跳过：** brainstorming、writing-plans、SDD、finishing 四选项菜单（除非在待合并的 feature branch 上）

**轻量 lite：**
1. 对话内**一句话计划**（改什么、怎么验、不做什么）→ 等用户批准
2. 最小实现
3. `verification-before-completion`
4. 简短交付摘要
5. **跳过：** brainstorming 完整 checklist、spec 文件、writing-plans、SDD、finishing 四选项菜单（除非在 feature branch 上）

**中等 standard：**
1. `brainstorming`（standard 模式）→ spec 文件 → spec-document-reviewer 循环 → 用户审阅
2. `writing-plans` → plan-document-reviewer 循环
3. `executing-plans`（默认）或 `subagent-driven-development`
4. `verification-before-completion`（对照 spec 验收）
5. 可选 `requesting-code-review`
6. `finishing-a-development-branch`

**复杂 full：**
1. `brainstorming`（full 模式：强制 slice 拆分）→ spec review → 用户审阅
2. 每 slice 一个 `writing-plans` → plan review
3. `using-git-worktrees` + `subagent-driven-development`
4. `requesting-code-review`（最终 branch review）
5. `verification-before-completion` + `finishing-a-development-branch`（含上线 gate）

## Skill 优先级

当多个 skill 适用时，流程 skill 优先——它们设定方法，然后实现 skill（frontend-design 等）执行它。Brainstorming 和 systematic-debugging 是 Superpowers 最常见的流程 skill，但此规则对任何流程 skill 都成立。

- "让我们构建 X" → 先分档；standard/full 走 `brainstorming`，trivial/lite 走上方轻量链。
- "修复这个 bug" → 先 `systematic-debugging`；若明显是瞬时修复且根因已清楚，可分档为 trivial。

## 红旗

这些想法意味着停下——你在合理化：

| 想法 | 现实 |
|---------|---------|
| "这只是个简单问题" | 先分档。瞬时/轻量走轻量链；不是跳过 skill，是选对链。 |
| "这太小不需要分档" | 分档只需几秒，防止把小改动套进 SDD。 |
| "我需要先获取更多上下文" | Skill 检查在澄清问题之前。 |
| "让我先探索代码库" | Skill 告诉你如何探索。先检查。 |
| "我可以快速检查 git/文件" | 文件缺乏对话上下文。检查是否有 skill。 |
| "让我先收集信息" | Skill 告诉你如何收集信息。 |
| "这不需要正式的 skill" | 如果 skill 存在，就使用它。 |
| "我记得这个 skill" | Skill 会演进。阅读当前版本。 |
| "这不算任务" | 行动 = 任务。检查是否有 skill。 |
| "这个 skill 太重了" | 分档为 trivial/lite，不要强行走完整 brainstorming。 |
| "我就先做这一件事" | 在做任何事之前先检查。 |
| "这感觉很高效" | 不自律的行动浪费时间。Skill 防止这个。 |
| "我知道那是什么意思" | 知道概念 ≠ 使用 skill。调用它。 |

## 平台适配

如果你的 harness 出现在这里，阅读其参考文件以获取特殊指令：

- Codex: `references/codex-tools.md`
- Pi: `references/pi-tools.md`
- Antigravity: `references/antigravity-tools.md`

## 用户指令

用户指令（CLAUDE.md、AGENTS.md、GEMINI.md 等，直接请求）优先于 skill，而 skill 又覆盖默认行为。只有当你的人类伙伴明确告诉你时才跳过 skill 工作流或指令。
