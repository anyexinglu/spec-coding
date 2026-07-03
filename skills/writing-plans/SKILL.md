---
name: writing-plans
description: Use when you have a spec or requirements for a multi-step task, before touching code
---

# 编写计划

## 概述

编写全面的实现计划，假设工程师对我们的代码库零上下文且品味堪忧。记录他们需要知道的一切：每个任务要触及哪些文件、代码、测试、可能需要检查的文档、如何测试它。以小颗粒度任务的形式给出整个计划。DRY。YAGNI。TDD。频繁 commit。

**档位：** 仅用于**中等（standard）**和**复杂（full）**需求。简单档（瞬时/轻量）**不调用**本 skill。full 模式下每个 vertical slice 各写一份 plan。

假设他们是熟练的开发者，但几乎不了解我们的工具集或问题域。假设他们不太懂良好的测试设计。

**开始时宣布：** "我正在使用 writing-plans skill 来创建实现计划。"

**上下文：** 如果在隔离的 worktree 中工作，它应该是在执行时通过 `superpowers:using-git-worktrees` skill 创建的。

**计划保存到：** `docs/superpowers/plans/YYYY-MM-DD-<feature-name>.md`
- （用户对计划位置的偏好优先于此默认值）

## 范围检查

如果规格覆盖多个独立子系统，它应该在头脑风暴期间被分解为子项目规格。如果没有，建议将其拆分为单独的计划——每个子系统一个。每个计划应独立产出可工作、可测试的软件。

## 文件结构

在定义任务之前，先规划要创建或修改哪些文件，以及每个文件负责什么。这是分解决策被锁定的地方。

- 设计具有清晰边界和定义良好接口的单元。每个文件应有一个清晰的职责。
- 你对能一次性放入上下文的代码推理得更好，当文件聚焦时你的编辑也更可靠。偏好更小、聚焦的文件而非做太多事的大文件。
- 一起变更的文件应当住在一起。按职责拆分，而非按技术层。
- 在现有代码库中，遵循已有模式。如果代码库使用大文件，不要单方面重构——但如果你正在修改的文件已经变得难以驾驭，在计划中包含拆分是合理的。

此结构决定任务分解。每个任务应产出独立有意义的、可独立测试的变更。

## 任务大小调整

任务是最小的承载自身测试周期且值得一个全新审查者关卡的单元。在划定任务边界时：把设置、配置、脚手架和文档步骤折叠到需要它们的任务可交付物中；只在审查者可以有意义地拒绝一个任务同时批准其邻居时才拆分。每个任务以一个可独立测试的可交付物结束。

## 小颗粒度任务粒度

**每步是一个动作（2-5 分钟）：**
- "编写失败测试" - 一步
- "运行它确认失败" - 一步
- "实现让测试通过的最小代码" - 一步
- "运行测试确认通过" - 一步
- "Commit" - 一步

## 计划文档头部

**每个计划必须以此头部开始：**

```markdown
# [Feature Name] Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** [One sentence describing what this builds]

**Tier:** standard | full

**Slice:** [slice name if full mode; omit or "N/A" for standard]

**Spec:** [path to spec document this plan implements]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

## Global Constraints

[The spec's project-wide requirements — version floors, dependency limits,
naming and copy rules, platform requirements — one line each, with exact
values copied verbatim from the spec. Every task's requirements implicitly
include this section.]

---
```

## 任务结构

````markdown
### Task N: [Component Name]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks — exact signatures]
- Produces: [what later tasks rely on — exact function names, parameter
  and return types. A task's implementer sees only their own task; this
  block is how they learn the names and types neighboring tasks use.]

- [ ] **Step 1: Write the failing test**

```python
def test_specific_behavior():
    result = function(input)
    assert result == expected
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest tests/path/test.py::test_name -v`
Expected: FAIL with "function not defined"

- [ ] **Step 3: Write minimal implementation**

```python
def function(input):
    return expected
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest tests/path/test.py::test_name -v`
Expected: PASS

- [ ] **Step 5: Commit**

```bash
git add tests/path/test.py src/path/file.py
git commit -m "feat: add specific feature"
```
````

## 禁止占位符

每一步必须包含工程师需要的实际内容。这些是**计划失败** ——永远不要写它们：
- "TBD"、"TODO"、"以后实现"、"填写细节"
- "添加适当的错误处理" / "添加验证" / "处理边界情况"
- "为以上编写测试"（没有实际测试代码）
- "类似于任务 N"（重复代码——工程师可能不按顺序阅读任务）
- 描述做什么但不展示怎么做的步骤（代码步骤需要代码块）
- 引用在任何任务中都未定义的类型、函数或方法

## 记住
- 永远使用精确的文件路径
- 每步包含完整代码——如果某步变更代码，展示代码
- 精确的命令和预期输出
- DRY、YAGNI、TDD、频繁 commit

## 自审

写完完整计划后，以新的眼光审视规格并对照检查计划。这是你自己运行的检查清单——不是 subagent 分派。

**1. 规格覆盖：** 浏览规格中的每个章节/需求。你能指出实现它的任务吗？列出任何缺口。

**2. 占位符扫描：** 在你的计划中搜索红旗——上面"禁止占位符"章节中的任何模式。修复它们。

**3. 类型一致性：** 你在后续任务中使用的类型、方法签名和属性名是否与早期任务中定义的匹配？任务 3 中叫 `clearLayers()` 的函数在任务 7 中变成 `clearFullLayers()` 就是 bug。

如果你发现问题，内联修复。修复后继续到计划文档审查循环。如果你发现没有任务的规格需求，添加该任务。

## 计划文档审查循环

写完完整计划并完成自审后，dispatch plan-document-reviewer subagent。完整 prompt 见 `plan-document-reviewer-prompt.md`，填入 `[PLAN_FILE_PATH]` 和 `[SPEC_FILE_PATH]`。

使用 Task 工具 dispatch general-purpose subagent。

1. Dispatch reviewer
2. 若 Status 为 Issues Found：修复 plan，重新 dispatch，回到步骤 1
3. 若 Status 为 Approved：继续到执行交接
4. 若循环超过 5 次：向人类伙伴请示

**full 模式：** 每个 slice 的 plan 各自走一遍审查循环，全部 Approved 后再进入执行。

## 执行交接

保存计划后，提供执行选择：

**"计划完成并保存到 `docs/superpowers/plans/<filename>.md`。两种执行选项：**

**1. Subagent 驱动（推荐）** - 我为每个任务分派一个全新 subagent，任务之间审查，快速迭代

**2. 内联执行** - 在此会话中使用 executing-plans 执行任务，带检查点的批量执行

**选哪种？"**

**如果选择 Subagent 驱动：**
- **必需的子 skill：** 使用 superpowers:subagent-driven-development
- 每个任务一个全新 subagent + 两阶段审查
- **full 模式默认选此项**

**如果选择内联执行：**
- **必需的子 skill：** 使用 superpowers:executing-plans
- 带审查检查点的批量执行
- **standard 模式默认选此项**
