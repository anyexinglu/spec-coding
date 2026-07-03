---
name: verification-before-completion
description: Use when about to claim work is complete, fixed, or passing, before committing or creating PRs - requires running verification commands and confirming output before making any success claims; evidence before assertions always
---

# 完成之前验证

## 概述

在未验证的情况下声称工作完成是不诚实，不是高效。

**核心原则：** 证据先于声称，永远如此。

**违反此规则的字面就是违反此规则的精神。**

## 铁律

```
NO COMPLETION CLAIMS WITHOUT FRESH VERIFICATION EVIDENCE
```

如果你没有在这条消息中运行验证命令，你就不能声称它通过。

## 关卡函数

```
BEFORE claiming any status or expressing satisfaction:

1. IDENTIFY: What command proves this claim?
2. RUN: Execute the FULL command (fresh, complete)
3. READ: Full output, check exit code, count failures
4. VERIFY: Does output confirm the claim?
   - If NO: State actual status with evidence
   - If YES: State claim WITH evidence
5. ONLY THEN: Make the claim

Skip any step = lying, not verifying
```

## 按档位验收

分档来自 `using-superpowers`。验证命令之外，还须对照验收标准：

| 档位 | 验收对照 |
|------|----------|
| **瞬时 trivial** | 用户原始指令或一句话计划：改了什么、验证命令与输出 |
| **轻量 lite** | 对话内批准的一句话计划 |
| **中等 standard** | spec 文件中的「验收标准」章节，逐条核对 |
| **复杂 full** | spec 验收标准 + 当前 slice 的 plan 目标；full 还需确认上线 gate（若适用） |

对照方式：列出每条验收标准 → 指出哪条验证命令或证据满足它 → 标出未满足项（不得声称完成）。

## 常见失败

| 声称 | 需要 | 不充分 |
|-------|----------|----------------|
| 测试通过 | 测试命令输出：0 失败 | 之前的运行、"应该通过" |
| Linter 干净 | Linter 输出：0 错误 | 部分检查、推断 |
| 构建成功 | 构建命令：exit 0 | Linter 通过、日志看起来好 |
| Bug 修复 | 测试原始症状：通过 | 代码改了，假设修好了 |
| 回归测试奏效 | Red-green 循环已验证 | 测试通过一次 |
| Agent 完成 | VCS diff 显示变更 | Agent 报告"success" |
| 需求满足 | 逐行检查清单 | 测试通过 |

## 红旗——停下

- 使用"should"、"probably"、"seems to"
- 在验证之前表达满意（"Great!"、"Perfect!"、"Done!" 等）
- 在不验证的情况下即将 commit/push/PR
- 信任 agent 的成功报告
- 依赖部分验证
- 想着"就这一次"
- 疲倦想结束工作
- **任何暗示成功但未运行验证的措辞**

## 合理化预防

| 借口 | 现实 |
|--------|---------|
| "现在应该奏效了" | 运行验证 |
| "我有信心" | 信心 ≠ 证据 |
| "就这一次" | 无例外 |
| "Linter 通过了" | Linter ≠ 编译器 |
| "Agent 说成功了" | 独立验证 |
| "我累了" | 疲惫 ≠ 借口 |
| "部分检查够了" | 部分什么也不证明 |
| "换个说法所以规则不适用" | 精神高于字面 |

## 关键模式

**测试：**
```
✅ [Run test command] [See: 34/34 pass] "All tests pass"
❌ "Should pass now" / "Looks correct"
```

**回归测试（TDD Red-Green）：**
```
✅ Write → Run (pass) → Revert fix → Run (MUST FAIL) → Restore → Run (pass)
❌ "I've written a regression test" (without red-green verification)
```

**构建：**
```
✅ [Run build] [See: exit 0] "Build passes"
❌ "Linter passed" (linter doesn't check compilation)
```

**需求：**
```
✅ Re-read plan → Create checklist → Verify each → Report gaps or completion
❌ "Tests pass, phase complete"
```

**Agent 委派：**
```
✅ Agent reports success → Check VCS diff → Verify changes → Report actual state
❌ Trust agent report
```

## 为什么这很重要

来自 24 次失败记忆：
- 你的人类伙伴说"我不相信你"——信任破裂
- 未定义的函数被发布——会崩溃
- 缺失的需求被发布——功能不完整
- 在虚假完成上浪费时间 → 纠正 → 返工
- 违反："诚实是核心价值。如果你撒谎，你会被替换。"

## 何时应用

**总是在以下之前：**
- 任何成功/完成声称的变体
- 任何满意的表达
- 任何关于工作状态的积极陈述
- commit、创建 PR、任务完成
- 进入下一个任务
- 委派给 agent

**规则适用于：**
- 精确措辞
- 转述和同义词
- 成功的暗示
- 任何暗示完成/正确性的沟通

## 底线

**验证没有捷径。**

运行命令。阅读输出。然后声称结果。

这不可协商。
