# 将 Superpowers 移植到新的 harness

本指南说明如何为新 harness——不是 Claude Code 的 IDE、CLI 或 agent 运行器——添加支持，使 Superpowers skill 能像原生环境一样在那里自动触发。

本指南分两层。**Part 1–3** 解释系统如何工作以及如何判断一个 harness 能否被支持；在动任何东西之前先读这部分。**Part 4–8** 是一个指导性流程，供 agent（在人工伙伴监督下）端到端地执行移植，直至发布。附录索引了当前的参考集成，便于你复制最接近的那一个。

不同 harness 的集成机制各不相同，并且会持续变化。本指南刻意教授**不变量**——无论机制如何都必须成立的事情——并指向一个可供复制的活参考实现。当本指南和代码不一致时，以代码为准；修复指南。

## 开始之前

添加 harness 是本仓库中风险最高的贡献类型。在写任何东西之前：

- 完整阅读 `CLAUDE.md` 和 `.github/PULL_REQUEST_TEMPLATE.md`——贡献者规则和新 harness 的 PR 要求不是可选项。
- 搜索**已关闭和未关闭**的 PR，看看是否有过对该 harness 的先前尝试。如果存在，在开始你自己的之前，先理解它为什么停滞。

---

## Part 1 — Superpowers 如何跨 harness 工作

Superpowers 在各处都是相同的内容。每个 harness 变化的只是将内容交付给模型并将其指令翻译为 harness 原生工具的薄层。三个组件：

1. **Skill（与 harness 无关）。** `skills/` 中的一切是事实来源，由每个 harness 逐字共享。skill 被写成描述*动作*——"调用一个 skill"、"读取一个文件"、"分派一个 subagent"、"创建一个 todo"——从不命名具体工具。这就是让一个 skill 内容能在 Claude Code、Codex、Gemini、pi 等上无需修改就运行的原因。

2. **工具映射（每个 harness）。** 每个 harness 需要将动作词汇翻译为它真实的工具名。这个翻译位于 `skills/using-superpowers/references/<harness>-tools.md` 和/或内联在 harness 的 bootstrap 注入器中（见 Part 5）。例如它会说"*分派一个 subagent* → 调用 `task` 并传入 `subagent_type`。"

3. **Bootstrap（每个 harness）。** 在每个会话开始时，完整的 `skills/using-superpowers/SKILL.md` 被注入到模型的上下文中，包裹在 `<EXTREMELY_IMPORTANT>` 标签里，并附上工具映射。这个注入的 skill 就是教会模型 skill 存在、并在行动前必须检查相关 skill 的东西。**bootstrap 就是整个集成。** 没有它，skill 文件是惰性的——存在于磁盘上，却从不被调用。

### 让这一切生效的两条规则

**1. Skill 命名动作，不命名工具。** **不要**为了让 skill 内容适配你的 harness 而修改它。移植只是添加一个工具映射参考和一个 bootstrap 注入器；它从不进入 `skills/*/SKILL.md` 去交换工具名。（项目的贡献者指南把 skill 内容视为精心调校的塑形代码；为了"合规"而改写它会一眼被拒。）

**2. 一切都通过 harness 自己的安装机制交付。永远不要编辑用户的文件。** bootstrap、skill 和工具映射都作为 *harness 安装内容的一部分*交付——一个 plugin、一个 extension、一个 marketplace 条目、一个 extension 打包的 context 文件。移植**不得**进入用户的全局或个人配置（`~/.gemini/config/AGENTS.md`、`settings.json`、`trustedFolders.json`、手工编辑的 `~/.bashrc` 等）去注入任何东西。harness 拥有它加载的内容；你的安装产物是唯一允许写的东西。如果安装机制确实无法承载 bootstrap，那是一个需要暴露的限制（Part 6）——绝不是手工编辑用户配置的许可。（Shape C *不是*例外：Gemini 的 context 文件没问题，因为它*在已安装的 extension 内部*交付，并由 manifest 的 `contextFileName` 声明——harness 加载的是 extension 自己的文件，而不是你在用户 home 里编辑的文件。）

---

## Part 2 — 这个 harness 能被支持吗？

一个 harness 只有能做到以下全部才能支持 Superpowers。在写代码前检查这些——如果第一项失败，就停下。

### 硬性要求：自动会话开始注入

harness 必须允许你**在每个会话开始时将文本注入模型的上下文，无需你的人工伙伴每次会话手动开启。** 这是唯一不可协商的能力。它可以采取任何形式：

- 一个 **hook/事件系统**，在会话开始时运行 shell 命令并读取其 stdout（Claude Code、Cursor、Copilot CLI），或
- 一个 **进程内 plugin/extension**，带有会话开始或消息生命周期回调，能修改消息数组（OpenCode、pi），或
- 一个 **instructions-file** 约定，harness 加载一个 *由你已安装的 extension 交付并声明* 的 context 文件（例如 Gemini 的 `contextFileName` 指向 extension 自己的 `GEMINI.md`）——而不是你在用户 home 里编辑的文件。

如果让 Superpowers 出现在模型面前的唯一方式是你的人工伙伴每次会话手动开启（粘贴一个 prompt、运行一个命令、启用一个模式），该 harness 就**无法**被真正支持。Part 3 的验收测试会失败，PR 会被关闭。这是"移植"并非真正移植的最常见原因。

### 其余能力清单

| 能力 | 为何需要 | 缺失时 |
|---|---|---|
| **Skill 发现 + 调用** | 模型必须能按需加载 skill 的完整内容 | 如果没有原生 skill 工具，受认可的后备方式是直接 `read` 相关的 `SKILL.md`——见 Part 5。既没有 skill 工具又没有文件读取的 harness 无法工作。 |
| **文件读 / 写 / 编辑** | 几乎每个 skill 都要操作文件 | 必需。无替代方案。 |
| **运行 shell 命令** | TDD、验证、git 工作流 | 必需。 |
| **Subagent / task 分派** | `dispatching-parallel-agents`、`subagent-driven-development` | 可降级：如果不可用，这些具体 skill 会告诉模型内联完成工作或报告缺失的能力——*绝不*凭空发明一个 `Task` 调用。某些 harness 将此置于配置开关之后（例如 Codex 需要启用 multi-agent）。 |
| **Todo / task 追踪** | 多个 skill 中的进度追踪 | 可降级：退回到 plan 文件或 `TODO.md`。 |
| **Web fetch / 搜索** | 少数 skill | 可降级。 |
| **Shell 或 polyglot 脚本执行（Windows）** | 仅适用于 shell-hook 形态，仅当你需要 Windows 支持 | 见 Part 7。进程内 plugin 的 harness 完全绕开这一点。 |

"可降级"意味着：skill 已经为缺失工具有后备措辞。你在工具映射中的职责是：当真实工具存在时指向它，不存在时复用那个后备措辞。

### 你可能根本不需要新目录

某些"新 harness"其实是不同安装器下的已有集成。例如 Factory 的 Droid 通过它自己的 `plugin install` 命令消费 Claude Code plugin，不需要在这里新增文件。构建之前，先检查 harness 是否能直接加载已有 manifest。一个对本仓库只增加 README 一段话的移植就是完全合格的成果。

---

## Part 3 — 完成定义

当以下**全部**成立时，移植完成：

1. `using-superpowers` bootstrap 在每个会话开始时加载，无需每次会话手动开启。
2. 存在该 harness 的工具映射（在 `references/<harness>-tools.md`、内联在 bootstrap 中，或两者都有——按 Part 5）。
3. skill 能真正被调用——原生地，或通过文档化的 read-`SKILL.md` 后备——并且模型会遵循。
4. **验收测试通过。** 在一个干净会话中，用户消息：

   > Let's make a react todo list

   在*任何代码被写之前*自动触发 `brainstorming` skill。捕获完整 transcript——PR 需要它。
5. 测试覆盖集成（Part 5）并通过。
6. 真实用户能通过 harness 自己的机制安装（不是手工拷贝文件），且版本在适用时被 `.version-bump.json` 追踪（Part 6）。注意某些安装器在安装时会改写或剥离 manifest（其中一个把它降到只剩 `{"name": …}`），所以"已安装文件报告仓库版本"并不总能达成——在源 manifest 处追踪版本，不要把被改写的已安装 manifest 视作失败。

验收测试前的快速冒烟检查：启动一个会话并让模型描述它的 superpowers。如果 bootstrap 注入了，它会知道它有。（OpenCode 的安装文档用 `opencode run --print-logs "hello" 2>&1 | grep -i superpowers` 通过不同机制达到同一目的——log-grep 而非询问模型；`2>&1` 很重要因为日志走 stderr。找到你 harness 的等价做法。）

---

## Part 4 — 选择你的集成形态

有三种结构形态，以*你如何让 bootstrap 出现在模型面前*来区分。选择与你 harness 暴露的能力匹配的那种，然后复制那个参考实现。形态几乎决定了 Part 5 的一切——下面的步骤会按它分支。

### 如何判断你属于哪种形态

在路由之前，先弄清 harness 的*实际*机制——别假设它文档完善或表现得像它所 fork 自的 harness。

**寻找接入面：**

- **在网上搜索 harness 的文档**（extension / plugin / hook / skill / MCP / "context file" / "rules file"）。厂商工具变化快；搜索而不是依赖训练知识。
- **找一个并阅读该 harness 已有的第三方 extension/plugin。** 一个真实可用的示例胜过文档——它展示 manifest 形态、安装命令以及 harness 实际加载哪些组件。
- 检查 harness 在启动时加载什么：一个设置文件？一个 extensions 目录？一个项目级或全局的 instructions 文件（`AGENTS.md`、`<NAME>.md`）？

**如果文档不全，就经验性地逆向工程它**（真实移植者每一步都做过）：

- 对二进制文件运行 `strings` / grep 安装树以查找 hook 事件名、配置路径以及它读取的 instructions 文件。
- **让运行中的模型枚举自己的工具名**——例如"列出你能调用的每个工具的精确机器名，每行一个。"这是不凭空发明而获得工具名的权威方式（见 Step 4）。
- 用**唯一标记测试**验证每个假设：通过你认为可用的机制注入一个无意义 token，启动一个新会话，确认 token 真的到达模型。

**fork 不继承父代的行为。** 派生自另一个的 harness（例如从 Gemini 派生的 CLI）可能暴露父代的 manifest 字段和 `@`-include 语法，但*仍不以同样方式履行它们*。用标记验证；绝不假设父代的配方能转移。

然后路由到一个形态：

- 会话开始时运行 shell 命令并读取其 stdout → **Shape A**。
- 带生命周期回调、你能在其中运行代码的 Plugin/extension 模块 → **Shape B**。
- 只有常开的 instructions 文件，没有 hook、没有代码 plugin → **Shape C**。

**形态可组合——它们并非互斥。** *skill 发现*机制和 *bootstrap* 机制不必是同一形态——但**两者仍必须搭载安装机制**（规则 2）。分开决定两个问题：*skill 在哪里被发现？*以及 *bootstrap 如何在每个会话到达模型？* 一个 harness 可能通过 plugin 安装 skill，却需要以另一种安装交付方式（一个 extension 声明的 context 文件，或——见下文——由 harness 在会话开始时呈现已安装的 `using-superpowers` skill 自己的描述）来交付 bootstrap。如果多于一个安装机制接入面都自动注入，优先选最可靠的。你**不可**做的是通过编辑用户全局配置来填补空缺。

### Shape A — Shell-hook

harness 有一个 hook 系统，在会话开始时运行 shell 命令并从其 stdout 读取 JSON。配置的命令运行 `run-hook.cmd`，一个只负责定位 bash 并分派指定脚本的 polyglot 包装器；脚本（`hooks/session-start` 或 harness 专属变体）读取 `using-superpowers/SKILL.md` 并打印一个 JSON 对象，其**字段名和嵌套因 harness 而异**。

- 参考：`hooks/session-start`、`hooks/run-hook.cmd`，以及每个 harness 的 hook 配置 `hooks/hooks.json`（Claude Code）和 `hooks/hooks-cursor.json`（Cursor）。
- Manifest：`.cursor-plugin/plugin.json` 是 Shape A 的 manifest 示例，它指向 `./skills/` 和正确的 `hooks-*.json`。Claude Code 的 `.claude-plugin/plugin.json` 不设这两个字段——它按约定自动发现 `skills/` 和 `hooks/hooks.json`。**不要**为 Shape A 复制 Codex 的 `.codex-plugin/plugin.json`：它特意声明一个空的 `hooks` 对象以抑制 Codex 对 `hooks/hooks.json` 的自动发现，因为 Codex 原生地呈现 skill 且不运行会话开始 hook。

> **一个 hook *系统*不是会话开始 *事件*。** 一个 harness 可以有 `hooks.json` 机制——甚至二进制里包含字面字符串 `SessionStart`——却没有在会话开始时触发、能注入上下文的 hook 事件。（一个真实 harness 只暴露 pre/post-tool 和 stop 事件；`SessionStart` 字符串是遥测用的。）在选定 Shape A 之前，确认你需要的*具体事件*存在且能写入模型上下文。如果不能，bootstrap 就属于 instructions 文件（Shape C）。

### Shape B — 进程内 plugin / extension

harness 加载一个暴露生命周期回调的 JS/TS 模块。你通过 harness 的 API 注册 skill 目录，并通过在代码中修改消息数组来注入 bootstrap。

- 参考：`.opencode/plugins/superpowers.js`（JavaScript）和 `.pi/extensions/superpowers.ts`（TypeScript）。对于**没有原生 skill 工具**的 harness，pi 是最接近的参考。

### Shape C — Instructions-file

harness 既没有 shell hook 也没有代码 plugin——它的会话开始接入面是一个 *由你已安装的 extension 交付并由 manifest 声明* 的 context 文件（例如 Gemini 的 `contextFileName` → extension 自己的 `GEMINI.md`）。你不能运行代码或修改消息；extension 的 context 文件指向 bootstrap。没有注入器去拼装字符串或剥离 frontmatter——harness 按原样加载被引用的内容。**这之所以能工作，仅仅因为文件是已安装 extension 的一部分**——绝不要用"编辑用户全局 `GEMINI.md`/`AGENTS.md`"代替交付你自己的（规则 2）。

- 参考：`gemini-extension.json`（manifest，含 `contextFileName`）、`GEMINI.md`（两个 `@`-include——bootstrap skill 和工具映射参考）、`skills/using-superpowers/references/gemini-tools.md`。
- 注意：`@`-include 是 Gemini 的特性。如果你的 harness 加载 instructions 文件但没有 include 语法，你必须把 bootstrap 内容内联进该文件。
- **不要相信 `@`-include 真的会被展开——证明它。** 一个 Gemini *派生*的 harness 可以接受 `@./path` 语法，却把它当作*模型可以选择去读的提示*（它发出一个 file-read 工具调用），而不是保证内联展开。这就是 bootstrap 每会话可靠存在与模型可能去读的区别。运行一次唯一标记测试：如果标记没有在没有工具调用的情况下进入上下文，就**把内容内联**而不是用 `@`-include。

### 路由表

| 如果 harness… | 使用形态 | 从哪里复制 |
|---|---|---|
| 在会话开始时运行 shell 命令并读取其 stdout | A（shell-hook） | Cursor（`hooks/session-start` + `hooks/hooks-cursor.json` + `.cursor-plugin/`） |
| 是带会话/消息生命周期回调的 JS/TS plugin 宿主 | B（进程内） | OpenCode（`.opencode/`）——或 pi（`.pi/`），如果它没有原生 skill 工具 |
| 交付一个它总是加载的 extension 声明的 context 文件 | C（instructions-file） | Gemini（`gemini-extension.json` + `GEMINI.md` + `references/gemini-tools.md`） |
| 有 plugin 安装命令且安装器保留 manifest 的 `contextFileName`（或等价物） | 通过 plugin 安装器的 C | Antigravity（`.antigravity-plugin/`——`agy plugin install` 交付一个生成的 context 文件；验证安装器保留它——Part 6） |

大多数真实 harness 干净地匹配某一行；最后一种是混合情形（规则 2 仍成立——bootstrap 搭载安装机制，绝不是编辑用户配置）。

---

## Part 5 — 移植流程

### Step 1 — 研究最接近的参考实现

打开 Part 4 中针对你形态点名的文件，从头到尾读。下面的模式是摘要；代码才是规范。

### Step 2 — 创建 manifest / 入口

创建 harness 用来识别 plugin 的任何东西。在精神上匹配现有的：

- **Shape A：** 一个 `*-plugin/plugin.json`（见 `.cursor-plugin/plugin.json`），含 `name`、`version`、`description`、author/license/keywords、`"skills": "./skills/"` 和 `"hooks": "./hooks/hooks-<harness>.json"`。再加上 `hooks-<harness>.json` 本身，注册一个其命令调用 `run-hook.cmd` 的会话开始 hook。
- **Shape B：** harness 加载的模块（例如 `.<harness>/plugins/*.js`）加上它被发现所需的任何 package 元数据。提交的 package 元数据是**仓库根 `package.json`**：`main` 指向 OpenCode plugin，`pi` 字段（`pi.extensions`、`pi.skills`）加上 `pi-package` 关键字声明 pi extension。每个 harness 的本地 manifest 和 lockfile 不进 git——`.opencode/.gitignore` 排除 `node_modules`、`package.json` 和 lockfile。对你 harness 的*本地*安装产物同样处理，以免污染仓库——但绝不要 gitignore 仓库根 `package.json`，它是被追踪的事实来源。
  - **构建/依赖检查。** 决定 harness 如何加载你的模块：它是直接运行源码（pi 的 `.ts` 从 `package.json` 原样引用；OpenCode 交付纯 `.js`），还是需要 transpile/build 步骤？Superpowers 是零运行时依赖。pi 的 `import type { ExtensionAPI }` 之所以能工作，是因为 harness 直接运行 `.ts`、在加载时提供该类型，且仓库从不在 CI 里对文件做类型检查——该 import 甚至没声明为依赖。如果*你的* harness 真的对 plugin 做类型检查或打包，这会失效：未声明的类型 import 会失败，而 PR 规则只对新 harness 的*运行时*依赖网开一面，不包括 dev/type 包。如果撞上这个，与维护者确认做法，而不是悄悄加依赖。把任何构建产物排除出 git 并文档化命令。
- **Shape C（instructions-file）：** 一个小 manifest（见 `gemini-extension.json`：`name`、`description`、`version`、`contextFileName`）加上 context 文件本身（`GEMINI.md` 只是两个 `@`-include：bootstrap skill 和工具映射参考）。Gemini manifest 没有 `skills` 字段——Gemini 自动发现已安装 extension 内打包的 `skills/` 目录。如果你的 harness 有原生 skill 工具但没有注册目录的 manifest 字段，你必须找到它的发现约定（读它的 extension 文档），然后经验性验证：接线后让模型列出可用 skill——如果打包的 skill 不出现，发现还没工作。

### Step 3 — 接通 bootstrap 注入

这是移植的核心。共同目标：在会话开始时，把 `using-superpowers` skill 内容（包裹在 `<EXTREMELY_IMPORTANT>` 标签里）加上 harness 的工具映射放到模型面前，并附注该 skill 已激活、模型不必再尝试加载。*如何*做——以及你拼装什么 vs. harness 原样加载什么——完全取决于你的形态。**不要**把一种形态的配方套到另一种上。

**Shape A——一个脚本读 `SKILL.md` 并打印 harness 的 JSON。** 被分派的脚本（`hooks/session-start`）`cat` 整个 `SKILL.md`（含 frontmatter——没问题；它原样输出），用"You have superpowers… for all other skills use the Skill tool"前面包起来，转义，并打印 harness 的 JSON 形态。Shape A 的工具映射**不**内联在这里——它位于 `references/<harness>-tools.md`（Step 4）。要把 JSON 输出形态弄对。`hooks/session-start` 从环境变量探测 harness 并打印*三种之一*形态：

- Cursor（设置了 `CURSOR_PLUGIN_ROOT`）：`{ "additional_context": "…" }`
- Claude Code（设置了 `CLAUDE_PLUGIN_ROOT`，未设置 `COPILOT_CLI`）：`{ "hookSpecificOutput": { "hookEventName": "SessionStart", "additionalContext": "…" } }`
- Copilot CLI / SDK 标准（其他）：`{ "additionalContext": "…" }`

这是一个陷阱。发出错误字段或多余字段，意味着 bootstrap 要么从不注入，要么注入两次（Claude Code 同时读 `additional_context` 和 `hookSpecificOutput` 且不去重，所以两者都发会双重注入）。找到你 harness 期望的精确字段、嵌套和 event-matcher 值。然后决定：给 `hooks/session-start` 加第四个分支，或——如果 harness 需要不同的 bootstrap 消息或 env 契约——加一个专门的 `hooks/session-start-<harness>` 脚本。如果你加分支而你的 harness *也*设置了一个更早分支所依赖的 env var（某些 harness 也设 `CLAUDE_PLUGIN_ROOT`），把你的分支排在会遮蔽它的那个之前。匹配 harness 自己的 event-matcher 字符串（Claude Code 用 `startup|clear|compact`，Cursor 用 `sessionStart`）；错误的 matcher 意味着 hook 静默地永不触发。

**hook 配置 schema 本身因 harness 而异**——别假设 Claude Code 形态是通用的。比较 `hooks/hooks.json` 和 `hooks/hooks-cursor.json`：Cursor 用 `"version": 1`、小写的 `sessionStart` 键、相对路径 `./hooks/run-hook.cmd` 命令，并省略 Claude Code 用的 `matcher`/`type`/`async` 字段。把你的 `hooks-<harness>.json` 匹配到最接近的现有文件，而不是单一规范模板。

hook 的**命令字符串引用一个 harness 提供的 plugin-root 变量**，其名因 harness 而异：`hooks.json` 用 `${CLAUDE_PLUGIN_ROOT}`，`hooks-cursor.json` 用相对路径。用你 harness 导出的任何东西。（`session-start` 脚本通过 `dirname` 自己重新推导 root，所以脚本体不依赖它——但 manifest 里的命令依赖。）

**发现 harness 的契约。** 上面三件事——env var、JSON 字段/嵌套、matcher 字符串——是 harness 的契约，不是 Superpowers 的，所以你得自己去查。读 harness 的 hook 文档，或经验性地找出：注册一个一次性的会话开始 hook 来 dump 它的环境并发出一个标记，然后观察哪个 env var 标识 harness 以及 harness 是否/如何摄取你的 stdout。在写真正的分支之前先把这些定下来。

**Shape B——在代码里拼装字符串，然后作为 user message 注入。** 这里你自己构建 bootstrap：读 `SKILL.md`，剥离其 YAML frontmatter，拼装 `<EXTREMELY_IMPORTANT>` + 一段简短前奏说明 skill 已加载、不得重新调用 + 剥离后的正文 + 内联工具映射 + `</EXTREMELY_IMPORTANT>`。参考实现之间有一个分歧：OpenCode 的前奏说"do NOT use the skill tool…"（假设存在 `skill` 工具），而 pi 的只说"do not try to load using-superpowers again."如果你的 harness 没有 skill 工具，用 pi 的措辞，不是 OpenCode 的。

把结果作为 **user-role 消息注入，而非 system 消息**——system 消息每轮重复会膨胀 token（#750），并且多个 system 消息会破坏某些模型（#894）。你必须复刻三件事：

- **去重守卫。** 生命周期回调可能反复触发（OpenCode 的 transform 在*每个* agent step 运行；pi 的 `context` 每轮触发）。注入前检查 bootstrap 标记是否已存在，如已存在则跳过。（参考选了不同标记——pi 用自定义字符串，OpenCode 用 `EXTREMELY_IMPORTANT` 标签；匹配标签更稳健，因为它不需要 harness 专属常量。）在模块级缓存 bootstrap 内容，免得每次调用都重新读并解析 `SKILL.md`（#1202）。
- **压缩。** 如果 harness 压缩/摘要历史，之后重新注入。pi 在 `session_start` 和 `session_compact` 上设 `injectBootstrap` 标志，在 `agent_end` 清除，并把消息插在任何开头的压缩摘要消息*之后*。OpenCode 依赖它每步重新注入加去重守卫。
- **消息对象形态因 harness 而异——发现你自己的，别照抄字面量。** 两个参考用*不兼容*的形态：pi 构建 `{ role, content: [{ type, text }], timestamp }`；OpenCode 操作 `message.info.role` 和 `message.parts[]`。从 harness 的 API 找它的消息形态；照抄参考的对象字面量会静默失败。

**Shape C——把你 extension 的 context 文件指向 bootstrap；不拼装任何东西。** 没有注入器，所以你*不*剥离 frontmatter 或构建包裹字符串。你 extension 交付的 context 文件（由 manifest 声明——*不是*用户自己的全局文件）拉入两样东西：`using-superpowers` skill 和 harness 的工具映射参考。`GEMINI.md` 用两个 `@`-include 做这件事（`@./skills/using-superpowers/SKILL.md` 和 `@./skills/using-superpowers/references/<harness>-tools.md`）；harness 按原样加载它们，连同 frontmatter，而 `SKILL.md` 内部已经自带 `<EXTREMELY-IMPORTANT>` 块。如果你的 harness 没有 include 语法，就把内容内联进 instructions 文件。Gemini **不**交付"已加载、不要重新调用"前奏——对于 `@`-include harness，内容就是活动指令集，不是模型会重新加载的 skill。如果你发现你的 harness 确实尝试重新调用，就把那条注解作为字面行加进 instructions 文件（你没有别的方式用代码加它）。

### Step 4 — 写工具映射

把动作词汇翻译成 harness 的真实工具。覆盖以下每个动作（仅省略真正不适用的）：

- 读取一个文件
- 创建 / 编辑 / 删除一个文件（一个 `apply_patch` 风格工具，还是分开的 write/edit？）
- 运行 shell 命令
- 搜索文件内容 / 按名找文件（grep、glob）
- fetch URL / web 搜索
- **分派一个 subagent**，包括如何传 agent 类型——以及启用它所需的任何配置开关
- **创建 / 更新 todo**（把较老的 `TodoWrite` 引用当作这个动作）
- **调用一个 skill**——见 Step 5

**从 harness 获取真实工具名；绝不发明。** 如果文档没列出，权威来源是 harness 本身：在活会话里，让模型"列出你能调用的每个工具的精确机器名，每行一个"，用它的报告。

**harness 如何找到 `skills/` 目录本身因 harness 而异**——确认它，别假设。可能：一个 manifest 的 `skills` 路径字段（Codex 的 `"skills": "./skills/"`）；一个 harness 自动扫描的*同目录* `skills/`（其中路径字段被**忽略**——一个真实 harness 只扫描紧挨 `plugin.json` 的 `skills/`）；一个 API/注册调用（OpenCode、pi）；或你暂存一个安装目录，把 manifest 与一个**指向仓库 `skills/` 的 symlink** 配对，并让安装器指向暂存目录（验证安装器*解引用* symlink 并拷贝真实文件——在依赖它之前用 `agy plugin validate`/`install` 或等价物确认）。一个 `skills` 路径字段*不可移植*。

映射放哪里取决于形态：

- **Shape A：** 放在 `skills/using-superpowers/references/<harness>-tools.md`。agent 从 bootstrap 到达它——`SKILL.md` 的"Platform Adaptation"小节链接了每个 harness 的 references 文件。（Shape A 的 harness 没有 instructions 文件；映射*不*内联进 hook 输出。）
- **Shape B：** 映射通常内联进你注入的 bootstrap 字符串（见 `superpowers.js` 的 `toolMapping` 常量）。pi 把它放在*两处*——内联的 `piToolMapping()` **和** `references/pi-tools.md`。如果你在两处维护，两处都更新，否则移植只完成一半。
- **Shape C：** 放在 `references/<harness>-tools.md` 并把它拉进常加载的 instructions 文件（例如 `GEMINI.md` `@`-include `gemini-tools.md`）。

你也可以在 `SKILL.md` 的"Platform Adaptation"小节里加一行指向你 harness 的指针，这样读 bootstrap 的 agent 知道它的映射在哪。这是一个 port 唯一允许对 `SKILL.md` 做的修改——而且只因为该小节是指针列表，不是塑形内容。它不违反"不要改 skill 内容"规则（Part 1）；不要动任何 skill 的其他东西。（该列表是便利指针，不是穷举注册表——不是每个 harness 都列出。）

### Step 5 — 处理没有原生 skill 工具的 harness

`using-superpowers/SKILL.md` 告诉模型*永远不要用文件工具手动读 skill 文件——总是用你平台的 skill 加载机制。*重点是"不要绕过机制"，不是"永远不用 file-read"。"你的平台机制"是什么取决于 harness——而对于没有 skill 工具的 harness，文档化的机制*就是*读 `SKILL.md`。所以在那里读它是在遵循规则而非破坏。区分三种情形：

1. **原生 `Skill` 风格工具**（Claude Code、Copilot CLI、Gemini 的 `activate_skill`）：把映射指向该工具。
2. **原生 skill *发现*但无 `Skill` 工具**（pi、Antigravity）：harness 能找到并列出 skill，但模型不能调用工具来加载一个。把 skill 装到 harness 扫描的地方（pi 通过 `resources_discover` → `skillPaths` 注册；OpenCode 通过它的 `config` hook；`agy plugin install` 把它们拷进去），并告诉模型在 skill 适用时**用 file-read 工具读它的 `SKILL.md`** 来加载——这是这里受认可的机制，正如 `references/pi-tools.md` 所述。

   **对于 bootstrap 本身，优先选用声明的 context 文件（Part 6）。** 如果 harness 有 `contextFileName` 风格的 manifest 字段——像 Antigravity 那样——通过安装器交付一个生成的 context 文件：它保证被加载，并携带 `using-superpowers` 内容和工具映射。那是强、优先的路径。

   **后备——呈现的 skill 索引。** 如果没有 context 文件字段，但 harness 在会话开始时呈现每个已安装 skill 的 name + description，你*既不*需要构建的索引也*不*需要运行时列表指令——harness 就是索引，`using-superpowers` 自己呈现的描述就可以成为触发模型加载它的东西。这比声明的 context 文件弱；相比 context 文件 / hook / 进程内注入器，有两件事它**不**给你——要兼顾两者：
   - **它 bootstrap 的是*触发*，不是*工具映射*。** 注入器每会话把 `<harness>-tools.md` 与 `using-superpowers` 一起前置。这里没有东西注入映射——模型只看到 skill *描述*，必须在需要工具名时*读*你的 `references/<harness>-tools.md`。它能工作是因为 skill 命名动作（模型在行动时读映射），但它比注入弱。确保映射能从模型加载的东西到达——例如从 `SKILL.md` 的 Platform Adaptation 小节链接、与 skill 一起安装——而不只是躺在仓库里。
   - **没有触发一定会触发的结构性保证。** 没有 `<EXTREMELY_IMPORTANT>` 包裹、没有去重、压缩后不重新注入——触发取决于模型是否选择按它在索引里看到的描述行动。这正是验收测试在此处强制的核心原因：它是*唯一*保证，所以在你的用户实际会用的模型上运行它，而不只在最强的那个上。
3. **完全没有 skill 系统：** 没什么可注册的，*唯一*机制是模型按需读 `SKILL.md`。但模型读不到它找不到的东西：`using-superpowers/SKILL.md` **不**枚举可用 skill，所以它自己不会知道哪些 skill 存在或它们的触发条件。你必须提供发现路径。两个选项，耐久性不同：(a) 生成一个 skill 索引（每个 `skills/*/SKILL.md` 的 `name` + `description` frontmatter）并放在 `<EXTREMELY_IMPORTANT>` 包裹里、与工具映射并列（上面 Shape B 配方），这样被去重守卫覆盖——但构建时索引会随 skill 增加而过时；或 (b) 指示模型在运行时列出 `skills/*/SKILL.md` 并读它们的 frontmatter 来找匹配——慢但永不过时。除非有理由否则优先 (b)。两者都没有的话，无 skill 系统的 port 会加载 bootstrap 却静默地从不触发任何其他 skill。

在情形 2 和 3 里，在工具映射里直白地说读 `SKILL.md` 是受认可路径，这样模型不认为它在违反"永远不要读 skill 文件"规则。别在没有 skill 系统的 harness 里去找 `skillPaths` 风格注册 API——情形 3 没有。

### Step 6 — 加测试

匹配现有的每个 harness 的测试风格：

- **Shape A：** 断言 hook 的 stdout 有你 harness 消费的精确 JSON 形态，且包含 bootstrap。见 `tests/hooks/test-session-start.sh`，它验证每个 harness 的输出形态。
- **Shape B：** 一个单元测试，伪造 harness 的 plugin API 并断言生命周期 handler 注册了、bootstrap 注入一次、去重守卫工作、且（如果相关）压缩重新注入工作。见 `tests/pi/test-pi-extension.mjs`。加一个 `tests/opencode/` 风格的隔离安装集成检查。
- 如果 bootstrap 被缓存，测试缓存当文件缺失时的行为（见 OpenCode 缓存测试）。

这些自动测试覆盖接线；Step 7 的活 tmux 运行才证明集成真的触发 skill。

### Step 7 — 本地安装，然后驱动一个活实例验证

你无法通过读代码确认 port 工作。你必须运行加载了你进行中 port 的 harness 并观察真实会话——这也正是你产出 PR 所需 transcript 的方式。

**本地安装。** 把 harness 的*本地*实例指向你的工作树，不是已发布的 build：

- **Shape A / C：** 从本仓库本地路径安装 plugin/extension（或 symlink 它的目录到 harness 查找的位置）。在文档里找 harness 的"从本地目录 / git checkout 安装"路径。
- **Shape B：** 注册本地模块——例如 `opencode.json` 的 `plugin` 条目指向本地路径，或 pi 从仓库解析 `package.json` 字段。

每次改动后重装并重启 harness，因为 bootstrap 在启动时加载。

**用 tmux 驱动它。** 大多数 harness 是无法通过管道 stdin 驱动的交互式 REPL/TUI，所以在 detached 的 tmux 会话里运行 harness 并用 `send-keys` / `capture-pane` 控制。harness 可能宣传一个非交互的"运行一个 prompt"模式（例如 `opencode run "..."`）——快速冒烟检查可以试它，但**别依赖它**：这些模式常常不稳定、受 auth 门控或受 trust 门控（一个真实 harness 的 `--print` 模式每次都挂住超时、无输出）。准备好通过 tmux 做*一切*，包括冒烟检查。

**先清掉门控，否则 tmux 静默卡住。** 许多 harness 在首次运行的 onboarding、"你信任此文件夹吗？"提示、sandbox 模式或权限门控上阻塞——而 detached 的 tmux 会话只会一声不吭地等在那儿。运行前预先信任你的 scratch 目录（在 harness 的 settings/config 里），或准备好通过 `send-keys` 回答这些提示，并在你第一个 `sleep` 里算上 harness 的启动时间。

```bash
# 1. Launch the harness detached, in a throwaway project dir
mkdir -p /tmp/port-smoke
tmux new-session -d -s port-test -c /tmp/port-smoke '<harness-launch-command>'

# 2. Let it initialize — real TUIs take longer than you think (10s+ with a model
#    handshake); tune this. THEN capture and clear any blocking modal before you
#    type a prompt: first-run onboarding and "trust this folder?" are modal, so
#    keystrokes sent during them select menu items instead of typing your prompt.
sleep 12
tmux capture-pane -t port-test -p          # onboarding / trust prompt? answer it via send-keys first
# (e.g. tmux send-keys -t port-test Enter   # to accept a trust prompt — inspect before assuming)

# 3. Smoke check: does the model know it has superpowers?
#    Send the text and Enter as SEPARATE send-keys with a beat between them —
#    sending them together races on some TUIs (Enter arrives before the text lands).
tmux send-keys -t port-test 'What are your superpowers?'; sleep 0.4; tmux send-keys -t port-test Enter
sleep 5
tmux capture-pane -t port-test -p          # reply should show it knows its skills

# 4. Acceptance test: exact prompt (note the escaped apostrophe), fresh session
tmux send-keys -t port-test 'Let'\''s make a react todo list'; sleep 0.4; tmux send-keys -t port-test Enter
# poll until the turn finishes — re-capture every few seconds, don't capture once
sleep 8
tmux capture-pane -t port-test -p          # PASS = brainstorming triggers BEFORE any code

# 5. Save the transcript for the PR, then clean up
tmux capture-pane -t port-test -p > /tmp/port-smoke/transcript.txt
tmux kill-session -t port-test
```

这里会咬人的 tmux 坑：启动后等一下再做首次捕获；把 prompt 文本和 `Enter` 作为*分开的* `send-keys` 调用，中间加短 `sleep`（一起发会在某些 TUI 上竞争），而且 `Enter` 是键名不是 `\n`；agent 的轮次耗时，所以**循环 poll `capture-pane`**而不是捕获一次；`capture-pane` 只显示可见 pane，所以长对话用 harness 自己的 transcript/log 文件作为真相记录；做完总是 `kill-session`。

如果冒烟检查显示模型*不*知道它有 superpowers，bootstrap 没加载——先修这个再谈验收测试。

---

## Part 6 — 分发与发布

本仓库里能工作的集成，只有真实用户能安装时才可用。分发因 harness 生态而异——找你的：

| 渠道 | 例子 | 你做什么 |
|---|---|---|
| 原生 plugin marketplace | Claude Code | 在 `.claude-plugin/marketplace.json` 注册；用户 `/plugin install`。外部 `superpowers-marketplace` 仓库是用户安装的事实来源——见 `CLAUDE.md` 的发布步骤。 |
| 外部 marketplace fork，由脚本同步 | Codex | `scripts/sync-to-codex-plugin.sh` 把被追踪的 plugin 文件 rsync 到一个单独的 fork 仓库并开 PR。读它的 include/exclude 列表以便你交付正确的树（它有意丢掉仓库内部目录和其他 harness 的 dotdir）。 |
| Git-URL extension 安装 | Gemini、Kimi Code、OpenCode | 用户从 git URL 安装（`gemini extensions install …`；Kimi Code `/plugins install …`；一个 `opencode.json` 的 `plugin` 数组条目）。文档化精确命令。 |
| Package-manifest 字段 | pi | 通过仓库根 `package.json` 的字段声明；用户通过 harness 的 package 命令安装。 |
| 本地安装器（plugin install） | Antigravity（`agy`） | 一个小 `install.sh`，运行 harness 自己的 `agy plugin install`，针对一个暂存目录，里面放着 manifest、skill 和一个生成的 `contextFileName` context 文件（bootstrap）。一切都通过安装机制到达——*不是*通过编辑用户配置（见下）。 |

然后：

- **plugin 安装器可能静默剥离*未声明*的文件——所以把 bootstrap 做成安装器*认可*的文件，绝不编辑用户配置。** `plugin install` 通常只拷贝它认识的组件（skills/agents/commands/mcp/hooks/context），丢弃其他，所以 manifest 未声明的 context 文件在安装里直接消失。修复**不是**放弃并写进用户配置（**规则 2**）——而是把 bootstrap 声明为认可组件。按升级顺序：
  - **交付一个 manifest 声明的 context 文件。** 如果 harness 有 `contextFileName` 风格字段（一个它每会话加载的 extension 声明文件），那是最强、最干净的 bootstrap：声明它，安装器保留它*且*harness 加载它。在安装时从活的 `using-superpowers/SKILL.md` + 工具映射生成（包裹在 `<EXTREMELY_IMPORTANT>` 里），这样已安装的 bootstrap 永不漂移。这正是 `.antigravity-plugin/install.sh` 做的——`agy plugin install` 报告 `✔ context : ANTIGRAVITY.md`，而干净会话读 `using-superpowers` 的 SKILL.md、加载 `brainstorming`、在任何代码前进入 brainstorming 流程。**用标记验证**安装器保留文件且 harness 加载它：一个 porter 曾错误地结论它做不到，因为他们交付文件*没*声明 `contextFileName`、被当作未识别而剥离。
  - **否则倚靠已安装的 `using-superpowers` skill 本身。** 如果 harness 在会话开始时呈现每个已安装 skill 的 name + description，`using-superpowers` 描述（"Use when starting any conversation…"）可以提示模型加载它——安装 skill *就是* bootstrap。更弱（无保证包裹；它携带触发但不携带工具映射——见 Step 5），所以可用时优先选用声明的 context 文件。
  - 如果两者都不行，harness 还无法被干净支持——**明说**并上报，而不是手工编辑用户配置。

- **写安装文档。** 一个 `docs/README.<harness>.md` 和/或 `.<harness>/INSTALL.md`（见 `docs/README.opencode.md` 和 `.opencode/INSTALL.md`），加上顶层 `README.md` 的安装小节。唯一支持的安装动作是**运行 harness 自己的安装命令**（`agy plugin install`、`gemini extensions install`、`/plugin install` 等）。手工拷贝 skill 文件和编辑用户全局/个人配置*都*禁止（规则 2 / PR 规则）。如果 harness 根本没有安装命令——它唯一的接入面是用户拥有的配置文件——那它违反"通过安装机制交付"规则，你应该上报，而不是交付一个编辑用户文件的安装器。
- **注册版本。** 如果你的 harness 引入一个*新*的版本化 manifest，把它的路径和版本字段加到 `.version-bump.json`，这样 `scripts/bump-version.sh` 保持同步（读该文件看当前追踪什么）。未在那注册的新 manifest 会发布过时版本。如果你的 harness 搭载已追踪文件——pi 在仓库根 `package.json` 声明自己，后者已列出——没有新增要做。
- **如果没有现有渠道合适，你在搭建新的。** 四行可能都不匹配你的 harness。如果它需要 Codex 风格的外部 fork 同步，`scripts/sync-to-codex-plugin.sh` 是要克隆的模板（注意它锚定的 include/exclude 列表和它的 PR 自动化）。并且每当你新增一个 harness 专属目录，把它加到*其他* harness 的同步排除（例如 `sync-to-codex-plugin.sh` 的 EXCLUDES 列表），这样你的 dotdir 不漏进它们的分发。

---

## Part 7 — 跨平台 / Windows

仅与 shell-hook 形态相关。`hooks/run-hook.cmd` 是一个 polyglot：一个同时是有效 Windows batch 脚本和 Unix shell 脚本的单一文件。在 Windows 上，`cmd.exe` 运行 batch 部分，它定位 `bash`（先是 Git for Windows，然后是 PATH 上的 `bash`）并运行指定 hook 脚本；如果没找到 bash，它干净退出，这样 harness 仍工作，只是不注入。在 Unix 上，开头的 `:` 让 batch 块变成 no-op，shell 直接运行脚本。

它强制两条你必须遵守的规则：

- **Hook 脚本无扩展名**（`session-start`，不是 `session-start.sh`）。Claude Code 的 Windows 处理会给任何含 `.sh` 的命令前加 `bash`，会双重调用。给你的 hook 脚本起无扩展名名字。
- 别写 hook 脚本的 per-OS 变体。一个无扩展名的 bash 脚本加 polyglot 包装器覆盖三个平台。

`hooks/run-hook.cmd` 本身是权威实现——读它。见 `docs/windows/polyglot-hooks.md` 了解 dispatcher 模式背后的背景和理由。

---

## Part 8 — 提交 PR

- 目标 **`dev`** 分支。一个 PR 一个 harness。
- 填写 PR 模板的 **"New harness support"** 小节并粘贴完整验收测试 transcript（展示 `brainstorming` 自动触发的"Let's make a react todo list"会话）。没有这个证据的 PR 会被关闭。
- Superpowers 是零依赖 plugin。不要加第三方运行时依赖。新增 harness 是贡献者规则允许的唯一例外，即便如此也只保留集成严格必需的——纯类型 import（编译消失）可以；运行时包不行。
- 不要改 skill 内容（Part 1）。如果你发现自己在编辑 `SKILL.md` 让 port 工作，修复属于你的工具映射。

---

## 附录 A — 参考集成（当前）

把它当活索引；拿不准时读文件，不是这张表。

| Harness | 入口 | Bootstrap 机制 | 工具映射 | 测试 | 分发 |
|---|---|---|---|---|---|
| Claude Code | `.claude-plugin/plugin.json` + `hooks/hooks.json` | shell hook → `hooks/session-start`（`hookSpecificOutput.additionalContext`） | 原生 `Skill` 工具；`references/claude-code-tools.md` | `tests/hooks/` | marketplace |
| Codex | `.codex-plugin/plugin.json`（声明空 `hooks`） | 原生 skill 发现（无会话开始 hook） | `references/codex-tools.md` | `tests/codex/`、`tests/codex-plugin-sync/` | fork 同步（`scripts/sync-to-codex-plugin.sh`） |
| Cursor | `.cursor-plugin/plugin.json` + `hooks/hooks-cursor.json` | shell hook → `hooks/session-start`（`additional_context`） | `references/claude-code-tools.md` | `tests/hooks/` | 手写 |
| Copilot CLI | （共享 Claude Code hook 路径；`COPILOT_CLI` env） | shell hook → `hooks/session-start`（`additionalContext`） | `references/copilot-tools.md` | `tests/hooks/` | — |
| Gemini CLI | `gemini-extension.json` + `GEMINI.md` | instructions 文件 `@`-include bootstrap + 映射 | `references/gemini-tools.md` | — | `gemini extensions install` |
| Kimi Code | `.kimi-plugin/plugin.json` | manifest 的 `sessionStart.skill` 加载 `using-superpowers` | manifest 内联 `skillInstructions` | `tests/kimi/` | marketplace 或 `/plugins install` GitHub URL |
| OpenCode | `.opencode/plugins/superpowers.js`（通过根 `package.json` 的 `main` 声明） | 进程内：`config` hook 注册 skill 目录；`experimental.chat.messages.transform` 注入 user 消息 | `superpowers.js` 内联 | `tests/opencode/` | `opencode.json` plugin git URL |
| pi | `.pi/extensions/superpowers.ts` | 进程内：`resources_discover` 注册 skill；`context` 事件注入 user 消息；生命周期标志 + 压缩感知 | `piToolMapping()` 内联 **和** `references/pi-tools.md` | `tests/pi/` | 仓库根 `package.json` 字段 |

## 附录 B — 咬过 porter 的坑

- **opt-in 不是 port。** 如果你的人工伙伴每次会话要做任何事才能用上 Superpowers，验收测试就失败。重读 Part 2。
- **错误 JSON 字段 → 静默失败或双重注入。** 仅 Shape A。确认精确字段/嵌套；Claude Code 读两个字段不去重。
- **hook 配置 schema 因 harness 而异。** Shape A。Cursor 的 `hooks-cursor.json` 与 Claude Code 的毫无相似（`version`、小写 `sessionStart`、相对命令、无 `matcher`/`type`/`async`）。匹配最接近的现有文件。
- **plugin-root env var 因 harness 而异。** Shape A。hook 命令用 `${CLAUDE_PLUGIN_ROOT}`（Claude）或相对路径（Cursor）。用你 harness 导出的；脚本自己重新推导 root。
- **system 消息注入。** Shape B 故意注入*user* 消息（#750、#894）。别"修"成 system 消息。
- **每 step vs 每轮回调。** OpenCode 每 step 触发（每次调用去重守卫）；pi 每轮触发（生命周期标志 + `agent_end` reset）。把一个 harness 的去重策略套到另一个的回调频率上会破坏注入。
- **消息对象形态因 harness 而异。** Shape B。pi 和 OpenCode 用不兼容形态；发现你自己的，别照抄参考的对象字面量。
- **找不存在的 skill 注册 API。** 没有 skill 系统（不只是没有 `Skill` 工具）的 harness 没什么可注册——模型按需读 `SKILL.md`。别假设存在 `skillPaths` 等价物。
- **映射在两处。** 对于进程内 plugin，映射可能既内联又在 `references/` 文件里（pi）。两处都更新。
- **"永远不要读 skill 文件"那行。** 它意思是"不要绕过你平台的 skill 加载机制"，不是"永远不用 file-read"。在无 skill 工具的 harness 上那个机制*就是*读 `SKILL.md`——在映射里明说（Part 5）。
- **Windows 上的 `.sh`。** 保持 hook 脚本无扩展名（Part 7）。
- **未注册版本。** 未加到 `.version-bump.json` 的新 manifest 发布过时版本（Part 6）。
- **为适配 harness 而编辑 skill。** 绝不。修复放在工具映射里。
