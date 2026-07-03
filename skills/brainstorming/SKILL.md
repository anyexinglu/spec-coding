---
name: brainstorming
description: "You MUST use this before any creative work - creating features, building components, adding functionality, or modifying behavior. Explores user intent, requirements and design before implementation."
---

# 将想法头脑风暴为设计

通过自然的协作对话，帮助将想法转化为完整的设计和规格。

先了解当前项目上下文，然后逐个提问以细化想法。一旦你理解了要构建什么，就呈现设计并获得用户批准。

**档位：** 本 skill 仅用于**中等（standard）**和**复杂（full）**需求。简单档（瞬时/轻量）由 `using-superpowers` 轻量链处理，**不要**调用本 skill。进入时确认模式：`standard` 或 `full`（来自分档判定）。

<HARD-GATE>
在呈现设计并获得用户批准之前，不要调用任何实现 skill、编写任何代码、搭建任何项目或采取任何实现行动。
</HARD-GATE>

## 反模式："这太简单了，不需要设计"

未经检查的假设造成返工。简单需求应分档为瞬时/轻量，走 `using-superpowers` 轻量链（对话内一句话计划 + 验证），而非调用本 skill。进入本 skill 的需求都需要书面 spec——但设计篇幅仍可按章节复杂度调节（简单章节几句话即可）。

## 模式：standard 与 full

| 模式 | 额外要求 |
|------|----------|
| **standard** | 范围适合单个 spec + 单个 plan |
| **full** | 必须先拆分为可独立交付的 vertical slices；总体设计含 ADR 指针（若涉及架构决策）；每个 slice 独立 spec → plan → 实现周期 |

**full 模式：** 在提出详细澄清问题之前，若请求跨多个独立子系统或需长期分阶段交付，立即做 slice 分解。对**第一个 slice** 走下方 checklist；其余 slice 各自重新走完整周期。

## 检查清单

你必须为以下每一项创建一个任务，并按顺序完成：

1. **探索项目上下文** — 检查文件、文档、最近的 commit
2. **在恰当时机提供可视化伴侣** — 不要一开始就提供。第一次出现某个问题用展示比用描述更清晰时，再在那个时刻提供（作为独立消息）；用户批准后，其浏览器标签页会为你打开。如果始终没有出现适合可视化的问题，永远不要提供。参见下方的可视化伴侣部分。
3. **提出澄清问题** — 一次一个，理解目的/约束/成功标准（覆盖：问题、用户、场景、验收、边界、风险）
4. **提出 2-3 种方案** — 包含权衡和你的推荐
5. **呈现设计** — 按复杂度分节呈现，每节后获得用户批准
6. **编写设计文档** — 保存到 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md` 并 commit
7. **规格自审** — 快速内联检查占位符、矛盾、歧义、范围（见下文）
8. **规格文档审查循环** — dispatch spec-document-reviewer subagent（见 `spec-document-reviewer-prompt.md`），有问题则修复后重新审查，直至 Approved
9. **用户审阅书面规格** — 在继续之前请用户审阅规格文件
10. **过渡到实现** — 调用 writing-plans skill 创建实现计划（full 模式：仅当前 slice 的 plan）

## 流程图

```dot
digraph brainstorming {
    "Explore project context" [shape=box];
    "Ask clarifying questions" [shape=box];
    "Propose 2-3 approaches" [shape=box];
    "Present design sections" [shape=box];
    "User approves design?" [shape=diamond];
    "Write design doc" [shape=box];
    "Spec self-review\n(fix inline)" [shape=box];
    "Dispatch spec-document-reviewer" [shape=box];
    "Reviewer approved?" [shape=diamond];
    "User reviews spec?" [shape=diamond];
    "Invoke writing-plans skill" [shape=doublecircle];

    "Explore project context" -> "Ask clarifying questions";
    "Ask clarifying questions" -> "Propose 2-3 approaches";
    "Propose 2-3 approaches" -> "Present design sections";
    "Present design sections" -> "User approves design?";
    "User approves design?" -> "Present design sections" [label="no, revise"];
    "User approves design?" -> "Write design doc" [label="yes"];
    "Write design doc" -> "Spec self-review\n(fix inline)";
    "Spec self-review\n(fix inline)" -> "Dispatch spec-document-reviewer";
    "Dispatch spec-document-reviewer" -> "Reviewer approved?";
    "Reviewer approved?" -> "Write design doc" [label="issues found"];
    "Reviewer approved?" -> "User reviews spec?" [label="approved"];
    "User reviews spec?" -> "Write design doc" [label="changes requested"];
    "User reviews spec?" -> "Invoke writing-plans skill" [label="approved"];
}
```

**终态是调用 writing-plans。** 不要调用 frontend-design、mcp-builder 或任何其他实现 skill。你在头脑风暴之后唯一要调用的 skill 是 writing-plans。

## 流程

**理解想法：**

- 先查看当前项目状态（文件、文档、最近的 commit）
- 在提出详细问题之前，先评估范围：如果请求描述了多个独立子系统（例如"构建一个包含聊天、文件存储、计费和分析的平台"），立即指出这一点。不要把问题花在细化一个需要先分解的项目的细节上。
- 如果项目对单个规格来说太大，帮助用户分解为子项目：独立的部分有哪些、它们如何关联、应该按什么顺序构建？然后通过正常的设计流程对第一个子项目进行头脑风暴。每个子项目都有自己独立的规格 → 计划 → 实现周期。
- 对于范围合适的项目，逐个提问以细化想法
- 尽可能使用多选题，但开放式问题也可以
- 每条消息只问一个问题——如果某个主题需要更多探索，把它拆成多个问题
- 专注于理解：目的、约束、成功标准

**探索方案：**

- 提出 2-3 种不同方案及其权衡
- 以对话方式呈现选项，附上你的推荐和理由
- 先讲你推荐的方案并解释原因

**呈现设计：**

- 一旦你认为自己理解了要构建什么，就呈现设计
- 按各部分的复杂度调整篇幅：简单的内容用几句话，细致的内容最多 200-300 字
- 每节后询问目前看起来是否合理
- 涵盖：架构、组件、数据流、错误处理、测试
- 如果某处不合理，准备好回头澄清

**为隔离性和清晰性而设计：**

- 将系统拆分为更小的单元，每个单元有一个明确目的，通过定义良好的接口通信，并能被独立理解和测试
- 对于每个单元，你应该能回答：它做什么、怎么使用它、它依赖什么？
- 别人能否在不读其内部实现的情况下理解一个单元做什么？你能否在不破坏使用方的情况下改动内部实现？如果不能，边界还需要打磨。
- 更小、边界良好的单元也更容易让你处理——你能更好地推理可一次性放入上下文的代码，当文件聚焦时你的编辑也更可靠。当一个文件变得很大，那通常是一种信号，说明它承担了太多职责。

**在现有代码库中工作：**

- 在提出变更之前先探索现有结构。遵循现有模式。
- 如果现有代码存在影响当前工作的问题（例如一个文件变得过大、边界不清、职责纠缠），将针对性的改进作为设计的一部分——就像一个好的开发者在他们工作的代码中会做的那样。
- 不要提出无关的重构。保持聚焦于服务于当前目标的内容。

## 设计之后

**文档：**

- 将经过验证的设计（规格）写入 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`
  - （用户对规格位置的偏好优先于此默认值）
- 如果可用，使用 elements-of-style:writing-clearly-and-concisely skill
- 将设计文档 commit 到 git

**规格自审：**
写完规格文档后，以新的眼光审视它：

1. **占位符扫描：** 有没有"TBD"、"TODO"、不完整的章节或模糊的需求？修复它们。
2. **内部一致性：** 各章节是否相互矛盾？架构是否与功能描述匹配？
3. **范围检查：** 这是否聚焦到足以作为单个实现计划，还是需要分解？
4. **歧义检查：** 是否有任何需求可以被解读为两种不同含义？如果是，选择一种并明确表达。

内联修复任何问题。修复后继续到规格文档审查循环。

**规格文档审查循环：**

使用 Task 工具 dispatch general-purpose subagent。完整 prompt 见 `spec-document-reviewer-prompt.md`，填入 `[SPEC_FILE_PATH]`。

1. Dispatch reviewer
2. 若 Status 为 Issues Found：修复 spec，重新 dispatch，回到步骤 1
3. 若 Status 为 Approved：继续到用户审阅
4. 若循环超过 5 次：向人类伙伴请示是否继续、带已知问题批准或中止

**用户审阅关卡：**
规格审阅循环通过后，在继续之前请用户审阅书面规格：

> "规格已写入并 commit 到 `<path>`。请审阅，在我们开始编写实现计划之前告诉我是否要做任何修改。"

等待用户的回复。如果他们要求修改，进行修改并重新运行规格审阅循环。只有在用户批准后才继续。

**实现：**

- 调用 writing-plans skill 创建详细的实现计划
- 不要调用任何其他 skill。writing-plans 是下一步。

## 关键原则

- **一次只问一个问题** - 不要用多个问题让用户不知所措
- **优先使用多选题** - 在可能的情况下比开放式问题更易回答
- **果断应用 YAGNI** - 从所有设计中移除不必要的功能
- **探索替代方案** - 在确定之前总是提出 2-3 种方案
- **增量验证** - 呈现设计，获得批准后再继续
- **保持灵活** - 当某事不合理时回头澄清

## 可视化伴侣

一个基于浏览器的伴侣，用于在头脑风暴期间展示模型图、图表和可视化选项。作为一种工具提供——不是一种模式。接受伴侣意味着它可用于受益于可视化处理的问题；这并不意味着每个问题都要经过浏览器。

**提供伴侣（恰当时机）：** 不要一开始就提供。等到某个问题用展示比用讲述更清晰时——一个真正的模型图/布局/图表问题，而不仅仅是 UI *话题*。第一次发生时，在那一刻作为独立消息提供：
> "接下来这部分如果我展示给你看可能更容易——我们进行的过程中我可以在浏览器标签页里制作模型图、图表和对比。它还比较新，可能会消耗较多 token。要我开吗？我会为你打开它。"

**这个提议必须是独立的消息。** 只包含提议——不要有澄清问题、总结或其他内容。等待用户的回复。如果他们接受，用 `--open` 启动服务器，这样他们的浏览器会自动打开第一屏。如果他们拒绝，继续纯文本方式，除非他们主动提起，否则不要再提供。

**逐问题决定：** 即使用户接受了伴侣，也要为每个问题单独决定使用浏览器还是终端。判断标准是：**用户通过看到它比通过读到它能理解得更好吗？**

- **使用浏览器** 展示本身就是可视化的内容——模型图、线框图、布局对比、架构图、并排的可视化设计
- **使用终端** 展示本身就是文本的内容——需求问题、概念选择、权衡列表、A/B/C/D 文本选项、范围决策

一个关于 UI 话题的问题并不自动是可视化问题。"在这个上下文中 personality 是什么意思？"是一个概念问题——使用终端。"哪种向导布局更好？"是一个可视化问题——使用浏览器。

如果他们同意使用伴侣，在继续之前阅读详细指南：
`skills/brainstorming/visual-companion.md`
