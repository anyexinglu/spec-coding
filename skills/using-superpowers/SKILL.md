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

**进入 plan mode 之前：** 如果你还没有头脑风暴，先调用 brainstorming skill。

然后宣布"Using [skill] to [purpose]"并严格遵循该 skill。如果它有检查清单，为每项创建一个 todo。

## Skill 优先级

当多个 skill 适用时，流程 skill 优先——它们设定方法，然后实现 skill（frontend-design 等）执行它。Brainstorming 和 systematic-debugging 是 Superpowers 最常见的流程 skill，但此规则对任何流程 skill 都成立。

- "让我们构建 X" → 先 superpowers:brainstorming，然后实现 skill。
- "修复这个 bug" → 先 superpowers:systematic-debugging，然后领域 skill。

## 红旗

这些想法意味着停下——你在合理化：

| 想法 | 现实 |
|---------|---------|
| "这只是个简单问题" | 问题就是任务。检查是否有 skill。 |
| "我需要先获取更多上下文" | Skill 检查在澄清问题之前。 |
| "让我先探索代码库" | Skill 告诉你如何探索。先检查。 |
| "我可以快速检查 git/文件" | 文件缺乏对话上下文。检查是否有 skill。 |
| "让我先收集信息" | Skill 告诉你如何收集信息。 |
| "这不需要正式的 skill" | 如果 skill 存在，就使用它。 |
| "我记得这个 skill" | Skill 会演进。阅读当前版本。 |
| "这不算任务" | 行动 = 任务。检查是否有 skill。 |
| "这个 skill 太重了" | 简单的事情会变复杂。使用它。 |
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
