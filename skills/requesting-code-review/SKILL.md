---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements
---

# 请求代码审查

分派一个代码审查 subagent，在问题级联之前发现它们。审查者获得精确构造的上下文用于评估——永远不是你会话的历史。这让审查者聚焦于工作产物，而非你的思考过程，并为你自己的后续工作保留了上下文。

**核心原则：** 尽早审查，频繁审查。

## 何时请求审查

**强制：**
- 在 subagent 驱动开发中每个任务之后
- 完成主要功能之后
- merge 到 main 之前

**可选但有价值：**
- 卡住时（新视角）
- 重构之前（基线检查）
- 修复复杂 bug 之后

## 如何请求

**1. 获取 git SHA：**
```bash
BASE_SHA=$(git rev-parse HEAD~1)  # or origin/main
HEAD_SHA=$(git rev-parse HEAD)
```

**2. 分派代码审查 subagent：**

分派一个 `general-purpose` subagent，填充 [code-reviewer.md](code-reviewer.md) 中的模板

**占位符：**
- `{DESCRIPTION}` - 你构建的内容简述
- `{PLAN_OR_REQUIREMENTS}` - 它应该做什么
- `{BASE_SHA}` - 起始 commit
- `{HEAD_SHA}` - 结束 commit

**3. 根据反馈行动：**
- 立即修复 Critical 问题
- 在继续之前修复 Important 问题
- 记录 Minor 问题留待以后
- 如果审查者错了，用理由反驳

## 示例

```
[Just completed Task 2: Add verification function]

You: Let me request code review before proceeding.

BASE_SHA=$(git log --oneline | grep "Task 1" | head -1 | awk '{print $1}')
HEAD_SHA=$(git rev-parse HEAD)

[Dispatch code reviewer subagent]
  DESCRIPTION: Added verifyIndex() and repairIndex() with 4 issue types
  PLAN_OR_REQUIREMENTS: Task 2 from docs/superpowers/plans/deployment-plan.md
  BASE_SHA: a7981ec
  HEAD_SHA: 3df7661

[Subagent returns]:
  Strengths: Clean architecture, real tests
  Issues:
    Important: Missing progress indicators
    Minor: Magic number (100) for reporting interval
  Assessment: Ready to proceed

You: [Fix progress indicators]
[Continue to Task 3]
```

## 与工作流的集成

**Subagent 驱动开发：**
- 在每个任务之后审查
- 在问题累积之前发现
- 在进入下一个任务之前修复

**执行计划：**
- 在每个任务后或自然检查点审查
- 获取反馈，应用，继续

**临时开发：**
- merge 前审查
- 卡住时审查

## 红旗

**绝不：**
- 因为"很简单"就跳过审查
- 忽略 Critical 问题
- 带着未修复的 Important 问题继续
- 与有效的技术反馈争论

**如果审查者错了：**
- 用技术推理反驳
- 展示证明其有效的代码/测试
- 请求澄清

参见模板：[code-reviewer.md](code-reviewer.md)
