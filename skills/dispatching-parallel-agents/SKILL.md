---
name: dispatching-parallel-agents
description: Use when facing 2+ independent tasks that can be worked on without shared state or sequential dependencies
---

# 分派并行 Agent

## 概述

你将任务委派给具有隔离上下文的专门 agent。通过精确构造它们的指令和上下文，你确保它们保持聚焦并成功完成任务。它们永远不应继承你会话的上下文或历史——你构造的正是它们所需的。这也为你自己的协调工作保留了上下文。

当你有多个不相关的失败（不同的测试文件、不同的子系统、不同的 bug）时，顺序调查会浪费时间。每个调查都是独立的，可以并行进行。

**核心原则：** 每个独立问题域分派一个 agent。让它们并发工作。

## 何时使用

```dot
digraph when_to_use {
    "Multiple failures?" [shape=diamond];
    "Are they independent?" [shape=diamond];
    "Single agent investigates all" [shape=box];
    "One agent per problem domain" [shape=box];
    "Can they work in parallel?" [shape=diamond];
    "Sequential agents" [shape=box];
    "Parallel dispatch" [shape=box];

    "Multiple failures?" -> "Are they independent?" [label="yes"];
    "Are they independent?" -> "Single agent investigates all" [label="no - related"];
    "Are they independent?" -> "Can they work in parallel?" [label="yes"];
    "Can they work in parallel?" -> "Parallel dispatch" [label="yes"];
    "Can they work in parallel?" -> "Sequential agents" [label="no - shared state"];
}
```

**使用场景：**
- 3 个以上测试文件因不同根因失败
- 多个子系统独立地出问题
- 每个问题都可以在不依赖其他问题上下文的情况下理解
- 调查之间无共享状态

**不要使用的场景：**
- 失败相互关联（修一个可能修复其他）
- 需要理解完整系统状态
- Agent 之间会相互干扰

## 模式

### 1. 识别独立域

按出问题的部分对失败分组：
- 文件 A 测试：工具审批流程
- 文件 B 测试：批处理完成行为
- 文件 C 测试：中止功能

每个域都是独立的——修复工具审批不影响中止测试。

### 2. 创建聚焦的 Agent 任务

每个 agent 获得：
- **明确范围：** 一个测试文件或子系统
- **清晰目标：** 让这些测试通过
- **约束：** 不要改其他代码
- **预期输出：** 你发现并修复了什么的总结

### 3. 并行分派

在同一条响应中发出所有三个 subagent 分派——它们并行运行：

```text
Subagent (general-purpose): "Fix agent-tool-abort.test.ts failures"
Subagent (general-purpose): "Fix batch-completion-behavior.test.ts failures"
Subagent (general-purpose): "Fix tool-approval-race-conditions.test.ts failures"
# All three run concurrently.
```

一条响应中多个分派调用 = 并行执行。每条响应一个 = 顺序执行。

### 4. 审阅并整合

当 agent 返回时：
- 阅读每份总结
- 验证修复不冲突
- 运行完整测试套件
- 整合所有变更

## Agent Prompt 结构

好的 agent prompt 是：
1. **聚焦的** - 一个清晰的问题域
2. **自包含的** - 理解问题所需的所有上下文
3. **对输出明确** - agent 应该返回什么？

```markdown
Fix the 3 failing tests in src/agents/agent-tool-abort.test.ts:

1. "should abort tool with partial output capture" - expects 'interrupted at' in message
2. "should handle mixed completed and aborted tools" - fast tool aborted instead of completed
3. "should properly track pendingToolCount" - expects 3 results but gets 0

These are timing/race condition issues. Your task:

1. Read the test file and understand what each test verifies
2. Identify root cause - timing issues or actual bugs?
3. Fix by:
   - Replacing arbitrary timeouts with event-based waiting
   - Fixing bugs in abort implementation if found
   - Adjusting test expectations if testing changed behavior

Do NOT just increase timeouts - find the real issue.

Return: Summary of what you found and what you fixed.
```

## 常见错误

**❌ 太宽泛：** "修复所有测试" - agent 会迷失
**✅ 明确：** "修复 agent-tool-abort.test.ts" - 聚焦的范围

**❌ 无上下文：** "修复竞态条件" - agent 不知道在哪里
**✅ 有上下文：** 粘贴错误消息和测试名

**❌ 无约束：** agent 可能重构一切
**✅ 有约束：** "不要改生产代码" 或 "只修复测试"

**❌ 模糊输出：** "修复它" - 你不知道改了什么
**✅ 明确：** "返回根因和变更的总结"

## 何时不使用

**相关失败：** 修一个可能修复其他——先一起调查
**需要完整上下文：** 理解需要看到整个系统
**探索性调试：** 你还不知道什么坏了
**共享状态：** agent 会相互干扰（编辑相同文件、使用相同资源）

## 来自会话的真实示例

**场景：** 一次大重构后 3 个文件中出现 6 个测试失败

**失败：**
- agent-tool-abort.test.ts：3 个失败（时序问题）
- batch-completion-behavior.test.ts：2 个失败（工具未执行）
- tool-approval-race-conditions.test.ts：1 个失败（执行计数 = 0）

**决策：** 独立域——中止逻辑与批处理完成与竞态条件相互独立

**分派：**
```
Agent 1 → Fix agent-tool-abort.test.ts
Agent 2 → Fix batch-completion-behavior.test.ts
Agent 3 → Fix tool-approval-race-conditions.test.ts
```

**结果：**
- Agent 1：用基于事件的等待替换了超时
- Agent 2：修复了事件结构 bug（threadId 放错位置）
- Agent 3：添加了对异步工具执行完成的等待

**整合：** 所有修复相互独立，无冲突，完整套件全绿

**节省时间：** 3 个问题并行解决 vs 顺序解决

## 关键收益

1. **并行化** - 多个调查同时进行
2. **聚焦** - 每个 agent 范围窄，要追踪的上下文更少
3. **独立性** - agent 之间不相互干扰
4. **速度** - 在 1 个问题的时间里解决 3 个问题

## 验证

agent 返回后：
1. **审阅每份总结** - 理解改了什么
2. **检查冲突** - agent 是否编辑了相同代码？
3. **运行完整套件** - 验证所有修复协同工作
4. **抽查** - agent 可能犯系统性错误

## 现实影响

来自调试会话（2025-10-03）：
- 3 个文件中出现 6 个失败
- 并行分派 3 个 agent
- 所有调查并发完成
- 所有修复成功整合
- agent 变更之间零冲突
