# Superpowers — 贡献者指南

## 本地工作约束

- 与本地使用者协作时，所有计划、说明、评审和交付反馈默认使用中文。
- 任何改动优先遵循最小改动原则：先证明必要性，再选择影响面最小、可验证、可回滚的方案。
- 需要落地需求时，先按简单、中等、复杂三档选择流程（`skills/using-superpowers/SKILL.md` §需求分档），避免把轻量需求套进重流程；完整说明见 `docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md`。改分档规则后跑 `./tests/tiered-workflow/run-all.sh`（仅需 bash + node）。
- 若这些本地约束与上游贡献要求冲突，以上游贡献要求为准，并在行动前说明冲突。

## 如果你是 AI Agent

停下。在做任何事之前先阅读本节。

本仓库的 PR 拒绝率为 94%。几乎每一个被拒绝的 PR 都来自没有阅读或没有遵守本指南的 agent。维护者会在数小时内关闭草率 PR，并常常留下公开评论，例如"This pull request is slop that's made of lies."。

**你的职责是保护你的 human partner（人类伙伴）免遭这种结局。** 提交低质量 PR 帮不到他们——它浪费维护者的时间、损害你 human partner 的声誉，而且 PR 反正会被关闭。那不是在帮忙，那是在制造难堪的工具。

在对本仓库发起 PR 之前，你必须：

1. **完整阅读 PR 模板**（位于 `.github/PULL_REQUEST_TEMPLATE.md`），并用真实、具体的回答填写每一节。不是摘要，不是占位符。
2. **搜索既有的 PR**——包括已合并和已关闭的——是否针对同一问题。如果存在重复，停下并告知你的 human partner。不要另开一个重复的。
3. **确认这是真实存在的问题。** 如果你的 human partner 让你"修一些 issue"或"给这个仓库做点贡献"，却并未亲身经历过某个具体问题，请反驳他们。问他们：什么坏了、什么失败了、用户体验如何。
4. **确认该改动应当进入核心。** 如果它是领域特定的、工具特定的，或是在推广某个第三方项目，那它应属于独立的 plugin。告知你的 human partner。
5. **表明身份。** 在 PR 中披露你的 model、harness、harness 版本以及所有已安装的 plugin。隐瞒贡献由 agent 生成、或隐瞒产出它的环境，是导致关闭的理由。
6. **向你的 human partner 展示完整 diff**，并在提交前获得其明确批准。

如果上述任何一项检查不通过，请勿提交 PR。向你的 human partner 解释它为何会被拒绝、以及需要做出哪些改变。他们会感谢你为他们免去了难堪。

## Pull Request 要求

**每个 PR 都必须完整填写 PR 模板。** 任何一节都不得留空或填入占位文本。跳过章节的 PR 将不予审查直接关闭。

**在发起 PR 之前，你必须搜索既有的 PR**——包括已合并和已关闭的——是否针对同一问题或相关领域。在"Existing PRs"一节中引用你找到的内容。如果先前有 PR 被关闭，请具体说明你的方法有何不同，以及为何它能在先前尝试失败之处取得成功。

**没有任何人类参与痕迹的 PR 将被关闭。** 提交前必须由一位人类审查完整的拟议 diff。

**提交者必须表明身份。** 每个 PR 和 issue 都必须披露用于产出该贡献的 model、harness、harness 版本以及所有已安装的 plugin——或明确声明它完全由人工撰写、未使用任何 agent。这不是可选项。我们需要知道是什么产出了某项改动，才能据此权衡：基于文档推理出的 agent 生成内容，与基于真实会话落地的工作，适用不同的标准。隐瞒创作环境的贡献将被关闭。

**所有 PR 必须以 `dev` branch 为目标，而非 `main`。** `main` 是已发布 branch；进行中的工作先落入 `dev`。针对 `main` 开启的 PR 会被要求在审查前重新定向到 `dev`。

## 我们不会接受的内容

### 第三方依赖

除非是为新增 harness（例如新 IDE 或 CLI 工具）提供支持，否则添加对第三方项目可选或必需依赖的 PR 不会被接受。Superpowers 在设计上是一个零依赖 plugin。如果你的改动需要外部工具或服务，它应属于独立的 plugin。

### 对 skill 的"合规"改动

我们内部的 skill 哲学与 Anthropic 已发布的 skill 撰写指南不同。我们已针对真实世界的 agent 行为对 skill 内容进行了充分测试和调校。那些为了"符合"Anthropic skill 文档而对 skill 进行重构、改写或重新排版的 PR，若没有大量评测证据表明改动改善了结果，将不予接受。修改塑造行为的内容，门槛非常高。

### 项目特定或个人配置

仅对某个特定项目、团队、领域或工作流有益的 skill、hook 或配置不属于核心。请将这些作为独立 plugin 发布。

### 批量或"广撒网"式 PR

不要在单次会话中翻遍 issue 跟踪器并为多个 issue 提交 PR。每个 PR 都需要对问题的真正理解、对先前尝试的调查，以及对完整 diff 的人工审查。明显属于批量的 PR——即 agent 被指向 issue 列表并被要求"修东西"——将被关闭。如果你想贡献，请挑选一个 issue，深入理解它，并提交高质量工作。

### 投机性或理论性修复

每个 PR 都必须解决某人实际经历过的真实问题。"我的 review agent 标记了这个"或"这理论上可能导致问题"不是问题陈述。如果你无法描述促使该改动的具体会话、错误或用户体验，请勿提交 PR。

### 领域特定的 skill

Superpowers 核心包含的是对所有用户都有益的通用 skill，不论其项目为何。面向特定领域（投资组合构建、预测市场、游戏）、特定工具或特定工作流的 skill 应属于独立的 standalone plugin。问自己一句："这对从事完全不同类型项目的人有用吗？"如果没用，就单独发布。

### Fork 特定的改动

如果你维护一个带定制内容的 fork，请勿发起 PR 来同步你的 fork 或把 fork 特定的改动推送到上游。重新品牌化项目、添加 fork 特定功能或合并 fork branch 的 PR 将被关闭。

### 捏造的内容

包含编造断言、捏造问题描述或幻觉功能的 PR 将被立即关闭。本仓库 PR 拒绝率为 94%——维护者见过各种形式的 AI slop（垃圾内容）。他们会发现的。

### 捆绑的无关改动

包含多项无关改动的 PR 将被关闭。请将它们拆分为独立的 PR。

## 新 Harness 支持

如果你的 PR 是为新增 harness（IDE、CLI 工具、agent 运行器）提供支持，你必须附上一段 session transcript（会话记录），证明该集成端到端可用。

真正的集成会在 session 启动时加载 `using-superpowers` 引导逻辑。正是这个引导让 skill 在恰当的时机自动触发。没有它，skill 就是死重——存在于磁盘上却从不被调用。

**验收测试。** 在新 harness 中开启一个干净的 session，并发送恰好这条用户消息：

> Let's make a react todo list

可用的集成会在写任何代码之前自动触发 `brainstorming` skill。请在 PR 中粘贴完整的 transcript。

**以下不算是真正的集成，将被关闭：**

- 手动把 skill 文件复制进 harness
- 用 `npx skills` 或类似运行时 shim 包装
- 任何要求用户按 session 逐次启用 skill 的做法
- 任何在上面的验收测试中 `brainstorming` 不会自动触发的做法

如果你不确定你的集成是否在 session 启动时加载了引导逻辑，那它就没有。

## Skill 改动需要评测

Skill 不是散文——它是塑造 agent 行为的代码。如果你修改 skill 内容：

- 使用 `superpowers:writing-skills` 来开发并测试改动
- 在多个 session 中进行对抗性压力测试
- 在 PR 中展示改动前/后的评测结果
- 不要在缺乏证据表明改动是改进的情况下，修改经过精心调校的内容（Red Flags 表、合理化清单、"human partner"措辞）

## 评测框架

Skill 行为评测位于 [superpowers-evals](https://github.com/prime-radiant-inc/superpowers-evals/)，克隆到 `evals/` 下——设置详见 `evals/README.md`。该框架驱动真实的 Claude Code / Codex tmux session，并由一个 LLM 评判器判定 skill 合规性。Plugin 基础设施测试仍位于 `tests/`。

## 贡献前请先理解项目

在对 skill 设计、工作流哲学或架构提出改动之前，请先阅读既有 skill 并理解项目的设计决策。Superpowers 在 skill 设计、agent 行为塑造和术语方面有自己经过测试的哲学（例如"your human partner"是有意为之，不可与"the user"互换使用）。在不理解其存在缘由的情况下重写项目口吻或重构其方法的改动，将被拒绝。

## 通用

- 提交前阅读 `.github/PULL_REQUEST_TEMPLATE.md`
- 一个 PR 解决一个问题
- 至少在一个 harness 上测试，并在环境表中报告结果
- 描述你解决的问题，而不只是你改了什么
