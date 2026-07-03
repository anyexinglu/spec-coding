---
name: receiving-code-review
description: Use when receiving code review feedback, before implementing suggestions, especially if feedback seems unclear or technically questionable - requires technical rigor and verification, not performative agreement or blind implementation
---

# 代码审查接收

## 概述

代码审查需要技术评估，而非情绪表演。

**核心原则：** 先验证再实现。先询问再假设。技术正确性高于社交舒适。

## 响应模式

```
WHEN receiving code review feedback:

1. READ: Complete feedback without reacting
2. UNDERSTAND: Restate requirement in own words (or ask)
3. VERIFY: Check against codebase reality
4. EVALUATE: Technically sound for THIS codebase?
5. RESPOND: Technical acknowledgment or reasoned pushback
6. IMPLEMENT: One item at a time, test each
```

## 禁止的响应

**绝不：**
- "你说得对！"（明确违反指令文件）
- "好观点！" / "出色的反馈！"（表演性）
- "让我现在就实现"（在验证之前）

**应当：**
- 重述技术需求
- 提出澄清问题
- 如果不对，用技术理由反驳
- 直接开始工作（行动胜于言辞）

## 处理不清晰的反馈

```
IF any item is unclear:
  STOP - do not implement anything yet
  ASK for clarification on unclear items

WHY: Items may be related. Partial understanding = wrong implementation.
```

**示例：**
```
你的人类伙伴："修复 1-6"
你理解 1、2、3、6。对 4、5 不清楚。

❌ 错误：现在实现 1、2、3、6，稍后问 4、5
✅ 正确："我理解 1、2、3、6。在继续之前需要对 4 和 5 做澄清。"
```

## 按来源处理

### 来自你的人类伙伴
- **可信** ——理解后实现
- 如果范围不清，**仍然要问**
- **不要表演性附和**
- **直接行动** 或技术性确认

### 来自外部审查者
```
BEFORE implementing:
  1. Check: Technically correct for THIS codebase?
  2. Check: Breaks existing functionality?
  3. Check: Reason for current implementation?
  4. Check: Works on all platforms/versions?
  5. Check: Does reviewer understand full context?

IF suggestion seems wrong:
  Push back with technical reasoning

IF can't easily verify:
  Say so: "I can't verify this without [X]. Should I [investigate/ask/proceed]?"

IF conflicts with your human partner's prior decisions:
  Stop and discuss with your human partner first
```

**你的人类伙伴的规则：** "外部反馈——要持怀疑态度，但仔细核查"

## 对"专业"功能的 YAGNI 检查

```
IF reviewer suggests "implementing properly":
  grep codebase for actual usage.

  IF unused: "This endpoint isn't called. Remove it (YAGNI)?"
  IF used: Then implement properly
```

**你的人类伙伴的规则：** "你和审查者都向我汇报。如果我们不需要这个功能，就不要加。"

## 实现顺序

```
FOR multi-item feedback:
  1. Clarify anything unclear FIRST
  2. Then implement in this order:
     - Blocking issues (breaks, security)
     - Simple fixes (typos, imports)
     - Complex fixes (refactoring, logic)
  3. Test each fix individually
  4. Verify no regressions
```

## 何时反驳

在以下情况反驳：
- 建议破坏现有功能
- 审查者缺乏完整上下文
- 违反 YAGNI（未使用的功能）
- 对此技术栈在技术上不正确
- 存在遗留/兼容性原因
- 与你的人类伙伴的架构决策冲突

**如何反驳：**
- 使用技术推理，而非防御性
- 提出具体问题
- 引用可工作的测试/代码
- 如果涉及架构，让你的人类伙伴参与

**如果你不习惯公开反驳：** 说出这种紧张，然后告诉你伙伴你看到的问题。他们会欣赏你的诚实。

## 确认正确的反馈

当反馈确实正确时：
```
✅ "Fixed. [Brief description of what changed]"
✅ "Good catch - [specific issue]. Fixed in [location]."
✅ [Just fix it and show in the code]

❌ "You're absolutely right!"
❌ "Great point!"
❌ "Thanks for catching that!"
❌ "Thanks for [anything]"
❌ ANY gratitude expression
```

**为什么不感谢：** 行动说明一切。直接修复。代码本身就表明你听到了反馈。

**如果你发现自己要写"Thanks"：** 删除它。改为陈述修复。

## 优雅地纠正你的反驳

如果你反驳了但错了：
```
✅ "You were right - I checked [X] and it does [Y]. Implementing now."
✅ "Verified this and you're correct. My initial understanding was wrong because [reason]. Fixing."

❌ Long apology
❌ Defending why you pushed back
❌ Over-explaining
```

事实性地陈述纠正并继续。

## 常见错误

| 错误 | 修复 |
|---------|-----|
| 表演性附和 | 陈述需求或直接行动 |
| 盲目实现 | 先对照代码库验证 |
| 不测试就批量处理 | 一次一个，每个都测试 |
| 假设审查者是对的 | 检查是否破坏了东西 |
| 回避反驳 | 技术正确性 > 舒适 |
| 部分实现 | 先澄清所有条目 |
| 无法验证却继续 | 陈述限制，请求方向 |

## 真实示例

**表演性附和（差）：**
```
审查者："移除遗留代码"
❌ "你说得对！让我移除那个……"
```

**技术验证（好）：**
```
审查者："移除遗留代码"
✅ "核查中……构建目标是 10.15+，此 API 需要 13+。为了向后兼容需要遗留代码。当前实现 bundle ID 错误——修复它还是放弃 pre-13 支持？"
```

**YAGNI（好）：**
```
审查者："实现完整的指标追踪，带数据库、日期过滤、CSV 导出"
✅ "已 grep 代码库——没有任何地方调用此端点。移除它（YAGNI）？还是有我遗漏的用法？"
```

**不清晰条目（好）：**
```
你的人类伙伴："修复条目 1-6"
你理解 1、2、3、6。对 4、5 不清楚。
✅ "理解 1、2、3、6。在实现之前需要对 4 和 5 做澄清。"
```

## GitHub 评论串回复

在 GitHub 上回复行内审查评论时，在评论串中回复（`gh api repos/{owner}/{repo}/pulls/{pr}/comments/{id}/replies`），而不是作为顶层 PR 评论。

## 底线

**外部反馈 = 待评估的建议，而非必须服从的命令。**

验证。质疑。然后实现。

不要表演性附和。始终保持技术严谨。
