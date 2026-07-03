# Superpowers

Superpowers 是一套面向编码 agent（智能体）的完整软件开发方法论，构建在一组可组合的 skill（技能）以及一些确保 agent 会使用它们的初始指令之上。


## 我们在招聘！

我们正在招聘一位全职协助 Superpowers 社区与代码相关工作的人。
职位详情请见 https://primeradiant.com/jobs/superpowers-community-engineer/
如果你认识合适的人选，欢迎向我们推荐。

## 快速开始

为你的 agent 赋予 Superpowers：[Claude Code](#claude-code)、[Antigravity](#antigravity)、[Codex App](#codex-app)、[Codex CLI](#codex-cli)、[Cursor](#cursor)、[Factory Droid](#factory-droid)、[GitHub Copilot CLI](#github-copilot-cli)、[Kimi Code](#kimi-code)、[OpenCode](#opencode)、[Pi](#pi)。

## 工作原理

从你启动编码 agent 的那一刻起它就开始工作了。一旦发现你在构建某个东西，它*不会*立刻跳进去写代码，而是退后一步，问你到底想做什么。

一旦它通过对话理出了一个 spec（规格说明），就会以足够短、便于你实际阅读和消化的分块方式呈现给你。

在你确认设计之后，agent 会整理出一份清晰到连一个热情满满但品味糟糕、毫无判断力、没有项目上下文、还抵触测试的初级工程师都能照着执行的实现计划。它强调真正的 red/green TDD、YAGNI（你不会需要它）和 DRY。

接下来，当你说"开始"，它会启动一个 *subagent-driven-development*（子代理驱动开发）流程，让 agent 逐个完成每项工程任务，检查并审查它们的工作，然后继续推进。你的 agent 一次自主工作几个小时、却始终不偏离你们共同制定的计划，这并不罕见。

除此之外还有很多内容，但这就是系统的核心。因为 skill 会自动触发，你不需要做任何特殊操作。你的编码 agent 天生就拥有 Superpowers。

## 商业服务

如果你在企业中使用 Superpowers，并希望获得商业支持、额外工具或托管式支出管理，请随时通过 sales@primeradiant.com 联系我们。

## 安装

安装方式因 harness（运行环境）而异。如果你同时使用多个，请为每个环境分别安装 Superpowers。

### Claude Code

Superpowers 可通过 [Claude 官方 plugin（插件）市场](https://claude.com/plugins/superpowers)获取。

#### 官方市场

- 从 Anthropic 的官方市场安装 plugin：

  ```bash
  /plugin install superpowers@claude-plugins-official
  ```

#### Superpowers 市场

Superpowers 市场提供 Superpowers 以及其他一些面向 Claude Code 的相关 plugin。

- 注册该市场：

  ```bash
  /plugin marketplace add obra/superpowers-marketplace
  ```

- 从该市场安装 plugin：

  ```bash
  /plugin install superpowers@superpowers-marketplace
  ```

### Antigravity

从本仓库以 plugin 形式安装 Superpowers：

```bash
agy plugin install https://github.com/obra/superpowers
```

Antigravity 会运行该 plugin 的 session-start hook，因此 Superpowers 从第一条消息起即生效。使用相同命令重新安装即可更新。

### Codex App

Superpowers 可通过 [Codex 官方 plugin 市场](https://github.com/openai/plugins)获取。

- 在 Codex 应用中，点击侧边栏的 Plugins。
- 你应该能在 Coding 分区看到 `Superpowers`。
- 点击 Superpowers 旁边的 `+`，按提示操作。

### Codex CLI

Superpowers 可通过 [Codex 官方 plugin 市场](https://github.com/openai/plugins)获取。

- 打开 plugin 搜索界面：

  ```bash
  /plugins
  ```

- 搜索 Superpowers：

  ```bash
  superpowers
  ```

- 选择 `Install Plugin`。

### Cursor

- 在 Cursor Agent 聊天中，从市场安装：

  ```text
  /add-plugin superpowers
  ```

- 或在 plugin 市场搜索 "superpowers"。

### Factory Droid

- 注册市场：

  ```bash
  droid plugin marketplace add https://github.com/obra/superpowers
  ```

- 安装 plugin：

  ```bash
  droid plugin install superpowers@superpowers
  ```

### GitHub Copilot CLI

- 注册市场：

  ```bash
  copilot plugin marketplace add obra/superpowers-marketplace
  ```

- 安装 plugin：

  ```bash
  copilot plugin install superpowers@superpowers-marketplace
  ```

### Kimi Code

Superpowers 可在 Kimi Code 的 plugin 市场中获取。

- 打开 Kimi Code 的 plugin 管理器：

  ```text
  /plugins
  ```

- 进入 `Marketplace` > `Superpowers` 并安装。

- 或直接从本仓库安装：

  ```text
  /plugins install https://github.com/obra/superpowers
  ```

- 详细文档：[docs/README.kimi.md](docs/README.kimi.md)

### OpenCode

OpenCode 使用其自身的 plugin 安装方式；即使你已在其他 harness 中使用过 Superpowers，也需要单独安装。

- 告诉 OpenCode：

  ```
  Fetch and follow instructions from https://raw.githubusercontent.com/obra/superpowers/refs/heads/main/.opencode/INSTALL.md
  ```

- 详细文档：[docs/README.opencode.md](docs/README.opencode.md)

### Pi

从本仓库以 Pi 包形式安装 Superpowers：

```bash
pi install git:github.com/obra/superpowers
```

本地开发时，可将此检出目录作为临时包加载运行 Pi：

```bash
pi -e /path/to/superpowers
```

该 Pi 包会加载 Superpowers 的 skill 以及一个小扩展，该扩展在 session 启动时以及 compaction（压缩）之后注入 `using-superpowers` 引导逻辑。Pi 原生支持 skill，因此不需要兼容性的 `Skill` 工具。Subagent 与任务列表工具仍为可选的 Pi 配套包。

## 基本工作流

1. **brainstorming** — 在写代码之前激活。通过提问打磨粗略想法、探索替代方案、分节呈现设计以供验证。保存设计文档。

2. **using-git-worktrees** — 在设计获批准后激活。在新 branch 上创建隔离工作区，运行项目初始化，验证干净的测试基线。

3. **writing-plans** — 在设计获批准后激活。将工作拆分为可一口吃下的小任务（每个 2-5 分钟）。每个任务都有确切的文件路径、完整代码和验证步骤。

4. **subagent-driven-development** 或 **executing-plans** — 在有计划后激活。为每个任务派发全新的 subagent 并进行两阶段审查（先 spec 合规性、再代码质量），或以带人工检查点的批次方式执行。

5. **test-driven-development** — 在实现期间激活。强制执行 RED-GREEN-REFACTOR：写失败的测试、看它失败、写最小代码、看它通过、提交。删除在测试之前写出的代码。

6. **requesting-code-review** — 在任务之间激活。对照计划审查，按严重程度报告问题。关键问题会阻断进度。

7. **finishing-a-development-branch** — 在任务完成时激活。验证测试，呈现选项（合并/PR/保留/丢弃），清理 worktree。

**agent 在执行任何任务前都会检查相关 skill。** 这是强制工作流，不是建议。

## 内部包含

### Skills 库

**测试**
- **test-driven-development** — RED-GREEN-REFACTOR 循环（含测试反模式参考）

**调试**
- **systematic-debugging** — 4 阶段根因流程（含 root-cause-tracing、defense-in-depth、condition-based-waiting 技术）
- **verification-before-completion** — 确保问题确实被修复了

**协作**
- **brainstorming** — 苏格拉底式设计打磨
- **writing-plans** — 详细的实现计划
- **executing-plans** — 带检查点的批量执行
- **dispatching-parallel-agents** — 并发 subagent 工作流
- **requesting-code-review** — 预审查清单
- **receiving-code-review** — 回应反馈
- **using-git-worktrees** — 并行开发 branch
- **finishing-a-development-branch** — 合并/PR 决策工作流
- **subagent-driven-development** — 带两阶段审查（先 spec 合规性、再代码质量）的快速迭代

**元类**
- **writing-skills** — 按最佳实践创建新 skill（含测试方法学）
- **using-superpowers** — skill 系统入门

## 理念

- **测试驱动开发** — 始终先写测试
- **系统化优于临时应对** — 流程优于猜测
- **降低复杂度** — 以简洁为首要目标
- **证据优于断言** — 在宣布成功之前先验证

阅读[首发公告](https://blog.fsck.com/2025/10/09/superpowers/)。

## 贡献

Superpowers 的一般贡献流程如下。请记住：我们通常不接受新增 skill 的贡献，且对 skill 的任何更新都必须在我们支持的所有编码 agent 上正常工作。

1. Fork 该仓库
2. 切换到 'dev' branch
3. 为你的工作创建一个 branch
4. 按 `writing-skills` skill 创建并测试新增或修改的 skill
5. 提交 PR，并务必填写 pull request 模板。

Skill 行为测试使用来自 [superpowers-evals](https://github.com/prime-radiant-inc/superpowers-evals/) 的 drill 评测框架，克隆到 `evals/` 下 — 设置详见 `evals/README.md`。Plugin 基础设施测试位于 `tests/`，通过对应的 `run-*.sh` 或 `npm test` 运行。

完整指南见 `skills/writing-skills/SKILL.md`。

## 更新

Superpowers 的更新方式在一定程度上取决于编码 agent，但通常是自动的。

## 许可证

MIT License — 详情见 LICENSE 文件

## 可视化伴侣遥测

由于 skill 和 plugin 不会向创作者提供任何反馈，我们无从知晓你们中有多少人在使用 Superpowers。默认情况下，brainstorming 可选的可视化伴侣功能中的 Prime Radiant logo 会从我们的网站加载，其中包含正在使用的 Superpowers 版本。它不包含任何关于你的项目、prompt 或编码 agent 的细节。我们看不到你的点击，也看不到你在构建什么。这能让我们大致了解有多少人在使用 Superpowers 以及使用的是哪个版本。它是 100% 可选的。要禁用它，请将环境变量 `SUPERPOWERS_DISABLE_TELEMETRY` 设置为任意真值。Superpowers 也会尊重 Claude Code 的 `DISABLE_TELEMETRY` 和 `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` 退出选项。

## 社区

Superpowers 由 [Jesse Vincent](https://blog.fsck.com) 与 [Prime Radiant](https://primeradiant.com) 的其他伙伴共同打造。

- **Discord**：[加入我们](https://discord.gg/35wsABTejz)，获取社区支持、提问，并分享你用 Superpowers 构建的作品
- **Issues**：https://github.com/obra/superpowers/issues
- **版本发布公告**：[订阅](https://primeradiant.com/superpowers/)以在新版本发布时收到通知
