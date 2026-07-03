---
name: writing-skills
description: Use when creating new skills, editing existing skills, or verifying skills work before deployment
---

# 编写 Skills

## 概述

**编写 skills 就是测试驱动开发应用于流程文档。**

**个人 skills 位于你运行时的 skills 目录中**

你编写测试用例（带 subagent 的压力场景），看它们失败（基线行为），编写 skill（文档），看测试通过（agent 合规），并重构（堵住漏洞）。

**核心原则：** 如果你没看到 agent 在没有 skill 时失败，你就不知道 skill 是否教了正确的东西。

**必需背景：** 在使用此 skill 之前，你必须理解 superpowers:test-driven-development。那个 skill 定义了基本的 RED-GREEN-REFACTOR 循环。此 skill 将 TDD 适配到文档。

**官方指南：** 关于 Anthropic 官方的 skill 编写最佳实践，参见 anthropic-best-practices.md。此文档提供了补充此 skill 中以 TDD 为焦点的方法的额外模式和指南。

## 什么是 Skill？

**skill** 是经过验证的技术、模式或工具的参考指南。Skills 帮助未来的 agent 找到并应用有效的方法。

**Skills 是：** 可复用的技术、模式、工具、参考指南

**Skills 不是：** 关于你某次如何解决问题的叙述

## Skills 的 TDD 映射

| TDD 概念 | Skill 创建 |
|-------------|----------------|
| **测试用例** | 带 subagent 的压力场景 |
| **生产代码** | Skill 文档（SKILL.md） |
| **测试失败（RED）** | Agent 在无 skill 时违反规则（基线） |
| **测试通过（GREEN）** | Agent 在 skill 存在时合规 |
| **重构** | 在保持合规的同时堵住漏洞 |
| **先写测试** | 在编写 skill 之前运行基线场景 |
| **看它失败** | 逐字记录 agent 使用的合理化 |
| **最小代码** | 编写解决那些具体违规的 skill |
| **看它通过** | 验证 agent 现在合规 |
| **重构循环** | 发现新的合理化 → 堵住 → 重新验证 |

整个 skill 创建过程遵循 RED-GREEN-REFACTOR。

## 何时创建 Skill

**在以下情况创建：**
- 技术对你来说不是直觉上显然的
- 你会跨项目再次引用它
- 模式广泛适用（非项目特定）
- 其他人会受益

**不要为以下情况创建：**
- 一次性解决方案
- 其他地方有良好文档的标准实践
- 项目特定的约定（放在你的指令文件中）
- 机械约束（如果可以用正则/验证强制执行，就自动化它——把文档留给判断性调用）

## Skill 类型

### 技术
有步骤可遵循的具体方法（condition-based-waiting、root-cause-tracing）

### 模式
思考问题的方式（flatten-with-flags、test-invariants）

### 参考
API 文档、语法指南、工具文档（office docs）

## 目录结构


```
skills/
  skill-name/
    SKILL.md              # Main reference (required)
    supporting-file.*     # Only if needed
```

**扁平命名空间** ——所有 skills 在一个可搜索的命名空间中

**为以下情况使用独立文件：**
1. **大量参考**（100+ 行）- API 文档、全面语法
2. **可复用工具** - 脚本、实用程序、模板

**保持内联：**
- 原则和概念
- 代码模式（< 50 行）
- 其他所有内容

## SKILL.md 结构

**Frontmatter（YAML）：**
- 两个必需字段：`name` 和 `description`（参见 [agentskills.io/specification](https://agentskills.io/specification) 获取所有支持的字段）
- 总共最多 1024 字符
- `name`：只使用字母、数字和连字符（无括号、特殊字符）
- `description`：第三人称，只描述何时使用（不是它做什么）
  - 以"Use when..."开头以聚焦于触发条件
  - 包含具体的症状、情境和上下文
  - **永远不要总结 skill 的流程或工作流**（原因见 SDO 章节）
  - 尽可能保持在 500 字符以内

```markdown
---
name: Skill-Name-With-Hyphens
description: Use when [specific triggering conditions and symptoms]
---

# Skill Name

## Overview
What is this? Core principle in 1-2 sentences.

## When to Use
[Small inline flowchart IF decision non-obvious]

Bullet list with SYMPTOMS and use cases
When NOT to use

## Core Pattern (for techniques/patterns)
Before/after code comparison

## Quick Reference
Table or bullets for scanning common operations

## Implementation
Inline code for simple patterns
Link to file for heavy reference or reusable tools

## Common Mistakes
What goes wrong + fixes

## Real-World Impact (optional)
Concrete results
```


## Skill 发现优化（SDO）

**对发现至关重要：** 未来的 agent 需要找到你的 skill

### 1. 丰富的 Description 字段

**目的：** 你的 agent 读取 description 来决定为给定任务加载哪些 skills。让它回答："我现在应该读这个 skill 吗？"

**格式：** 以"Use when..."开头以聚焦于触发条件

**关键：Description = 何时使用，而非 Skill 做什么**

description 应该只描述触发条件。不要在 description 中总结 skill 的流程或工作流。

**为什么这很重要：** 测试揭示，当 description 总结了 skill 的工作流时，agent 可能会遵循 description 而非阅读完整的 skill 内容。一个说"任务之间做代码审查"的 description 导致一个 agent 只做了一次审查，尽管 skill 的流程图清楚地显示有两次审查（先规格合规再代码质量）。

当 description 被改为只是"Use when executing implementation plans with independent tasks"（无工作流总结）时，agent 正确地阅读了流程图并遵循了两阶段审查流程。

**陷阱：** 总结工作流的 description 创造了 agent 会走的捷径。Skill 主体变成了 agent 跳过的文档。

```yaml
# ❌ BAD: Summarizes workflow - agents may follow this instead of reading skill
description: Use when executing plans - dispatches subagent per task with code review between tasks

# ❌ BAD: Too much process detail
description: Use for TDD - write test first, watch it fail, write minimal code, refactor

# ✅ GOOD: Just triggering conditions, no workflow summary
description: Use when executing implementation plans with independent tasks in the current session

# ✅ GOOD: Triggering conditions only
description: Use when implementing any feature or bugfix, before writing implementation code
```

**内容：**
- 使用指示此 skill 适用的具体触发器、症状和情境
- 描述*问题*（竞态条件、不一致行为）而非*语言特定的症状*（setTimeout、sleep）
- 保持触发器与技术无关，除非 skill 本身是技术特定的
- 如果 skill 是技术特定的，在触发器中明确说明
- 用第三人称写（注入到 system prompt 中）
- **永远不要总结 skill 的流程或工作流**

```yaml
# ❌ BAD: Too abstract, vague, doesn't include when to use
description: For async testing

# ❌ BAD: First person
description: I can help you with async tests when they're flaky

# ❌ BAD: Mentions technology but skill isn't specific to it
description: Use when tests use setTimeout/sleep and are flaky

# ✅ GOOD: Starts with "Use when", describes problem, no workflow
description: Use when tests have race conditions, timing dependencies, or pass/fail inconsistently

# ✅ GOOD: Technology-specific skill with explicit trigger
description: Use when using React Router and handling authentication redirects
```

### 2. 关键词覆盖

使用 agent 会搜索的词：
- 错误消息："Hook timed out"、"ENOTEMPTY"、"race condition"
- 症状："flaky"、"hanging"、"zombie"、"pollution"
- 同义词："timeout/hang/freeze"、"cleanup/teardown/afterEach"
- 工具：实际命令、库名、文件类型

### 3. 描述性命名

**使用主动语态，动词优先：**
- ✅ `creating-skills` 而非 `skill-creation`
- ✅ `condition-based-waiting` 而非 `async-test-helpers`

### 4. Token 效率（关键）

**问题：** getting-started 和经常被引用的 skills 加载到每个对话中。每个 token 都算数。

**目标字数：**
- getting-started 工作流：每个 <150 词
- 经常加载的 skills：总共 <200 词
- 其他 skills：<500 词（仍要简洁）

**技巧：**

**把细节移到工具帮助中：**
```bash
# ❌ BAD: Document all flags in SKILL.md
search-conversations supports --text, --both, --after DATE, --before DATE, --limit N

# ✅ GOOD: Reference --help
search-conversations supports multiple modes and filters. Run --help for details.
```

**使用交叉引用：**
```markdown
# ❌ BAD: Repeat workflow details
When searching, dispatch subagent with template...
[20 lines of repeated instructions]

# ✅ GOOD: Reference other skill
Always use subagents (50-100x context savings). REQUIRED: Use [other-skill-name] for workflow.
```

**压缩示例：**
```markdown
# ❌ BAD: Verbose example (42 words)
your human partner: "How did we handle authentication errors in React Router before?"
You: I'll search past conversations for React Router authentication patterns.
[Dispatch subagent with search query: "React Router authentication error handling 401"]

# ✅ GOOD: Minimal example (20 words)
Partner: "How did we handle auth errors in React Router?"
You: Searching...
[Dispatch subagent → synthesis]
```

**消除冗余：**
- 不要重复交叉引用的 skills 中的内容
- 不要解释从命令中显然可见的内容
- 不要包含同一模式的多个示例

**验证：**
```bash
wc -w skills/path/SKILL.md
# getting-started workflows: aim for <150 each
# Other frequently-loaded: aim for <200 total
```

**按你做什么或核心洞见命名：**
- ✅ `condition-based-waiting` > `async-test-helpers`
- ✅ `using-skills` 而非 `skill-usage`
- ✅ `flatten-with-flags` > `data-structure-refactoring`
- ✅ `root-cause-tracing` > `debugging-techniques`

**动名词（-ing）适用于流程：**
- `creating-skills`、`testing-skills`、`debugging-with-logs`
- 主动的，描述你正在采取的行动

### 5. 交叉引用其他 Skills

**在编写引用其他 skills 的文档时：**

只使用 skill 名，带有明确的要求标记：
- ✅ 好：`**REQUIRED SUB-SKILL:** Use superpowers:test-driven-development`
- ✅ 好：`**REQUIRED BACKGROUND:** You MUST understand superpowers:systematic-debugging`
- ❌ 坏：`See skills/testing/test-driven-development`（不清楚是否必需）
- ❌ 坏：`@skills/testing/test-driven-development/SKILL.md`（强制加载，消耗上下文）

**为什么不用 @ 链接：** `@` 语法立即强制加载文件，在你需要它们之前就消耗 200k+ 上下文。

## 流程图使用

```dot
digraph when_flowchart {
    "Need to show information?" [shape=diamond];
    "Decision where I might go wrong?" [shape=diamond];
    "Use markdown" [shape=box];
    "Small inline flowchart" [shape=box];

    "Need to show information?" -> "Decision where I might go wrong?" [label="yes"];
    "Decision where I might go wrong?" -> "Small inline flowchart" [label="yes"];
    "Decision where I might go wrong?" -> "Use markdown" [label="no"];
}
```

**仅在以下情况使用流程图：**
- 非显然的决策点
- 你可能过早停止的流程循环
- "何时使用 A vs B"的决策

**永远不要在以下情况使用流程图：**
- 参考材料 → 表格、列表
- 代码示例 → Markdown 块
- 线性指令 → 编号列表
- 无语义含义的标签（step1、helper2）

参见此目录中的 `graphviz-conventions.dot` 获取 graphviz 样式规则。

**为你的人类伙伴可视化：** 使用此目录中的 `render-graphs.js` 将 skill 的流程图渲染为 SVG：
```bash
./render-graphs.js ../some-skill           # Each diagram separately
./render-graphs.js ../some-skill --combine # All diagrams in one SVG
```

## 代码示例

**一个优秀的示例胜过多个平庸的**

选择最相关的语言：
- 测试技术 → TypeScript/JavaScript
- 系统调试 → Shell/Python
- 数据处理 → Python

**好示例：**
- 完整且可运行
- 注释充分，解释为什么
- 来自真实场景
- 清晰展示模式
- 可直接改编（非通用模板）

**不要：**
- 用 5+ 种语言实现
- 创建填空式模板
- 编写人为示例

你擅长移植——一个出色的示例就够了。

## 文件组织

### 自包含 Skill
```
defense-in-depth/
  SKILL.md    # Everything inline
```
当：所有内容都放得下，不需要大量参考

### 带可复用工具的 Skill
```
condition-based-waiting/
  SKILL.md    # Overview + patterns
  example.ts  # Working helpers to adapt
```
当：工具是可复用代码，不只是叙述

### 带大量参考的 Skill
```
pptx/
  SKILL.md       # Overview + workflows
  pptxgenjs.md   # 600 lines API reference
  ooxml.md       # 500 lines XML structure
  scripts/       # Executable tools
```
当：参考材料太大无法内联

## 铁律（与 TDD 相同）

```
NO SKILL WITHOUT A FAILING TEST FIRST
```

这适用于新 skills 和对现有 skills 的编辑。

先写 skill 再测试？删除它。从头开始。
编辑 skill 不测试？同样的违规。

**无例外：**
- 不适用于"简单的添加"
- 不适用于"只是加一节"
- 不适用于"文档更新"
- 不要把未测试的变更留作"参考"
- 不要在运行测试时"适应"
- 删除就是删除

**必需背景：** superpowers:test-driven-development skill 解释了为什么这很重要。相同的原则适用于文档。

## 测试所有 Skill 类型

不同的 skill 类型需要不同的测试方法：

### 纪律强制型 Skills（规则/要求）

**示例：** TDD、verification-before-completion、designing-before-coding

**测试方式：**
- 学术问题：他们理解规则吗？
- 压力场景：他们在压力下合规吗？
- 多重压力组合：时间 + 沉没成本 + 疲惫
- 识别合理化并添加明确的对抗

**成功标准：** Agent 在最大压力下遵循规则

### 技术型 Skills（操作指南）

**示例：** condition-based-waiting、root-cause-tracing、defensive-programming

**测试方式：**
- 应用场景：他们能正确应用技术吗？
- 变体场景：他们处理边界情况吗？
- 缺失信息测试：指令有缺口吗？

**成功标准：** Agent 成功将技术应用于新场景

### 模式型 Skills（心智模型）

**示例：** reducing-complexity、information-hiding 概念

**测试方式：**
- 识别场景：他们识别出模式何时适用吗？
- 应用场景：他们能使用心智模型吗？
- 反例：他们知道何时不应用吗？

**成功标准：** Agent 正确识别何时/如何应用模式

### 参考型 Skills（文档/API）

**示例：** API 文档、命令参考、库指南

**测试方式：**
- 检索场景：他们能找到正确信息吗？
- 应用场景：他们能正确使用找到的内容吗？
- 缺口测试：常见用例覆盖了吗？

**成功标准：** Agent 找到并正确应用参考信息

## 跳过测试的常见合理化

| 借口 | 现实 |
|--------|---------|
| "Skill 显然很清楚" | 对你清楚 ≠ 对其他 agent 清楚。测试它。 |
| "只是个参考" | 参考可能有缺口、不清晰的章节。测试检索。 |
| "测试过度" | 未测试的 skills 有问题。总是如此。15 分钟测试节省数小时。 |
| "出问题再测" | 问题 = agent 无法使用 skill。在部署前测试。 |
| "测试太繁琐" | 测试比在生产中调试坏 skill 更不繁琐。 |
| "我确信它没问题" | 过度自信保证问题。无论如何都要测试。 |
| "学术审查够了" | 阅读 ≠ 使用。测试应用场景。 |
| "没时间测试" | 部署未测试的 skill 会浪费更多时间后来修复。 |

**所有这些都意味着：在部署前测试。无例外。**

## 把形式匹配失败

在编写指南之前，先对基线失败分类。让一种失败类型刀枪不入的形式在另一种上会适得其反。

| 基线失败 | 正确形式 | 错误形式 |
|---|---|---|
| 在压力下跳过/违反规则（知道更好，还是做了） | 禁止 + 合理化表 + 红旗（见下面的防弹化） | 软指南（"prefer..."、"consider..."） |
| 合规，但输出形状错误（臃肿的 prompt、埋藏的裁决、重述规格） | 正面配方或契约：声明输出是什么——它的部分，按顺序 | 禁止列表（"don't restate"、"never narrate"） |
| 从他们已产出的东西中遗漏必需元素 | 结构性的：模板中他们填写的 REQUIRED 字段或槽位 | 模板附近的散文提醒 |
| 行为应取决于条件 | 基于可观察谓词的条件（"如果简报存在，引用它"） | 无条件规则 + 豁免条款 |

**为什么禁止在塑形问题上适得其反：** 在竞争激励下（"让 prompt 自包含"），agent 与"don't X"谈判。在分派 prompt 指南的措辞对比测试中，禁止组明显产生了更多不要的内容胜过配方组（完全分离的分布），甚至比无指南对照组更差——微测试你自己的案例而非假设，但永远不要默认选择禁止。配方没有留下谈判空间：输出匹配陈述的形状或不匹配。

**无论你选哪种形式的规则：**
- **无细微差别条款。** "Don't X unless it matters"重新开启谈判——在同样的措辞测试中，给一个获胜的配方加一个细微差别条款使其从一致退化到嘈杂。把真正的例外表达为基于可观察谓词的独立条件。
- **豁免条款不能限定范围。** "此限制不适用于代码块"仍然会抑制代码块。如果部分输出必须豁免，重构使规则无法触及它。

## 防止合理化的 Skill 防弹化

强制纪律的 skills（如 TDD）需要抵抗合理化。Agent 很聪明，在压力下会找到漏洞。

**范围：** 此工具包用于纪律失败——一个知道规则但在压力下跳过的 agent。对于错误形状的输出或遗漏元素，基于禁止的防弹化会适得其反；使用"把形式匹配失败"中的形式。

**心理学注记：** 理解说服技术为什么奏效有助于你系统化应用。参见 persuasion-principles.md 获取研究基础（Cialdini, 2021; Meincke et al., 2025）关于权威、承诺、稀缺、社会证明和统一性原则。

### 明确堵住每个漏洞

不要只陈述规则——禁止具体的变通方法：

<Bad>
```markdown
Write code before test? Delete it.
```
</Bad>

<Good>
```markdown
Write code before test? Delete it. Start over.

**No exceptions:**
- Don't keep it as "reference"
- Don't "adapt" it while writing tests
- Don't look at it
- Delete means delete
```
</Good>

### 应对"精神 vs 字面"论点

尽早添加基础原则：

```markdown
**Violating the letter of the rules is violating the spirit of the rules.**
```

这切断了整类"我在遵循精神"的合理化。

### 构建合理化表

从基线测试中捕获合理化（见下面的测试章节）。Agent 做的每个借口都进表：

```markdown
| Excuse | Reality |
|--------|---------|
| "Too simple to test" | Simple code breaks. Test takes 30 seconds. |
| "I'll test after" | Tests passing immediately prove nothing. |
| "Tests after achieve same goals" | Tests-after = "what does this do?" Tests-first = "what should this do?" |
```

### 创建红旗列表

让 agent 在合理化时容易自检：

```markdown
## Red Flags - STOP and Start Over

- Code before test
- "I already manually tested it"
- "Tests after achieve the same purpose"
- "It's about spirit not ritual"
- "This is different because..."

**All of these mean: Delete code. Start over with TDD.**
```

### 为违规症状更新 SDO

添加到 description：你即将违反规则时的症状：

```yaml
description: use when implementing any feature or bugfix, before writing implementation code
```

## Skills 的 RED-GREEN-REFACTOR

遵循 TDD 循环：

### RED：编写失败测试（基线）

在没有 skill 的情况下用 subagent 运行压力场景。逐字记录行为：
- 他们做了什么选择？
- 他们使用了什么合理化（逐字）？
- 哪些压力触发了违规？

这就是"看测试失败"——你必须在编写 skill 之前看到 agent 自然会做什么。

### GREEN：编写最小 Skill

编写解决那些具体合理化的 skill。不要为假设的案例添加额外内容。

用 skill 运行相同场景。Agent 现在应当合规。

### REFACTOR：堵住漏洞

Agent 找到新的合理化？添加明确的对抗。重新测试直到刀枪不入。

### 在完整场景之前微测试措辞

完整的压力场景运行是最终关卡，但每次迭代都很慢且昂贵。先用微测试验证措辞本身：

1. **每次调用一个全新上下文样本** ——原始 API 调用，或单次 subagent（如果你没有 API 访问）。System prompt = 指南将驻留的真实上下文（完整 skill 或 prompt 模板，而非孤立的指南）；user message = 诱使失败的任务。
2. **总是包含无指南对照组。** 如果对照组不表现出失败，就没有什么可修的——停下，不要编写指南。
3. **每个变体 5+ 次重复。** 单个样本会撒谎。
4. **手动阅读每个标记的匹配。** 如果你愿意可以编程评分，但模板回声和引用的反例会伪装成命中；仅自动化计数会高估失败和成功。
5. **方差是一个指标。** 当指南奏效时，重复会收敛到相同形状。五次重复五种不同解释意味着措辞没有约束力——在添加词语之前收紧形式。

微测试验证措辞；它们不替代纪律 skills 的压力场景。

**测试方法论：** 参见 [testing-skills-with-subagents.md](testing-skills-with-subagents.md) 获取完整的测试方法论：
- 如何编写压力场景
- 压力类型（时间、沉没成本、权威、疲惫）
- 系统化堵漏
- 元测试技术

## 反模式

### ❌ 叙述性示例
"In session 2025-10-03, we found empty projectDir caused..."
**为什么不好：** 太特定，不可复用

### ❌ 多语言稀释
example-js.js, example-py.py, example-go.go
**为什么不好：** 平庸的质量，维护负担

### ❌ 流程图中的代码
```dot
step1 [label="import fs"];
step2 [label="read file"];
```
**为什么不好：** 无法复制粘贴，难阅读

### ❌ 通用标签
helper1, helper2, step3, pattern4
**为什么不好：** 标签应有语义含义

## STOP：在进入下一个 Skill 之前

**编写任何 skill 之后，你必须停下并完成部署流程。**

**不要：**
- 不测试就批量创建多个 skills
- 在当前 skill 验证之前进入下一个
- 因为"批处理更高效"就跳过测试

**下面的部署检查清单对每个 skill 都是强制性的。**

部署未测试的 skills = 部署未测试的代码。这是对质量标准的违反。

## Skill 创建检查清单（TDD 适配）

**重要：为以下每个检查清单项创建一个 todo。**

**RED 阶段 - 编写失败测试：**
- [ ] 创建压力场景（纪律 skills 用 3+ 组合压力）
- [ ] 在无 skill 的情况下运行场景——逐字记录基线行为
- [ ] 识别合理化/失败中的模式

**GREEN 阶段 - 编写最小 Skill：**
- [ ] 名称只使用字母、数字、连字符（无括号/特殊字符）
- [ ] YAML frontmatter 包含必需的 `name` 和 `description` 字段（最多 1024 字符；参见 [spec](https://agentskills.io/specification)）
- [ ] Description 以"Use when..."开头并包含具体触发器/症状
- [ ] Description 用第三人称写
- [ ] 全文关键词便于搜索（错误、症状、工具）
- [ ] 清晰的概述含核心原则
- [ ] 解决 RED 中识别的具体基线失败
- [ ] 指南形式匹配失败类型（见"把形式匹配失败"）
- [ ] 对于行为塑形指南：措辞已针对无指南对照组微测试（5+ 次重复，每个标记的匹配都手动阅读）——对纯参考 skills 不适用
- [ ] 代码内联或链接到独立文件
- [ ] 一个出色的示例（非多语言）
- [ ] 用 skill 运行场景——验证 agent 现在合规

**REFACTOR 阶段 - 堵住漏洞：**
- [ ] 识别测试中的新合理化
- [ ] 添加明确的对抗（如果是纪律 skill）
- [ ] 从所有测试迭代构建合理化表
- [ ] 创建红旗列表
- [ ] 重新测试直到刀枪不入

**质量检查：**
- [ ] 仅在决策不显然时才用小流程图
- [ ] 快速参考表
- [ ] 常见错误章节
- [ ] 无叙述性故事讲述
- [ ] 支持文件仅用于工具或大量参考

**部署：**
- [ ] 将 skill commit 到 git 并 push 到你的 fork（如果已配置）
- [ ] 考虑通过 PR 贡献回去（如果广泛有用）

## 发现工作流

未来的 agent 如何找到你的 skill：

1. **遇到问题**（"tests are flaky"）
2. **搜索 skills**（grep description，浏览类别）
3. **找到 SKILL**（description 匹配）
4. **扫描概述**（这相关吗？）
5. **阅读模式**（快速参考表）
6. **加载示例**（仅在实现时）

**为此流程优化**——把可搜索的词放在前面且频繁。

## 底线

**创建 skills 就是流程文档的 TDD。**

相同的铁律：没有失败测试就没有 skill。
相同的循环：RED（基线）→ GREEN（编写 skill）→ REFACTOR（堵住漏洞）。
相同的好处：更好的质量、更少的意外、刀枪不入的结果。

如果你为代码遵循 TDD，就为 skills 遵循它。这是同样的纪律应用于文档。
