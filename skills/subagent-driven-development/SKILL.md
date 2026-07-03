---
name: subagent-driven-development
description: Use when executing implementation plans with independent tasks in the current session
---

# Subagent 驱动开发

通过为每个任务分派一个全新的实现者 subagent 来执行计划，每个任务后进行任务审查（规格合规 + 代码质量），并在结束时进行广泛的整支 branch 审查。

**为什么用 subagent：** 你将任务委派给具有隔离上下文的专门 agent。通过精确构造它们的指令和上下文，你确保它们保持聚焦并成功完成任务。它们永远不应继承你会话的上下文或历史——你构造的正是它们所需的。这也为你自己的协调工作保留了上下文。

**核心原则：** 每个任务一个全新 subagent + 任务审查（规格 + 质量）+ 最后的广泛审查 = 高质量、快速迭代

**叙述：** 在工具调用之间，最多叙述一行短文——账本和工具结果承载记录。

**持续执行：** 不要在任务之间停下来与你的人类伙伴确认。执行计划中的所有任务，不要停。停下来的唯一理由是：你无法解决的 BLOCKED 状态、确实阻碍进展的歧义，或所有任务完成。"要我继续吗？"提示和进度总结浪费他们的时间——他们要你执行计划，那就执行。

## 何时使用

```dot
digraph when_to_use {
    "Have implementation plan?" [shape=diamond];
    "Tasks mostly independent?" [shape=diamond];
    "Stay in this session?" [shape=diamond];
    "subagent-driven-development" [shape=box];
    "executing-plans" [shape=box];
    "Manual execution or brainstorm first" [shape=box];

    "Have implementation plan?" -> "Tasks mostly independent?" [label="yes"];
    "Have implementation plan?" -> "Manual execution or brainstorm first" [label="no"];
    "Tasks mostly independent?" -> "Stay in this session?" [label="yes"];
    "Tasks mostly independent?" -> "Manual execution or brainstorm first" [label="no - tightly coupled"];
    "Stay in this session?" -> "subagent-driven-development" [label="yes"];
    "Stay in this session?" -> "executing-plans" [label="no - parallel session"];
}
```

**对比 Executing Plans（并行会话）：**
- 同一会话（无上下文切换）
- 每个任务一个全新 subagent（无上下文污染）
- 每个任务后审查（规格合规 + 代码质量），结束时广泛审查
- 更快迭代（任务之间无人工介入）

## 流程

```dot
digraph process {
    rankdir=TB;

    subgraph cluster_per_task {
        label="Per Task";
        "Dispatch implementer subagent (./implementer-prompt.md)" [shape=box];
        "Implementer subagent asks questions?" [shape=diamond];
        "Answer questions, provide context" [shape=box];
        "Implementer subagent implements, tests, commits, self-reviews" [shape=box];
        "Write diff file, dispatch task reviewer subagent (./task-reviewer-prompt.md)" [shape=box];
        "Task reviewer reports spec ✅ and quality approved?" [shape=diamond];
        "Dispatch fix subagent for Critical/Important findings" [shape=box];
        "Mark task complete in todo list and progress ledger" [shape=box];
    }

    "Read plan, note context and global constraints, create todos" [shape=box];
    "More tasks remain?" [shape=diamond];
    "Dispatch final code reviewer subagent (../requesting-code-review/code-reviewer.md)" [shape=box];
    "Use superpowers:finishing-a-development-branch" [shape=box style=filled fillcolor=lightgreen];

    "Read plan, note context and global constraints, create todos" -> "Dispatch implementer subagent (./implementer-prompt.md)";
    "Dispatch implementer subagent (./implementer-prompt.md)" -> "Implementer subagent asks questions?";
    "Implementer subagent asks questions?" -> "Answer questions, provide context" [label="yes"];
    "Answer questions, provide context" -> "Dispatch implementer subagent (./implementer-prompt.md)";
    "Implementer subagent asks questions?" -> "Implementer subagent implements, tests, commits, self-reviews" [label="no"];
    "Implementer subagent implements, tests, commits, self-reviews" -> "Write diff file, dispatch task reviewer subagent (./task-reviewer-prompt.md)";
    "Write diff file, dispatch task reviewer subagent (./task-reviewer-prompt.md)" -> "Task reviewer reports spec ✅ and quality approved?";
    "Task reviewer reports spec ✅ and quality approved?" -> "Dispatch fix subagent for Critical/Important findings" [label="no"];
    "Dispatch fix subagent for Critical/Important findings" -> "Write diff file, dispatch task reviewer subagent (./task-reviewer-prompt.md)" [label="re-review"];
    "Task reviewer reports spec ✅ and quality approved?" -> "Mark task complete in todo list and progress ledger" [label="yes"];
    "Mark task complete in todo list and progress ledger" -> "More tasks remain?";
    "More tasks remain?" -> "Dispatch implementer subagent (./implementer-prompt.md)" [label="yes"];
    "More tasks remain?" -> "Dispatch final code reviewer subagent (../requesting-code-review/code-reviewer.md)" [label="no"];
    "Dispatch final code reviewer subagent (../requesting-code-review/code-reviewer.md)" -> "Use superpowers:finishing-a-development-branch";
}
```

## 预审计划审查

在分派任务 1 之前，扫描一次计划以发现冲突：

- 相互矛盾或与计划的 Global Constraints 矛盾的任务
- 计划明确要求但审查 rubric 视为缺陷的任何内容（不断言任何内容的测试、逻辑块的逐字复制）

把你发现的一切作为一批问题呈现给你的人类伙伴——
每个发现旁边附上要求它的计划文本，询问哪个为准——
在执行开始之前，而不是在执行中每次发现一个就打断。如果扫描干净，无需评论地继续。审查循环仍是捕获只在实现中才显现的冲突的网。

## 模型选择

使用能处理每个角色的最弱模型以节约成本并提高速度。

**机械实现任务**（隔离的函数、清晰的规格、1-2 个文件）：使用快速、便宜的模型。当计划规格良好时，大多数实现任务都是机械的。

**集成和判断任务**（多文件协调、模式匹配、调试）：使用标准模型。

**架构和设计任务**：使用可用的最强模型。
最终的整支 branch 审查就是其中之一——在可用的最强模型上分派它，而非会话默认模型。

**审查任务**：选择具有相同判断力的模型，按 diff 的大小、复杂度和风险缩放。小的机械 diff 不需要最强模型；微妙的并发变更需要。

**分派 subagent 时总是显式指定模型。** 省略模型会继承你会话的模型——通常是最强也最贵的——这会悄悄地破坏本节的目的。

**轮次数胜过 token 价格。** 挂钟时间和上下文成本随 subagent 花费的轮次数而增长，而最便宜的模型在多步骤工作上通常花费 2-3 倍的轮次——总体成本更高。对于审查者和处理散文描述的实现者，使用中端模型作为下限。当任务的计划文本包含要编写的完整代码时，实现就是转录加测试：对那个实现者使用最便宜的层级。单文件机械修复也用最便宜的层级。

**任务复杂度信号（实现任务）：**
- 触及 1-2 个文件并有完整规格 → 便宜模型
- 触及多个文件并涉及集成关注 → 标准模型
- 需要设计判断或广泛的代码库理解 → 最强模型

## 处理实现者状态

实现者 subagent 报告四种状态之一。分别适当处理：

**DONE：** 生成审查包（`scripts/review-package BASE HEAD`，从此 skill 的目录运行——它打印出写入的唯一文件路径；BASE 是你在分派实现者之前记录的 commit——永远不是 `HEAD~1`，那会悄悄丢弃多 commit 任务除最后一个之外的所有 commit），然后用打印的路径分派任务审查者。

**DONE_WITH_CONCERNS：** 实现者完成了工作但标记了疑虑。在继续之前阅读这些疑虑。如果疑虑关于正确性或范围，在审查前解决。如果是观察性的（例如"这个文件变得太大了"），记录下来并继续审查。

**NEEDS_CONTEXT：** 实现者需要未提供的信息。提供缺失的上下文并重新分派。

**BLOCKED：** 实现者无法完成任务。评估阻塞：
1. 如果是上下文问题，提供更多上下文并以相同模型重新分派
2. 如果任务需要更多推理，以更强模型重新分派
3. 如果任务太大，拆成更小的块
4. 如果计划本身有误，升级给人类

**绝不** 忽略升级或在无变更情况下强制相同模型重试。如果实现者说卡住了，就需要改变什么。

## 处理审查者的 ⚠️ 条目

任务审查者可能报告"⚠️ Cannot verify from diff"条目——存在于未变更代码中或跨任务的需求。这些不阻塞其余审查，但你必须在标记任务完成之前自己解决每一个：你持有审查者缺乏的计划和跨任务上下文。如果你确认某条目是真实缺口，把它当作失败的规格审查对待——发回给实现者并重新审查。

## 构造审查者 Prompt

每任务审查是任务范围的关卡。广泛审查只在最后的整支 branch 审查时进行一次。当你填写审查者模板时：

- 不要添加开放式指令如"检查所有用法"或"如果有用就运行竞态测试"，除非有具体的、针对任务的理由
- 不要要求审查者重新运行实现者已在相同代码上运行过的测试——实现者的报告承载测试证据
- 不要替审查者预判发现——永远不要指示审查者忽略或不标记某个具体问题。如果你认为某个发现会是误报，让审查者提出并在审查循环中裁决。如果你正在写的 prompt 包含"不要标记"、"不要把 X 当作缺陷"、"至多 Minor"或"计划选择了"——停下：你在预判，通常是为了逃避一次审查循环。
- 你交给审查者的全局约束块是它的注意力透镜。从计划的 Global Constraints 部分或规格逐字复制约束性要求：精确的值、精确的格式，以及组件之间陈述的关系（"与 X 相同的布局"、"匹配 Y"）。审查者的模板已携带流程规则（YAGNI、测试卫生、审查方法）——约束块是针对本项目的规格要求的。
- 把 diff 作为文件交给审查者：运行此 skill 的 `scripts/review-package BASE HEAD` 并把打印的文件路径传给审查者（或者，无 bash 的情况下：对该范围运行 `git log --oneline`、`git diff --stat` 和 `git diff -U10`，重定向到一个唯一命名的文件）。输出永远不会进入你自己的上下文，而审查者在一次 Read 调用中看到 commit 列表、统计摘要和带上下文的完整 diff。使用你在分派实现者之前记录的 BASE——永远不是 `HEAD~1`，那会悄悄截断多 commit 任务。
- 一次分派 prompt 描述一个任务，不是会话的历史。不要把累积的先前任务总结（"任务 1-3 之后的状态"）粘贴到后面的分派中——一个真实会话的分派达到 42k 字符，其中 99% 是粘贴的历史。一个全新 subagent 需要它的任务、它触及的接口，以及全局约束。仅此而已。
- 为 Critical 和 Important 发现分派修复 subagent。在进行中将 Minor 发现记录到进度账本，并让最终的整支 branch 审查指向该列表，以便它分诊哪些必须在 merge 前修复。一个没人看的汇总就是悄悄丢弃。
- 一个标记为计划要求的发现——或任何与计划文本要求冲突的发现——是人类的决定，就像任何计划矛盾一样：呈现该发现和计划文本，询问哪个为准。不要因为计划要求就驳回该发现，也不要在未询问的情况下分派与计划矛盾的修复。
- 最终的整支 branch 审查也获得一个包：运行 `scripts/review-package MERGE_BASE HEAD`（MERGE_BASE = branch 起始的 commit，例如 `git merge-base main HEAD`）并在最终审查分派中包含打印的路径，这样最终审查者读一个文件而非用 git 命令重新推导 branch diff。
- 每次修复分派都携带实现者契约：修复 subagent 重新运行覆盖其变更的测试并报告结果。在分派中指明覆盖的测试文件——一行修复不需要整套。在重新分派审查者之前，确认修复报告包含覆盖测试、运行的命令和输出；三者都具备后再分派重新审查。
- 如果最终整支 branch 审查返回发现，用一个包含完整发现列表的修复 subagent 分派——而非每个发现一个修复者。按发现分派的修复者各自重建上下文并重新运行套件；一个真实会话的最终审查修复波次花费超过了其所有任务的总和。

## 文件交接

你粘贴到分派 prompt 中的所有内容——以及 subagent 打印回来的所有内容——在会话的剩余时间里驻留在你的上下文中，并在之后的每一轮被重新读取。把产物作为文件交接：

- **任务简报：** 在分派实现者之前，运行此 skill 的 `scripts/task-brief PLAN_FILE N`——它将任务的完整文本提取到一个唯一命名的文件并打印路径。构造分派使简报保持为需求的唯一来源。你的分派应包含：（1）关于此任务在项目中位置的一行；（2）简报路径，介绍为"先读这个——它是你的需求，包含要逐字使用的精确值"；（3）简报无法知道的来自早期任务的接口和决策；（4）你对简报中注意到的任何歧义的解决；（5）报告文件路径和报告契约。精确值（数字、魔法字符串、签名、测试用例）只出现在简报中。
- **报告文件：** 以简报命名实现者的报告文件（简报 `…/task-N-brief.md` → 报告 `…/task-N-report.md`）并放在分派 prompt 中。实现者把完整报告写在那里，只返回状态、commit、一行测试总结和疑虑。
- **审查者输入：** 任务审查者获得三个路径——同一个简报文件、报告文件和审查包——加上约束该任务的全局约束。
- 修复分派把它们的修复报告（含测试结果）追加到同一个报告文件并返回简短总结；重新审查读取更新后的文件。

## 持久进度

对话记忆无法在压缩中存活。在真实会话中，丢失了位置的控制器重新分派了整个已完成的任务序列——这是观察到的最昂贵的失败。在账本文件中追踪进度，而不仅在 todo 中。

- 在 skill 开始时，检查账本：
  `cat "$(git rev-parse --show-toplevel)/.superpowers/sdd/progress.md"`。那里列为完成的任务是 DONE——不要重新分派它们；从第一个未标记完成的任务恢复。
- 当一个任务的审查返回干净，在你做其他记账的同一条消息中向账本追加一行：
  `Task N: complete (commits <base7>..<head7>, review clean)`。
- 账本是你的恢复地图：它命名的 commit 即使在你的上下文不再记得创建它们时也存在于 git 中。压缩之后，信任账本和 `git log` 胜过你自己的回忆。
- `git clean -fdx` 会销毁账本（它是 git 忽略的临时文件）；如果发生这种情况，从 `git log` 恢复。

## Prompt 模板

- [implementer-prompt.md](implementer-prompt.md) - 分派实现者 subagent
- [task-reviewer-prompt.md](task-reviewer-prompt.md) - 分派任务审查者 subagent（规格合规 + 代码质量）
- 最终整支 branch 审查：使用 superpowers:requesting-code-review 的 [code-reviewer.md](../requesting-code-review/code-reviewer.md)

## 示例工作流

```
You: I'm using Subagent-Driven Development to execute this plan.

[Read plan file once: docs/superpowers/plans/feature-plan.md]
[Create todos for all tasks]

Task 1: Hook installation script

[Run task-brief for Task 1; dispatch implementer with brief + report paths + context]

Implementer: "Before I begin - should the hook be installed at user or system level?"

You: "User level (~/.config/superpowers/hooks/)"

Implementer: "Got it. Implementing now..."
[Later] Implementer:
  - Implemented install-hook command
  - Added tests, 5/5 passing
  - Self-review: Found I missed --force flag, added it
  - Committed

[Run review-package, dispatch task reviewer with the printed path]
Task reviewer: Spec ✅ - all requirements met, nothing extra.
  Strengths: Good test coverage, clean. Issues: None. Task quality: Approved.

[Mark Task 1 complete]

Task 2: Recovery modes

[Run task-brief for Task 2; dispatch implementer with brief + report paths + context]

Implementer: [No questions, proceeds]
Implementer:
  - Added verify/repair modes
  - 8/8 tests passing
  - Self-review: All good
  - Committed

[Run review-package, dispatch task reviewer with the printed path]
Task reviewer: Spec ❌:
  - Missing: Progress reporting (spec says "report every 100 items")
  - Extra: Added --json flag (not requested)
  Issues (Important): Magic number (100)

[Dispatch fix subagent with all findings]
Fixer: Removed --json flag, added progress reporting, extracted PROGRESS_INTERVAL constant

[Task reviewer reviews again]
Task reviewer: Spec ✅. Task quality: Approved.

[Mark Task 2 complete]

...

[After all tasks]
[Dispatch final code-reviewer]
Final reviewer: All requirements met, ready to merge

Done!
```

## 优势

**对比手动执行：**
- Subagent 自然遵循 TDD
- 每个任务全新上下文（无混淆）
- 并行安全（subagent 互不干扰）
- Subagent 可以提问（工作之前和期间）

**对比 Executing Plans：**
- 同一会话（无交接）
- 持续进展（无等待）
- 审查检查点自动

**效率提升：**
- 控制者精确策展所需上下文；大量产物作为文件移动，而非粘贴的文本
- Subagent 预先获得完整信息
- 问题在工作开始之前暴露（而非之后）

**质量关卡：**
- 自审在交接之前发现问题
- 任务审查携带两个裁决：规格合规和代码质量
- 审查循环确保修复确实有效
- 规格合规防止过度/不足构建
- 代码质量确保实现构建良好

**成本：**
- 更多 subagent 调用（每个任务实现者 + 审查者）
- 控制者做更多准备工作（预先提取所有任务）
- 审查循环增加迭代
- 但早期发现问题（比后期调试便宜）

## 红旗

**绝不：**
- 未经用户明确同意在 main/master branch 上开始实现
- 跳过任务审查，或接受缺少任一裁决的报告（规格合规和任务质量两者都必需）
- 带着未修复的问题继续
- 并行分派多个实现 subagent（冲突）
- 让 subagent 读整个计划文件（交给它任务简报——
  `scripts/task-brief`——而非如此）
- 跳过场景设定上下文（subagent 需要理解任务所在位置）
- 忽略 subagent 问题（在让它继续之前回答）
- 在规格合规上接受"差不多"（审查者发现规格问题 = 未完成）
- 跳过审查循环（审查者发现问题 = 实现者修复 = 再审查）
- 让实现者自审取代实际审查（两者都需要）
- 告诉审查者不要标记什么，或在分派 prompt 中预判发现的严重性（"至多当作 Minor"）——计划的示例代码是起点，不是其弱点被选择的证据
- 在没有 diff 文件的情况下分派任务审查者——先生成它
  （`scripts/review-package BASE HEAD`）并在 prompt 中指明打印的路径
- 在审查有未解决的 Critical/Important 问题时进入下一个任务
- 重新分派进度账本已标记为完成的任务——在任何压缩或恢复之后检查账本（和 `git log`）

**如果 subagent 提问：**
- 清晰完整地回答
- 如有需要提供额外上下文
- 不要催促它们进入实现

**如果审查者发现问题：**
- 实现者（同一个 subagent）修复它们
- 审查者再审查
- 重复直到批准
- 不要跳过重新审查

**如果 subagent 任务失败：**
- 用具体指令分派修复 subagent
- 不要手动修复（上下文污染）

## 集成

**必需的工作流 skill：**
- **superpowers:using-git-worktrees** - 确保隔离的工作空间（创建一个或验证已有的）
- **superpowers:writing-plans** - 创建此 skill 执行的计划
- **superpowers:requesting-code-review** - 最终整支 branch 审查的代码审查模板
- **superpowers:finishing-a-development-branch** - 所有任务完成后完成开发

**Subagent 应当使用：**
- **superpowers:test-driven-development** - Subagent 为每个任务遵循 TDD

**替代工作流：**
- **superpowers:executing-plans** - 用于并行会话而非同会话执行
