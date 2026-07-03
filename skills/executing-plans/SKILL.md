---
name: executing-plans
description: Use when you have a written implementation plan to execute in a separate session with review checkpoints
---

# 执行计划

## 概述

加载计划，批判性审阅，执行所有任务，完成后报告。

**开始时宣布：** "我正在使用 executing-plans skill 来实现这个计划。"

**注意：** 告诉你的人类伙伴，Superpowers 在可以访问 subagent 时表现得好得多。如果运行在支持 subagent 的平台上（Claude Code、Codex CLI、Codex App 和 Copilot CLI 都符合条件；参见 `../using-superpowers/references/` 中的各平台工具参考），其工作质量会显著更高。如果 subagent 可用，请使用 superpowers:subagent-driven-development 而非此 skill。

## 流程

### 步骤 1：加载并审阅计划
1. 读取计划文件
2. 批判性审阅——识别对计划的任何问题或顾虑
3. 如有顾虑：在开始前向你的人类伙伴提出
4. 如无顾虑：为计划项创建 todo 并继续

### 步骤 2：执行任务

对每个任务：
1. 标记为 in_progress
2. 严格按照每个步骤执行（计划包含小颗粒度的步骤）
3. 按规定运行验证
4. 标记为 completed

### 步骤 3：完成开发

所有任务完成并验证后：
- 宣布："我正在使用 finishing-a-development-branch skill 来完成这项工作。"
- **必需的子 skill：** 使用 superpowers:finishing-a-development-branch
- 按照该 skill 验证测试、呈现选项、执行选择

## 何时停下来寻求帮助

**在以下情况立即停止执行：**
- 遇到阻塞（缺少依赖、测试失败、指令不清）
- 计划存在导致无法开始的关键缺口
- 你不理解某条指令
- 验证反复失败

**宁可请求澄清，也不要猜测。**

## 何时回到更早的步骤

**在以下情况回到审阅（步骤 1）：**
- 伙伴根据你的反馈更新了计划
- 根本方法需要重新思考

**不要硬闯阻塞** ——停下来询问。

## 记住
- 先批判性审阅计划
- 严格按照计划步骤执行
- 不要跳过验证
- 计划要求时引用相应 skill
- 遇阻时停下，不要猜测
- 未经用户明确同意，永远不要在 main/master branch 上开始实现

## 集成

**必需的工作流 skill：**
- **superpowers:using-git-worktrees** - 确保隔离的工作空间（创建一个或验证已有的）
- **superpowers:writing-plans** - 创建此 skill 执行的计划
- **superpowers:finishing-a-development-branch** - 所有任务完成后完成开发
