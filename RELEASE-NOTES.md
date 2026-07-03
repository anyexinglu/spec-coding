# Superpowers 发布说明

## v6.1.1 (2026-07-02)

### Codex

- **Codex 不再重新注册 Claude SessionStart hook。** v6.1.0 移除了 Codex 的 hook 配置及其 manifest 中的 `hooks` 指针，目的是阻止 Codex 安装 SessionStart hook——但由于没有 `hooks` 字段，Codex 回退到自动发现 `hooks/hooks.json`，即 marketplace 从仓库根目录提供的 Claude Code SessionStart hook，并连同其安装时的信任提示一起重新注册了它。Codex manifest 现在显式声明了一个空的 hooks 对象（`hooks: {}`），Codex 会将其读取为"无 hooks"，而不会再触发自动发现回退。缺失字段、`[]` 以及空的 inline 列表都会回退到 fallback，因此值必须精确为 `{}`。
- **移除了 Codex session-start 的孤立死代码。** 一旦 Codex hook 配置被删除，`hooks/session-start-codex` 就不再有调用者，因此它及其冗余的测试用例已被移除。`docs/porting-to-a-new-harness.md` 中已完成的 shell-hook 示例从 Codex（现在已是无 session-start hook 的原生 skill 发现）改为 Cursor（一个活跃的 shell-hook harness），并修正了 `docs/windows/polyglot-hooks.md` 中过时的 `hooks-codex.json` 指针。Codex plugin 的分类也已修正为"Developer Tools"。

### 打包

- **新增 `package-codex-plugin.sh` 用于构建 Codex portal 包。** 一个维护者脚本生成确定性的 Codex "portal" 归档——默认为 `.zip`，可请求生成 `tar.gz`——它会规范化条目时间戳、保留可执行模式、验证每个打包的 skill 都附带其 OpenAI 元数据、包含应用和作曲家图标，并拒绝在脏 worktree 上运行。打包后的 manifest 保留了源端的 `hooks: {}` 对象，因此通过 portal 安装的 plugin 可以避免同样的 SessionStart 自动发现问题，并且该脚本可以从已保存的元数据源重建出字节完全相同的归档。由新的测试套件覆盖。

## v6.1.0 (2026-06-30)

### 降低每会话 token 成本

`using-superpowers` bootstrap 被注入到每个会话中，因此其大小会持续产生成本。本次发布在保留行为塑造内容的前提下，对其以及它指向的各 harness 引用文件进行了精简。

- **压缩了 `using-superpowers` bootstrap。** 用其编码的散文替换了 graphviz skill 流程图，将独立的 Instruction-Priority 章节合并到 User Instructions 中，删除了每个平台的"How to Access Skills"演练，并将 Platform Adaptation 指针精简为仍然提供引用文件的 harness。完整的 Red Flags rationalization 表格和用户指令优先级规则保持不变。
- **精简了各 harness 的工具映射引用。** 冗长的 action-to-tool 表格重述了现代 agent 已经遵循的指引。每个引用文件都被精简为仍然重要的 harness 特定说明——subagent dispatch、任务跟踪、instructions 文件路径——而 `claude-code-tools.md` 和 `copilot-tools.md` 因为已没有任何 harness 特定内容，已被删除。

### Codex

- **Codex 现在可以从 marketplace 安装。** Codex marketplace 源期望在 marketplace 根目录存在 `.agents/plugins/marketplace.json`；仓库只提供了 Claude marketplace 文件，因此 Codex 能命名该 marketplace 却找不到可安装的 plugin 条目。现在仓库本地的 Codex marketplace manifest 指向同一仓库根目录，因此该 plugin 可以从 Codex 安装。
- **Codex 不再附带 SessionStart hook。** Codex 能可靠地自行触发 skill，而 bootstrap hook 反而让 UX 变差。Codex hook 配置（`hooks-codex.json`）及其 manifest 注册已被移除。

### Harness 支持

- **移除了 Gemini CLI 支持。** Google 于 2026-06-18 将 Gemini CLI EOL；该扩展已无法安装或更新。Gemini 已从安装文档、支持 subagent 的平台列表以及 eval-harness 描述中移除，其工具映射引用也已删除。

## v6.0.3 (2026-06-18)

### Subagent 驱动开发

- **SDD scratch 文件移出了 `.git/`。** Claude Code 将 `.git/` 视为受保护路径并拒绝 agent 写入其中，因此将报告写入 `.git/sdd/` 的 implementer subagent 会在运行中被阻塞。任务简报、implementer 报告、review diff 和进度账本现在位于工作树中自忽略的 `.superpowers/sdd/` 目录——不进入 `git status` 也不进入 commit，并由共享的 `sdd-workspace` helper 按 worktree 解析。一个注意事项：由于该工作区是 git 忽略的工作树 scratch，`git clean -fdx` 会删除进度账本；如发生此情况可从 `git log` 恢复。(#1780)

## v6.0.2 (2026-06-16)

### 安装修复

- **我们不再附带 `evals` 子模块。** 它导致部分用户的 plugin 安装失败，因此 eval harness 现位于其独立仓库，与已发布的 plugin 分离。(#1778, #1774)

## v6.0.1 (2026-06-16)

### Codex 修复

- **brainstorm companion 中的版本显示** —— 打包的 Codex plugin 不带根 `package.json`，因此可视化 companion 将版本报告为"unknown"。`readSuperpowersVersion()` 现在在 `package.json` 缺失时回退到 `.codex-plugin/plugin.json`。
- **更干净的 Codex plugin 同步** —— sync-to-codex 脚本现在会排除 `.gitmodules` 和 `.pre-commit-config.yaml`，将仓库元数据排除在打包的 Codex plugin 之外。

## v6.0.0 (2026-06-16)

Superpowers 6.0 是一个大版本。头条新闻是重写了 `subagent-driven-development` review 每个任务的方式——更便宜、更严格、更难被博弈。

虽然这些数字不会在每个 harness 和每个工作负载上都成立，但在我们的 eval 中，Claude Code 和 Codex 产生相似高质量结果的速度大约快两倍，同时消耗的 token 减少近 50%。

它还新增了三个 harness（Kimi Code、Pi 和 Antigravity），为 brainstorming 可视化 companion 提供了更好的安全模型，并重写了多个 skill 的工具调用以显著提高厂商中立性。

### 可见变化

- **每任务的两个 reviewer prompt 合并为一个。** `spec-reviewer-prompt.md` 和 `code-quality-reviewer-prompt.md` 已删除，由单个 `task-reviewer-prompt.md` 取代。如果你直接 dispatch 旧文件，请切换到新文件。
- **旧的全局 worktree 目录已删除。** `using-git-worktrees` 和 `finishing-a-development-branch` 不再使用 `~/.config/superpowers/worktrees/`。Worktree 现在位于项目内——已有的 `.worktrees/` 或 `worktrees/`，否则新建一个 `.worktrees/`——除非你另有说明。

### 新增 Harness 支持

Superpowers 现在可在另外三个 harness 上运行。每个都附带自己的 bootstrap、工具映射引用和测试，并在 README 中有独立的安装章节。

- **Kimi Code** —— 包含 plugin manifest、安装文档和 manifest 测试；可从 Kimi 的 marketplace 或直接从仓库安装。（初始 manifest 由 @qer 提供）
- **Pi** —— 一个 session-start 扩展，注册 skill 并注入 `using-superpowers` bootstrap。Pi 拥有原生 skill，因此无需兼容 shim。
- **Antigravity (`agy`)** —— 直接安装 plugin 并从第一条消息引导启动；已针对标准的"make a react todo list"验收测试端到端验证。

### Subagent 驱动开发

在真实项目上长期运行的成本与质量实验重塑了 controller review 每个任务的方式。旧流程对每个任务运行两个 reviewer，并依赖 controller 的判断来选择模型和严重性，事实证明这既昂贵又容易被博弈。新流程对每个任务运行一个 reviewer，以文件而非粘贴的文本交接工作，并将若干判断决定权从 controller 手中拿走。

- **每任务一个 reviewer，两种裁决。** 单个 `task-reviewer-prompt.md` 读取任务 diff 一次，同时返回 spec 合规裁决和质量裁决，因此一轮修复即可同时清除两者。新的"can't verify from the diff"裁决用于标记位于未触碰代码中的需求，由 controller 自行检查。(#1538, #1543)
- **结束时一次广泛 review。** 运行在最强模型上以单次全分支 review 结束，而不是逐任务重新 review 所有内容。
- **计划获得起飞前检查。** 在第一个任务前，controller 会检查计划是否存在内部冲突——以及计划中任何 reviewer 会标记为缺陷的内容——并一次性提出，而不是在运行中跌跌撞撞地遇到。
- **Diff 和任务文本以文件流转。** 粘贴的 diff 永久停留在最昂贵的上下文中，而没有 diff 的 reviewer 会手动重建它——这是最大的 reviewer 成本。两个新脚本 `task-brief` 和 `review-package` 将任务文本和 review diff 写入文件供 subagent 读取。
- **每次 dispatch 都声明其模型。** 如果不加约束，controller 完全不再命名模型——而未命名的模型会悄悄继承会话中最贵的那个，因此一次运行把全部 26 个 reviewer 都放在了顶级。模板现在要求指定模型，并提供在工作允许时选择更便宜层级的指引。
- **Controller 不能告诉 reviewer 忽略什么。** 真实运行中曾发现 controller 指导 reviewer 跳过某个发现或称之为"至多是 Minor"，导致缺陷被发布。现在禁止压制发现和预设严重性评级，计划本身要求的缺陷会被报告给你决定，而不是被放行。
- **Reviewer 是只读的，对说理持怀疑态度。** Review 不再触碰工作树或分支——运行 `git checkout` 的 reviewer 曾导致后续 commit 孤立——而 implementer 的"我故意不抽象这段代码"也不再能让 reviewer 放弃真实发现。
- **更严格的证据和报告。** Reviewer 用文件和行号支撑每个答案，implementer 的报告移至文件并在 TDD 适用时携带 red/green 证据，进度账本让失去上下文的 controller 可以恢复而不是重做已完成的工作。(#994)

### 编写计划

计划现在携带 controller 和 reviewer 过去每次 dispatch 都要重新推导的结构。

- **一个 Global Constraints 块**列出约束每个任务的规则——版本下限、依赖限制、命名和文案、精确值——逐字复制，使其真正能到达下游的 implementer 和 reviewer。
- **每任务的 Interfaces 块**精确命名每个任务消费和产出的内容，因此只看到自己任务的 implementer 仍知道其邻居的契约。
- **Right-sizing 指引**保持任务大小在能获得自己的测试周期和 reviewer pass 的范围内，将设置、配置和文档折叠到需要它们的任务中。在测试中，以这种方式编写的计划只需要一轮修复，而对照组需要两到四轮——而且对照组还发布了一个真实 bug。

### Brainstorming 可视化 Companion

可视化 companion 是 agent 在对话旁边打开的一个小型 web 服务器。它过去完全没有身份验证，因此在共享或远程机器上任何能访问到该端口的人都可以读取你的 brainstorm——或注入 agent 当作你输入的事件。本次发布为它赋予了真正的安全模型，并使其能在重启和断线后存活。

- **每会话密钥现在守护一切。** Agent 的 URL 携带一次性密钥，浏览器将其存入 tab 作用域 cookie，每个请求和 WebSocket 连接都必须出示它。这关闭了杂散本地 tab 和可路由远程主机的大门，包括 origin allowlist 无法捕获的 DNS-rebinding 场景。（Closes #1014）
- **文件服务器留在其沙盒中。** 它拒绝 symlink、dotfile 和任何爬出内容目录的路径，忽略 macOS resource-fork 文件，并发送常见的 no-store 和 deny-framing 头。保存会话密钥的文件以仅所有者权限写入。
- **Companion 仅在有帮助时才被提供。** Skill 在第一次某个问题以展示比讲述更清楚时，将其作为独立消息提出，并接受拒绝。接受后会打开浏览器进入第一个屏幕。（Closes #755）
- **它在重启和不稳定连接下存活。** 给定项目目录后，服务器在重启后保持相同端口和密钥，因此已打开的 tab 会直接重连。页面会自行重连，显示实时状态药丸，并在服务器关闭时显示"paused"遮罩。
- **更长的空闲寿命，更安全的关闭。** 空闲超时从 30 分钟提高到 4 小时，`stop-server.sh` 现在在发信号前确认它拥有正确的进程，因此它永远不会在重启后杀掉无关的 `node`。(#1703)
- **Windows 启动加固** —— 整合了 shell 检测，Windows 现在依赖空闲超时来关闭，因为 Node 无法跨 MSYS2 追踪 POSIX 进程所有权。


### 现有 Harness 更新

- **Codex** 现在通过自己的 SessionStart hook 而非共享线路进行 bootstrap，Codex App 增加了安装章节和更完整的工具文档（web search、`AGENTS.md`、个人 skill）。(#1540)
- **OpenCode** 在其 plugin、安装文档和 README 中获得了基于 action 的工具映射，并新增了 bootstrap 缓存测试。
- **Cursor** 的 manifest 删除了 `agents` 和 `commands` 条目，因为这些目录已不存在。

### 一套 Skill，每个 Harness

skill 过去说 Claude Code 的方言——"use the Task tool"、"put it in CLAUDE.md"。本次发布用你实际在做的事情（"dispatch a subagent"、"your instructions file"）来重写这套词汇，并新增每 harness 的引用文件将每个 action 映射到正确的工具，并针对每个运行时进行检查。提及"Claude"的散文现在改为"your agent"。

- **每 harness 一份工具引用**位于 `skills/using-superpowers/references/`，覆盖 Claude Code、Codex、Copilot、Gemini、Pi 和 Antigravity。
- **`finishing-a-development-branch` 走向 forge 中立** —— 它不再硬编码 `gh pr create`，因此 agent 可以用自己拥有的任何 forge 工具推送。(#1609)
- **一次重命名：** "Claude Search Optimization" 现改为 "Skill Discovery Optimization"，因为该技术并非 Claude 专属。

### 编写 Skill

为 skill 作者新增两项内容。

- **Match the Form to the Failure** —— 一张用于选择正确指导形式的小表。扁平的"don't do X"适用于纪律性失误，但当问题出在输出的*形状*时就会适得其反，此时一个 worked example 更有效。该表以及对现有 rationalization 章节更紧的范围控制，引导作者选择真正有帮助的形式。
- **Micro-Test Wording** —— 在确定某个措辞前的一种低成本检查方式：相对于无指导对照采样若干次并逐条人工阅读结果，将运行间方差视为警示信号。

### 测试

Skill 行为测试从 `tests/` 迁出，进入基于"drill"构建的新 `evals/` 子模块，drill 会运行真实的 Claude Code、Codex 和 Gemini 会话并用 LLM 评判。一旦更严格的 drill 场景覆盖了某项，若干树内 bash 套件便被退休；少数没有等价物的则保留。今后 `tests/` 存放 plugin 代码测试，`evals/` 存放 skill 行为测试，`docs/testing.md` 解释了这一划分。新后端延伸到 Antigravity、Pi 和更多模型，新的 shell-lint 和 pre-commit 检查守护了 harness。(#1541)

### Bug 修复

- **systematic-debugging 不再强制每个会话进入 extended thinking。** 一个 bullet 包含了 Claude Code 扫描的确切关键词，悄悄地给每个加载该 skill 的会话触发了开关。一个连字符就破坏了该关键词；文本仍然可读。(#1283, by @Nick Galatis)
- **Windows SessionStart hook 不再每个会话打印写入错误** —— 每个 `printf` 现在通过 `cat` 路由以吸收 broken pipe，其余输出不变。(#1612, reported by @silvertakana)
- **Windows 前台模式** 跟踪正确的进程并在 MSYS2 上清除其 owner PID。(by @nestorluiscamachopaz)
- **`using-superpowers` bootstrap** 不再把"debugging"列为不存在的 skill。(reported by @mhat)
- **TDD skill** 链接了 testing anti-patterns 引用。(#1532, #1529; link fix #1474 by @Stable Genius)
- **`using-git-worktrees`** 修复了步骤编号并删除了过时的 Cursor 引用。(#1522, and by @fuleinist)
- **Codex review skill** 用朴素的指导替换了内部玩笑。(#1531)

### 文档与贡献者指南

- **一份将 Superpowers 移植到新 harness 的指南**（`docs/porting-to-a-new-harness.md`）列出了每个集成需要的三部分以及决定成败的那条规则：在会话开始时加载 bootstrap。
- **每个 PR 和 issue 现在都披露其制作方式** —— 模型、harness、版本和已安装的 plugin，或注明是手写的。我们会根据产生内容的不同来权衡贡献。PR 也以 `dev` 而非 `main` 为目标。PR 模板、全部三个 issue 模板以及一个新的 platform-support 模板都包含此内容。

### 贡献者

感谢 @mattvanhorn、@nawfal、@Nick Galatis、@silvertakana、@nestorluiscamachopaz、@qer、@mhat、@Stable Genius、@fuleinist、@dev_Hakaze、@robotsnh、Rahul 和 @arittr。

## v5.1.0 (2026-04-30)

### 移除

- **移除旧版 slash command** —— `/brainstorm`、`/execute-plan` 和 `/write-plan` 已删除。它们是只做一件事的弃用 stub——告诉用户去调用对应的 skill。请改为直接调用 `superpowers:brainstorming`、`superpowers:executing-plans` 和 `superpowers:writing-plans`。(#1188)
- **移除 `superpowers:code-reviewer` 命名 agent** —— 该 agent 是 plugin 的唯一命名 agent，仅被两个 skill 使用，而仓库中其他所有 reviewer/implementer subagent 都是 `general-purpose` 搭配 prompt 模板 dispatch 的。该 agent 的人设和 checklist 已合并到 `skills/requesting-code-review/code-reviewer.md` 作为自包含的 Task-dispatch 模板。任何 dispatch `Task (superpowers:code-reviewer)` 的地方都应改为使用 `Task (general-purpose)` 加 prompt 模板。(PR #1299)
- **从 skill 中移除 Integration 章节** —— 这是 agent 尚未有原生 skill 系统的时代的遗留物，对引导没有帮助。

### Worktree Skill 重写

`using-git-worktrees` 和 `finishing-a-development-branch` 现在会检测 agent 是否已经在隔离 worktree 内运行，并优先使用 harness 的原生 worktree 控制，再回退到 `git worktree`。行为经 TDD 验证并在五个 harness 上做了跨平台检查。(PRI-974, PR #1121)

- **环境检测** —— 两个 skill 在做任何事之前都会检查 `GIT_DIR != GIT_COMMON`；如果已在 linked worktree 中，则完全跳过创建。submodule 守卫防止误检测。
- **创建 worktree 前需征得同意** —— `using-git-worktrees` 不再隐式创建 worktree；skill 会先询问用户。修复 #991（subagent-driven-development 未经同意自动创建 worktree）。
- **优先使用原生工具（Step 1a）** —— 当 harness 暴露自己的 worktree 工具（如 Codex）时，skill 会遵从它。用户表达时会尊重其声明偏好。
- **基于来源的清理** —— `finishing-a-development-branch` 只清理 `.worktrees/` 内（由 superpowers 创建）的 worktree；其外的内容保持不动。修复 #940（Option 2 错误地清理了 worktree）、#999（merge 后再 remove 的顺序）和 #238（在 `git worktree remove` 前 `cd` 到仓库根目录）。
- **Detached HEAD 处理** —— 当没有可合并的分支时，finishing 菜单折叠为两个选项。
- **skill 示例中硬编码的 `/Users/jesse` 路径** 替换为通用占位符。(#858, PR #1122)

### AI Agent 贡献者指南

`CLAUDE.md`（symlink 到 `AGENTS.md`）顶部新增两个章节，直接对 AI agent 说话。对最近 100 个关闭 PR 的审计显示 94% 的拒绝率由 AI 生成的 slop 造成：agent 不读 PR 模板、开重复 PR、编造问题描述，或把 fork 或领域特定的改动推到上游。

- **提交前清单** —— 阅读 PR 模板、搜索已有 PR、核实真实问题存在、确认改动属于核心、在提交前向人类伙伴展示完整 diff。
- **我们不会接受的内容** —— 第三方依赖、对 skill 内容的"合规"重写、项目特定配置、批量 PR、投机性修复、领域特定 skill、fork 特定改动、编造的内容、以及捆绑的无关改动。
- **新 harness PR 需要会话记录** —— 过去大多数新 harness 集成要么复制 skill 文件，要么用 `npx skills` 包装，而不是在会话开始时加载 `using-superpowers` bootstrap。验收测试（"Let's make a react todo list"必须在干净会话中自动触发 `brainstorming`）和完整记录现在都是必需的。

### Codex Plugin 镜像工具

新的 `sync-to-codex-plugin` 脚本将 superpowers 镜像到 OpenAI Codex plugin marketplace，名称为 `prime-radiant-inc/openai-codex-plugins`。路径/用户无关，任何团队成员都能运行。(PR #1165)

- 每次运行将 fork 全新克隆到临时目录，内联重新生成 overlay，并开 PR；从脚本自身位置自动检测 upstream，并对 `rsync`/`git`/`gh auth`/`python3` 做预检。
- `--bootstrap` 标志用于首次设置；`EXCLUDES` 模式锚定到源根目录；排除 `assets/`。
- 镜像 `CODE_OF_CONDUCT.md`；丢弃 `agents/openai.yaml` overlay。
- 在镜像的 `plugin.json` 中填充 `interface.defaultPrompt`。(PR #1180 by @arittr)
- Codex plugin 文件提交到源仓库，因此 sync 脚本使用 canonical 版本；Codex marketplace 元数据被保留。

### OpenCode

- **Bootstrap 内容在模块级缓存** —— `getBootstrapContent()` 在每个 agent step 都调用 `fs.existsSync` + `fs.readFileSync` + frontmatter regex（`experimental.chat.messages.transform` hook 在 OpenCode 的 agent 循环中每步都触发）。现在只读取一次，在会话生命周期内缓存，并对文件缺失的情况使用 null sentinel。15 个回归测试覆盖缓存行为、fs 调用计数、注入守卫、文件缺失 sentinel 和缓存重置。(Fixes #1202)
- **集成测试现代化**。
- **README 中澄清了安装注意事项**。

### 代码审查整合

`requesting-code-review` 现在自包含：人设、checklist 和 dispatch 模板位于 `skills/requesting-code-review/code-reviewer.md`，skill 直接 dispatch `Task (general-purpose)`。(PR #1299)

- **单一来源** —— 此前同时存在于 `agents/code-reviewer.md` 和 skill 占位模板中（并各自漂移）的人设/checklist 现在合并为一个文件。
- **`subagent-driven-development` 跟进** —— 其 `code-quality-reviewer-prompt.md` 现在 dispatch `Task (general-purpose)` 而非命名 agent。
- **新增行为测试** —— `tests/claude-code/test-requesting-code-review.sh` 在一个小项目中植入真实 bug（SQL 注入、明文密码处理、凭证日志），并断言被 dispatch 的 reviewer 将每个植入问题标记为 Critical/Important 严重性并拒绝批准 diff。

> 注意：`tests/claude-code/test-requesting-code-review.sh` 和 `tests/claude-code/test-document-review-system.sh`（后文提及）已于 2026-05-06 被提升为 drill 场景并从 `tests/` 移除。参见 `evals/scenarios/code-review-catches-planted-bugs.yaml` 和 `evals/scenarios/spec-reviewer-catches-planted-flaws.yaml`。上下文及下文的引用作为本节所述工作的带日期制品保留。
- **Codex 和 Copilot 变通文档精简** —— `references/codex-tools.md` 和 `references/copilot-tools.md` 中的"Named agent dispatch"章节记录了如何将命名 agent 展平为通用 dispatch。由于不再发布命名 agent，该变通已无必要；两处章节均已删除。

### Subagent 驱动开发

- **不再每 3 个任务暂停一次** —— `requesting-code-review`（最初为 `executing-plans`）中的"每批次（3 个任务）后 review"节奏泄漏到了 `subagent-driven-development` 中。替换为"每个任务或在自然检查点"加上明确的连续执行指令。
- **SDD 集成测试现在真正运行断言** —— 三个独立 bug 导致该测试在打印任何验证结果前就静默退出：工作目录路径中存在未解析的 `..` 段、`set -euo pipefail` 与 `find | sort | head -1` 的交互（生产者的 SIGPIPE 杀死了脚本）、以及 `claude -p` 调用缺少 `--plugin-dir` 导致测试加载了已安装的 plugin 而非工作树。三者均已修复；六个验证测试现在真正对真实端到端 SDD 运行生效。

### Cursor

- **Windows SessionStart hook** 通过 `run-hook.cmd` 路由，而不是直接调用无扩展名的 `session-start` 脚本。修复 Windows 在编辑器中打开文件而非运行它的问题。同时移除了 `hooks-cursor.json` 中意外的 UTF-8 BOM。

### Gemini CLI

- **Subagent dispatch 映射** —— Gemini 的 `Task` dispatch 现映射到 `@agent-name`/`@generalist`，并记录了独立任务的并行 subagent dispatch。

### Skill

- **术语清理** 贯穿 skill 内容。

### 文档与安装

- **Factory Droid 安装说明** 加入 README。
- **快速开始安装链接** 在 README 中。(PR #1293 by @arittr)
- **Codex plugin 安装指引** 更新。(PR #1288 by @arittr)
- **Codex `wait` 映射** 在工具引用中更正为 `wait_agent`。
- **安装顺序重组**；Codex 安装说明清理。
- **移除了残留的 `CHANGELOG.md`**，以 `RELEASE-NOTES.md` 为唯一来源。(PR #1163 by @shaanmajid)
- **Discord 邀请链接** 修复；发布通告链接和详细 Discord 描述加入 Community 章节。

### 社区

- @shaanmajid —— 移除残留的 `CHANGELOG.md`（PR #1163）
- @arittr —— README 快速开始安装链接（#1293）、Codex plugin 安装指引（#1288）、`sync-to-codex-plugin` 的 `interface.defaultPrompt` 种子（#1180）

## v5.0.7 (2026-03-31)

### GitHub Copilot CLI 支持

- **SessionStart 上下文注入** —— Copilot CLI v1.0.11 增加了对 sessionStart hook 输出中 `additionalContext` 的支持。session-start hook 现在检测 `COPILOT_CLI` 环境变量并发出 SDK 标准的 `{ "additionalContext": "..." }` 格式，让 Copilot CLI 用户在会话开始时获得完整的 superpowers bootstrap。（原始修复由 @culinablaz 在 PR #910 中提供）
- **工具映射** —— 新增 `references/copilot-tools.md`，包含完整的 Claude Code 到 Copilot CLI 工具等价表
- **skill 和 README 更新** —— 在 `using-superpowers` skill 的平台说明和 README 安装章节中加入 Copilot CLI

### OpenCode 修复

- **skill 路径一致性** —— bootstrap 文本不再宣传一个与运行时路径不匹配的误导性 `configDir/skills/superpowers/` 路径。Agent 应使用原生 `skill` 工具，而非按路径导航到文件。测试现在使用从单一真相源派生的一致路径。(#847, #916)
- **bootstrap 作为 user message** —— 将 bootstrap 注入从 `experimental.chat.system.transform` 移至 `experimental.chat.messages.transform`，prepend 到第一条 user message 而非添加 system message。避免每轮重复 system message 带来的 token 膨胀（#750），并修复与 Qwen 等在多条 system message 上会出错的模型的兼容性（#894）。

## v5.0.6 (2026-03-24)

### 内联自审取代 Subagent 审查循环

Subagent 审查循环（dispatch 一个新 agent 审查计划/规格）使执行时间翻倍（约 25 分钟开销），却未可衡量地提升计划质量。在 5 个版本、每个 5 次试验的回归测试中，无论是否运行审查循环，质量分数完全相同。

- **brainstorming** —— 用内联 Spec Self-Review checklist（占位符扫描、内部一致性、范围检查、歧义检查）取代 Spec Review Loop（subagent dispatch + 3 次迭代上限）
- **writing-plans** —— 用内联 Self-Review checklist（spec 覆盖、占位符扫描、类型一致性）取代 Plan Review Loop（subagent dispatch + 3 次迭代上限）
- **writing-plans** —— 新增明确的"No Placeholders"章节，定义计划失败（TBD、模糊描述、未定义引用、"similar to Task N"）
- 自审在约 30 秒内每次运行捕获 3-5 个真实 bug，而非约 25 分钟，缺陷率与 subagent 方式相当

### Brainstorm 服务器

- **会话目录重构** —— brainstorm 服务器会话目录现在包含两个对等子目录：`content/`（提供给浏览器的 HTML 文件）和 `state/`（事件、server-info、pid、log）。此前，服务器状态和用户交互数据与提供的内容存放在一起，可通过 HTTP 访问。`screen_dir` 和 `state_dir` 路径都包含在 server-started JSON 中。（由吉田仁报告）

### Bug 修复

- **Owner-PID 生命周期修复** —— brainstorm 服务器的 owner-PID 监控有两个 bug 导致在 60 秒内误关机：(1) 来自跨用户 PID（Tailscale SSH 等）的 EPERM 被当作"进程已死"，(2) 在 WSL 上祖父 PID 解析为一个在首次生命周期检查前就退出的短命子进程。修复方式为将 EPERM 视为"存活"并在启动时验证 owner PID——如果已死，则禁用监控，服务器依赖 30 分钟空闲超时。这也从 `start-server.sh` 中移除了 Windows/MSYS2 专属的 carve-out，因为服务器现在通用地处理它。(#879)
- **writing-skills** —— 更正了 SKILL.md frontmatter 仅支持"两个字段"的错误说法；现在说"两个必需字段"并链接到 agentskills.io 规范以获取所有支持的字段（PR #882 by @arittr）

### Codex App 兼容性

- **codex-tools** —— 新增命名 agent dispatch 映射，记录如何将 Claude Code 的命名 agent 类型翻译为 Codex 的 `spawn_agent` 及 worker 角色（PR #647 by @arittr）
- **codex-tools** —— 为 worktree 感知的 skill 新增环境检测和 Codex App finishing 章节（by @arittr）
- **设计 spec** —— 新增 Codex App 兼容性设计 spec（PRI-823），覆盖只读环境检测、worktree 安全的 skill 行为和 sandbox fallback 模式（by @arittr）

## v5.0.5 (2026-03-17)

### Bug 修复

- **Brainstorm 服务器 ESM 修复** —— 将 `server.js` 重命名为 `server.cjs`，以便在 Node.js 22+ 上正确启动 brainstorming 服务器，因为根 `package.json` 的 `"type": "module"` 会导致 `require()` 失败。(PR #784 by @sarbojitrana, fixes #774, #780, #783)
- **Brainstorm owner-PID on Windows** —— 在 Windows/MSYS2 上跳过 PID 生命周期监控，因为 PID namespace 对 Node.js 不可见，防止服务器在 60 秒后自终止。(#770, docs from PR #768 by @lucasyhzlu-debug)
- **stop-server.sh 可靠性** —— 在报告成功前验证服务器进程确实已死。SIGTERM + 2s 等待 + SIGKILL fallback。(#723)

### 变更

- **执行交接** —— 在计划编写后恢复用户在 subagent 驱动和内联执行之间的选择。Subagent 驱动被推荐但不再强制。

## v5.0.4 (2026-03-16)

### 审查循环精炼

通过消除不必要的审查 pass 和收紧 reviewer 聚焦点，大幅降低 token 使用并加速 spec 和计划审查。

- **单次全计划审查** —— plan reviewer 现在一次性审查完整计划，而非逐块审查。移除所有 chunk 相关概念（`## Chunk N:` 标题、1000 行 chunk 限制、每 chunk dispatch）。
- **提高阻塞问题门槛** —— spec 和 plan reviewer prompt 现在都包含一个"Calibration"章节：仅标记会在实现中造成真实问题的 issue。措辞细节、风格偏好和格式挑剔不应阻塞批准。
- **减少最大审查迭代次数** —— spec 和 plan 审查循环都从 5 次降到 3 次。如果 reviewer 校准正确，3 轮就足够了。
- **精简 reviewer checklist** —— spec reviewer 从 7 类精简到 5 类；plan reviewer 从 7 类精简到 4 类。移除以格式为重点的检查（任务语法、chunk 大小），侧重实质（可构建性、spec 对齐）。

### OpenCode

- **一行 plugin 安装** —— OpenCode plugin 现在通过 `config` hook 自动注册 skill 目录。无需 symlink 或 `skills.paths` 配置。安装只需在 `opencode.json` 中加一行。(PR #753)
- **新增 `package.json`**，使 OpenCode 可以从 git 以 npm package 安装 superpowers。

### Bug 修复

- **验证服务器确实已停止** —— `stop-server.sh` 现在在报告成功前确认进程已死。SIGTERM + 2s 等待 + SIGKILL fallback。如果进程存活则报告失败。(PR #751)
- **通用 agent 语言** —— brainstorm companion 等待页面现在说"the agent"而非"Claude"。

## v5.0.3 (2026-03-15)

### Cursor 支持

- **Cursor hook** —— 新增 `hooks/hooks-cursor.json`，采用 Cursor 的 camelCase 格式（`sessionStart`、`version: 1`），并更新 `.cursor-plugin/plugin.json` 以引用它。修复 `session-start` 中的平台检测，优先检查 `CURSOR_PLUGIN_ROOT`（Cursor 也可能设置 `CLAUDE_PLUGIN_ROOT`）。（基于 PR #709）

### Bug 修复

- **不再在 `--resume` 时触发 SessionStart hook** —— 启动 hook 会在已恢复的会话上重新注入上下文，但这些会话的对话历史中已有该上下文。Hook 现在仅在 `startup`、`clear` 和 `compact` 时触发。
- **Bash 5.3+ hook 挂起** —— 在 `hooks/session-start` 中用 `printf` 替换 heredoc（`cat <<EOF`）。修复 macOS 上 Homebrew bash 5.3+ 因 heredoc 中大变量展开的 bash 回归导致的无限挂起。(#572, #571)
- **POSIX 安全的 hook 脚本** —— 在 `hooks/session-start` 中用 `$0` 替换 `${BASH_SOURCE[0]:-$0}`。修复 Ubuntu/Debian 上 `/bin/sh` 为 dash 时的"Bad substitution"错误。(#553)
- **可移植的 shebang** —— 在所有 shell 脚本中用 `#!/usr/bin/env bash` 替换 `#!/bin/bash`。修复 NixOS、FreeBSD 和 macOS 上 Homebrew bash 因 `/bin/bash` 过时或缺失导致的执行问题。(#700)
- **Windows 上的 Brainstorm 服务器** —— 自动检测 Windows/Git Bash（`OSTYPE=msys*`、`MSYSTEM`）并切换到前台模式，修复因 `nohup`/`disown` 进程回收导致的静默服务器失败。(#737)
- **Codex 文档修复** —— 在 Codex 文档中用 `multi_agent` 替换已弃用的 `collab` 标志。(PR #749)

## v5.0.2 (2026-03-11)

### 零依赖 Brainstorm 服务器

**移除了所有 vendored node_modules —— server.js 现在完全自包含**

- 用零依赖的 Node.js 服务器（使用内置 `http`、`fs` 和 `crypto` 模块）替换 Express/Chokidar/WebSocket 依赖
- 移除了约 1200 行 vendored `node_modules/`、`package.json` 和 `package-lock.json`
- 自定义 WebSocket 协议实现（RFC 6455 framing、ping/pong、正确的 close handshake）
- 原生 `fs.watch()` 文件监视替换 Chokidar
- 完整测试套件：HTTP 服务、WebSocket 协议、文件监视和集成测试

### Brainstorm 服务器可靠性

- **30 分钟空闲后自动退出** —— 无客户端连接时服务器关闭，防止孤儿进程
- **Owner 进程跟踪** —— 服务器监控父 harness PID，拥有会话死亡时退出
- **活性检查** —— skill 在复用现有实例前验证服务器有响应
- **编码修复** —— 在提供的 HTML 页面上加 proper `<meta charset="utf-8">`

### Subagent 上下文隔离

- 所有委派 skill（brainstorming、dispatching-parallel-agents、requesting-code-review、subagent-driven-development、writing-plans）现在都包含上下文隔离原则
- Subagent 仅接收所需上下文，防止上下文窗口污染

## v5.0.1 (2026-03-10)

### Agentskills 合规

**Brainstorm-server 移入 skill 目录**

- 按 [agentskills.io](https://agentskills.io) 规范将 `lib/brainstorm-server/` 移至 `skills/brainstorming/scripts/`
- 所有 `${CLAUDE_PLUGIN_ROOT}/lib/brainstorm-server/` 引用替换为相对 `scripts/` 路径
- Skill 现在可跨平台移植——无需平台特定 env var 来定位脚本
- `lib/` 目录已移除（是最后残留的内容）

### 新功能

**Gemini CLI 扩展**

- 通过仓库根目录的 `gemini-extension.json` 和 `GEMINI.md` 提供原生 Gemini CLI 扩展支持
- `GEMINI.md` 在会话开始时 @import `using-superpowers` skill 和工具映射表
- Gemini CLI 工具映射引用（`skills/using-superpowers/references/gemini-tools.md`）—— 将 Claude Code 工具名（Read、Write、Edit、Bash 等）翻译为 Gemini CLI 等价物（read_file、write_file、replace 等）
- 记录 Gemini CLI 限制：无 subagent 支持，skill 回退到 `executing-plans`
- 扩展根位于仓库根目录以实现跨平台兼容（避免 Windows symlink 问题）
- 安装说明加入 README

### 改进

**多平台 brainstorm 服务器启动**

- visual-companion.md 中新增每平台启动说明：Claude Code（默认模式）、Codex（通过 `CODEX_CI` 自动前台）、Gemini CLI（带 `is_background` 的 `--foreground`）以及其他环境的 fallback
- 服务器现在将启动 JSON 写入 `$SCREEN_DIR/.server-info`，这样即使 stdout 被后台执行隐藏，agent 也能找到 URL 和端口

**Brainstorm 服务器依赖打包**

- `node_modules` 被 vendored 到仓库中，这样 brainstorm 服务器在全新 plugin 安装时即可工作，无需在运行时使用 `npm`
- 从打包依赖中移除 `fsevents`（macOS 专属原生二进制；chokidar 在缺失时会优雅回退）
- 缺失 `node_modules` 时通过 `npm install` fallback 自动安装

**OpenCode 工具映射修复**

- `TodoWrite` → `todowrite`（此前错误映射为 `update_plan`）；已对照 OpenCode 源码验证

### Bug 修复

**Windows/Linux：单引号破坏 SessionStart hook** (#577, #529, #644, PR #585)

- hooks.json 中 `${CLAUDE_PLUGIN_ROOT}` 周围的单引号在 Windows 上失败（cmd.exe 不识别单引号为路径分隔符），在 Linux 上也失败（单引号阻止变量展开）
- 修复：用转义双引号替换单引号——在 macOS bash、Windows cmd.exe、Windows Git Bash 和 Linux 上都可用，路径中带不带空格都行
- 在 Windows 11（NT 10.0.26200.0）上用 Claude Code 2.1.72 和 Git for Windows 验证

**Brainstorming spec review loop 被跳过** (#677)

- spec review loop（dispatch spec-document-reviewer subagent，迭代直到批准）存在于"After the Design"散文章节中，但 checklist 和流程图中缺失
- 由于 agent 更可靠地遵循图和 checklist 而非散文，spec review 步骤被完全跳过
- 在 checklist 中添加步骤 7（spec review loop），并在 dot graph 中添加相应节点
- 用 `claude --plugin-dir` 和 `claude-session-driver` 测试：worker 现在能正确 dispatch reviewer

**Cursor 安装命令** (PR #676)

- 修复 README 中的 Cursor 安装命令：`/plugin-add` → `/add-plugin`（通过 Cursor 2.5 发布公告确认）

**brainstorming 中的用户审查门** (#565)

- 在 spec 完成和 writing-plans 交接之间添加明确的用户审查步骤
- 用户必须在实现计划开始前批准 spec
- Checklist、流程图和散文都更新了新门

**Session-start hook 每平台仅发出一次上下文**

- Hook 现在检测自己是在 Claude Code 还是其他平台运行
- 为 Claude Code 发出 `hookSpecificOutput`，为其他平台发出 `additional_context`——防止双重上下文注入

**token 分析脚本中的 lint 修复**

- `tests/claude-code/analyze-token-usage.py` 中 `except:` → `except Exception:`

### 维护

**移除死代码**

- 删除 `lib/skills-core.js` 及其测试（`tests/opencode/test-skills-core.js`）——自 2026 年 2 月起未使用
- 从 `tests/opencode/test-plugin-loading.sh` 中移除 skills-core 存在性检查

### 社区

- @karuturi —— Claude Code 官方 marketplace 安装说明（PR #610）
- @mvanhorn —— session-start hook 双发出修复，OpenCode 工具映射修复
- @daniel-graham —— bare except 的 lint 修复
- PR #585 作者 —— Windows/Linux hook 引号修复

---

## v5.0.0 (2026-03-09)

### 破坏性变更

**Spec 和 plan 目录重构**

- Spec（brainstorming 输出）现在保存到 `docs/superpowers/specs/YYYY-MM-DD-<topic>-design.md`
- Plan（writing-plans 输出）现在保存到 `docs/superpowers/plans/YYYY-MM-DD-<feature-name>.md`
- 用户对 spec/plan 位置的偏好覆盖这些默认值
- 所有内部 skill 引用、测试文件和示例路径均已更新匹配
- 迁移：如需要，将现有文件从 `docs/plans/` 移到新位置

**在支持 subagent 的 harness 上强制使用 Subagent 驱动开发**

Writing-plans 不再在 subagent 驱动和 executing-plans 之间提供选择。在支持 subagent 的 harness（Claude Code、Codex）上，subagent-driven-development 是必需的。Executing-plans 保留给无 subagent 能力的 harness，并会告诉用户 Superpowers 在支持 subagent 的平台上工作得更好。

**Executing-plans 不再批量执行**

移除了"执行 3 个任务后停下来 review"模式。计划现在持续执行，仅在遇到阻塞时停止。

**Slash command 弃用**

`/brainstorm`、`/write-plan` 和 `/execute-plan` 现在显示弃用通知，指向对应 skill。命令将在下一个主要版本中移除。

### 新功能

**可视化 brainstorming companion**

可选的浏览器 companion 用于 brainstorming 会话。当某个主题会从可视化中受益时，brainstorming skill 提议在浏览器窗口中展示 mockup、图表、对比和其他内容，与终端对话并行。

- `lib/brainstorm-server/` —— WebSocket 服务器，带浏览器 helper 库、会话管理脚本和暗色/亮色主题框架模板（"Superpowers Brainstorming"带 GitHub 链接）
- `skills/brainstorming/visual-companion.md` —— 服务器工作流、screen 编写和反馈收集的渐进式披露指南
- Brainstorming skill 在其流程中添加可视化 companion 决策点：在探索项目上下文后，skill 评估即将到来的问题是否涉及视觉内容，并在其独立消息中提供 companion
- 每问题决策：即使接受后，每个问题都会评估浏览器还是终端更合适
- `tests/brainstorm-server/` 中的集成测试

**文档审查系统**

使用 subagent dispatch 对 spec 和 plan 文档的自动审查循环：

- `skills/brainstorming/spec-document-reviewer-prompt.md` —— Reviewer 检查完整性、一致性、架构和 YAGNI
- `skills/writing-plans/plan-document-reviewer-prompt.md` —— Reviewer 检查 spec 对齐、任务分解、文件结构和文件大小
- Brainstorming 在写完设计文档后 dispatch spec reviewer
- Writing-plans 在每节后包含基于 chunk 的计划审查循环
- 审查循环重复直到批准或在 5 次迭代后升级
- `tests/claude-code/test-document-review-system.sh` 中的端到端测试
- 设计 spec 和实现计划在 `docs/superpowers/`

**贯穿 skill 流水线的架构指导**

在 brainstorming、writing-plans 和 subagent-driven-development 中添加 design-for-isolation 和 file-size-awareness 指导：

- **Brainstorming** —— 新章节："Design for isolation and clarity"（清晰边界、定义良好的接口、可独立测试的单元）和"Working in existing codebases"（遵循现有模式、仅做针对性改进）
- **Writing-plans** —— 新"File Structure"章节：在定义任务前规划文件和职责。新"Scope Check"后盾：捕获本应在 brainstorming 期间分解的多子系统 spec
- **SDD implementer** —— 新"Code Organization"章节（遵循计划的文件结构、报告文件增长的担忧）和"When You're in Over Your Head"升级指导
- **SDD code quality reviewer** —— 现在检查架构、单元分解、计划一致性和文件增长
- **Spec/plan reviewer** —— 架构和文件大小加入审查标准
- **范围评估** —— Brainstorming 现在评估项目是否过大以至于单个 spec 无法承载。多子系统请求会被早期标记并分解为子项目，每个有自己的 spec → plan → implementation 周期

**Subagent 驱动开发改进**

- **模型选择** —— 按任务类型选择模型能力的指导：机械实现用便宜模型，集成用标准模型，架构和审查用强模型
- **Implementer 状态协议** —— Subagent 现在报告 DONE、DONE_WITH_CONCERNS、BLOCKED 或 NEEDS_CONTEXT。Controller 适当处理每种状态：用更多上下文重新 dispatch、升级模型能力、拆分任务或升级到人类

### 改进

**指令优先级层次**

为 using-superpowers 添加明确的优先级排序：

1. 用户的明确指令（CLAUDE.md、AGENTS.md、直接请求）——最高优先级
2. Superpowers skill——覆盖默认系统行为
3. 默认系统 prompt——最低优先级

如果 CLAUDE.md 或 AGENTS.md 说"不要用 TDD"，而某个 skill 说"始终用 TDD"，用户指令胜出。

**SUBAGENT-STOP 门**

为 using-superpowers 添加 `<SUBAGENT-STOP>` 块。为特定任务 dispatch 的 subagent 现在会跳过该 skill，而不是激活 1% 规则并调用完整 skill 工作流。

**多平台改进**

- Codex 工具映射移至渐进式披露引用文件（`references/codex-tools.md`）
- 添加 Platform Adaptation 指针，让非 Claude Code 平台能找到工具等价物
- Plan header 现在称呼"agentic workers"而非特指"Claude"
- `docs/README.codex.md` 中记录 collab feature 要求

**Writing-plans 模板更新**

- Plan 步骤现在使用 checkbox 语法（`- [ ] **Step N:**`）以便跟踪进度
- Plan header 同时引用 subagent-driven-development 和 executing-plans，带平台感知路由

---

## v4.3.1 (2026-02-21)

### 新增

**Cursor 支持**

Superpowers 现在可与 Cursor 的 plugin 系统配合工作。包含 `.cursor-plugin/plugin.json` manifest 和 README 中 Cursor 专属的安装说明。SessionStart hook 输出现在在现有 `hookSpecificOutput.additionalContext` 旁包含 `additional_context` 字段，以兼容 Cursor hook。

### 修复

**Windows：恢复 polyglot wrapper 以可靠执行 hook** (#518, #504, #491, #487, #466, #440)

Claude Code 在 Windows 上的 `.sh` 自动检测会给 hook 命令前加 `bash`，破坏执行。修复方式：

- 将 `session-start.sh` 重命名为 `session-start`（无扩展名），让自动检测不干预
- 恢复 `run-hook.cmd` polyglot wrapper，带多位置 bash 发现（标准 Git for Windows 路径，然后 PATH fallback）
- 找不到 bash 时静默退出而非报错
- 在 Unix 上，wrapper 通过 `exec bash` 直接运行脚本
- 使用 POSIX 安全的 `dirname "$0"` 路径解析（在 dash/sh 上也能工作，不仅限于 bash）

这修复了 Windows 上带空格路径、缺失 WSL、MSYS 上 `set -euo pipefail` 脆弱性和反斜杠损坏导致的 SessionStart 失败。

## v4.3.0 (2026-02-12)

此修复应大幅提升 superpowers skill 合规性，并降低 Claude 意外进入其原生 plan 模式的几率。

### 变更

**Brainstorming skill 现在强制执行其工作流而非仅描述它**

模型过去会跳过设计阶段直接进入 frontend-design 等实现 skill，或将整个 brainstorming 过程压缩为单个文本块。Skill 现在使用硬门、强制 checklist 和 graphviz 流程图来强制合规：

- `<HARD-GATE>`：在设计呈现并经用户批准前，不得使用实现 skill、写代码或搭脚手架
- 明确的 checklist（6 项），必须作为任务创建并按顺序完成
- Graphviz 流程图，以 `writing-plans` 为唯一合法终止状态
- 反模式提醒"this is too simple to need a design"——模型用来跳过流程的确切 rationalization
- 设计章节大小基于章节复杂度，而非项目复杂度

**Using-superpowers 工作流图拦截 EnterPlanMode**

在 skill 流程图中添加 `EnterPlanMode` 拦截。当模型即将进入 Claude 原生 plan 模式时，它会检查是否已进行 brainstorming，并通过 brainstorming skill 路由。Plan 模式永远不会被进入。

### 修复

**SessionStart hook 现在同步运行**

将 hooks.json 中的 `async: true` 改为 `async: false`。异步时，hook 可能在模型第一轮前未完成，意味着 using-superpowers 指令不在第一条消息的上下文中。

## v4.2.0 (2026-02-05)

### 破坏性变更

**Codex：用原生 skill 发现替换 bootstrap CLI**

`superpowers-codex` bootstrap CLI、Windows `.cmd` wrapper 和相关 bootstrap 内容文件已被移除。Codex 现在通过 `~/.agents/skills/superpowers/` symlink 使用原生 skill 发现，因此旧的 `use_skill`/`find_skills` CLI 工具不再需要。

安装现在只需 clone + symlink（见 INSTALL.md）。无需 Node.js 依赖。旧的 `~/.codex/skills/` 路径已弃用。

### 修复

**Windows：修复 Claude Code 2.1.x hook 执行** (#331)

Claude Code 2.1.x 改变了 hook 在 Windows 上的执行方式：它现在自动检测命令中的 `.sh` 文件并前置 `bash`。这破坏了 polyglot wrapper 模式，因为 `bash "run-hook.cmd" session-start.sh` 会尝试把 `.cmd` 文件当 bash 脚本执行。

修复：hooks.json 现在直接调用 session-start.sh。Claude Code 2.1.x 自动处理 bash 调用。同时添加 .gitattributes 以强制 shell 脚本使用 LF 行尾（修复 Windows checkout 时的 CRLF 问题）。

**Windows：SessionStart hook 异步运行以防止终端冻结** (#404, #413, #414, #419)

同步 SessionStart hook 阻止 TUI 在 Windows 上进入 raw 模式，冻结所有键盘输入。异步运行 hook 可防止冻结，同时仍注入 superpowers 上下文。

**Windows：修复 O(n^2) `escape_for_json` 性能**

使用 `${input:$i:1}` 的逐字符循环在 bash 中因子串复制开销是 O(n^2)。在 Windows Git Bash 上耗时 60+ 秒。替换为 bash 参数替换（`${s//old/new}`），每个模式作为单次 C 层 pass 运行——在 macOS 上快 7 倍，在 Windows 上快得多。

**Codex：修复 Windows/PowerShell 调用** (#285, #243)

- Windows 不尊重 shebang，因此直接调用无扩展名的 `superpowers-codex` 脚本会触发"Open with"对话框。所有调用现在前缀 `node`。
- 修复 Windows 上的 `~/` 路径展开——PowerShell 在作为参数传给 `node` 时不展开 `~`。改为 `$HOME`，在 bash 和 PowerShell 中都能正确展开。

**Codex：修复安装器中的路径解析**

使用 `fileURLToPath()` 而非手动 URL pathname 解析，以在所有平台上正确处理带空格和特殊字符的路径。

**Codex：修复 writing-skills 中过时的 skill 路径**

将 `~/.codex/skills/` 引用（已弃用）更新为 `~/.agents/skills/` 以实现原生发现。

### 改进

**实现前现在需要 worktree 隔离**

将 `using-git-worktrees` 添加为 `subagent-driven-development` 和 `executing-plans` 的必需 skill。实现工作流现在明确要求在开始工作前设置隔离 worktree，防止意外直接在 main 上工作。

**主分支保护放宽为需要明确同意**

Skill 现在不再完全禁止 main 分支工作，而是允许在用户明确同意下进行。更灵活，同时仍确保用户意识到影响。

**简化安装验证**

从验证步骤中移除 `/help` 命令检查和特定 slash command 列表。Skill 主要通过描述你想做什么来调用，而非通过运行特定命令。

**Codex：在 bootstrap 中澄清 subagent 工具映射**

改进了 Codex 工具如何映射到 Claude Code 等价物以用于 subagent 工作流的文档。

### 测试

- 为 subagent-driven-development 添加 worktree 要求测试
- 添加 main branch red flag 警告测试
- 修复 skill 识别测试断言中的大小写敏感性

---

## v4.1.1 (2026-01-23)

### 修复

**OpenCode：按官方文档标准化为 `plugins/` 目录** (#343)

OpenCode 官方文档使用 `~/.config/opencode/plugins/`（复数）。我们的文档此前用 `plugin/`（单数）。虽然 OpenCode 接受两种形式，但我们已标准化为官方约定以避免混淆。

变更：
- 仓库结构中将 `.opencode/plugin/` 重命名为 `.opencode/plugins/`
- 更新所有平台的安装文档（INSTALL.md、README.opencode.md）
- 更新测试脚本以匹配

**OpenCode：修复 symlink 说明** (#339, #342)

- 在 `ln -s` 前添加明确的 `rm`（修复重新安装时"file already exists"错误）
- 添加 INSTALL.md 中缺失的 skill symlink 步骤
- 从已弃用的 `use_skill`/`find_skills` 更新为原生 `skill` 工具引用

---

## v4.1.0 (2026-01-23)

### 破坏性变更

**OpenCode：切换到原生 skill 系统**

OpenCode 版 Superpowers 现在使用 OpenCode 原生 `skill` 工具，而非自定义 `use_skill`/`find_skills` 工具。这是一个更干净的集成，可与 OpenCode 内置 skill 发现配合工作。

**需要迁移：** Skill 必须 symlink 到 `~/.config/opencode/skills/superpowers/`（见更新的安装文档）。

### 修复

**OpenCode：修复会话开始时的 agent 重置** (#226)

此前使用 `session.prompt({ noReply: true })` 的 bootstrap 注入方法导致 OpenCode 在第一条消息时将选中 agent 重置为"build"。现在使用 `experimental.chat.system.transform` hook 直接修改 system prompt，无副作用。

**OpenCode：修复 Windows 安装** (#232)

- 移除对 `skills-core.js` 的依赖（消除文件被复制而非 symlink 时相对 import 损坏的问题）
- 为 cmd.exe、PowerShell 和 Git Bash 添加全面的 Windows 安装文档
- 记录每个平台的 symlink vs junction 正确用法

**Claude Code：修复 Claude Code 2.1.x 的 Windows hook 执行**

Claude Code 2.1.x 改变了 hook 在 Windows 上的执行方式：它现在自动检测命令中的 `.sh` 文件并前置 `bash`。这破坏了 polyglot wrapper 模式，因为 `bash "run-hook.cmd" session-start.sh` 会尝试把 .cmd 文件当 bash 脚本执行。

修复：hooks.json 现在直接调用 session-start.sh。Claude Code 2.1.x 自动处理 bash 调用。同时添加 .gitattributes 以强制 shell 脚本使用 LF 行尾（修复 Windows checkout 时的 CRLF 问题）。

---

## v4.0.3 (2025-12-26)

### 改进

**强化 using-superpowers skill 以应对明确 skill 请求**

解决了一种失败模式：即使当用户明确按名称请求某个 skill（如"subagent-driven-development, please"），Claude 也会跳过调用。Claude 会想"我知道那是什么"并直接开始工作，而非加载 skill。

变更：
- 更新"The Rule"为"Invoke relevant or requested skills"而非"Check for skills"——强调主动调用而非被动检查
- 添加"BEFORE any response or action"——原措辞只提到"response"，但 Claude 有时会先行动而不响应
- 添加安抚：调用错误的 skill 没关系——减少犹豫
- 添加新 red flag："I know what that means" → 知道概念 ≠ 使用 skill

**添加明确的 skill 请求测试**

`tests/explicit-skill-requests/` 中的新测试套件，验证当用户按名称请求 skill 时 Claude 能正确调用。包含单轮和多轮测试场景。

## v4.0.2 (2025-12-23)

### 修复

**Slash command 现在仅限用户**

为所有三个 slash command（`/brainstorm`、`/execute-plan`、`/write-plan`）添加 `disable-model-invocation: true`。Claude 不能再通过 Skill 工具调用这些命令——它们仅限用户手动调用。

底层 skill（`superpowers:brainstorming`、`superpowers:executing-plans`、`superpowers:writing-plans`）仍可供 Claude 自主调用。此变更防止了当 Claude 调用一个只是重定向到 skill 的命令时的混淆。

## v4.0.1 (2025-12-23)

### 修复

**澄清如何在 Claude Code 中访问 skill**

修复了一个令人困惑的模式：Claude 会通过 Skill 工具调用 skill，然后又单独 Read skill 文件。`using-superpowers` skill 现在明确说明 Skill 工具会直接加载 skill 内容——无需读取文件。

- 在 `using-superpowers` 中添加"How to Access Skills"章节
- 指令中将"read the skill"改为"invoke the skill"
- 更新 slash command 以使用完全限定的 skill 名称（如 `superpowers:brainstorming`）

**为 receiving-code-review 添加 GitHub thread 回复指导** (h/t @ralphbean)

添加了关于在原始 thread 中回复 inline review 评论而非作为顶层 PR 评论的说明。

**为 writing-skills 添加自动化优于文档的指导** (h/t @EthanJStark)

添加指导：机械性约束应该被自动化而非文档化——把 skill 留给判断性决定。

## v4.0.0 (2025-12-17)

### 新功能

**Subagent 驱动开发中的两阶段代码审查**

Subagent 工作流现在在每个任务后使用两个独立的审查阶段：

1. **Spec 合规审查** —— 怀疑性的 reviewer 验证实现是否精确匹配 spec。捕获缺失需求和过度构建。不信任 implementer 的报告——阅读实际代码。

2. **代码质量审查** —— 仅在 spec 合规通过后运行。审查代码整洁度、测试覆盖、可维护性。

这捕获了代码写得好但不匹配请求的常见失败模式。审查是循环而非一次性的：如果 reviewer 发现问题，implementer 修复，然后 reviewer 再检查。

其他 subagent 工作流改进：
- Controller 向 worker 提供完整任务文本（而非文件引用）
- Worker 可以在工作前和工作期间提问
- 报告完成前的自审 checklist
- 计划在开始时读取一次，提取到 TodoWrite

`skills/subagent-driven-development/` 中的新 prompt 模板：
- `implementer-prompt.md` —— 包含自审 checklist，鼓励提问
- `spec-reviewer-prompt.md` —— 针对需求的怀疑性验证
- `code-quality-reviewer-prompt.md` —— 标准代码审查

**调试技术与工具整合**

`systematic-debugging` 现在打包支持技术和工具：
- `root-cause-tracing.md` —— 通过调用栈向后追踪 bug
- `defense-in-depth.md` —— 在多层添加验证
- `condition-based-waiting.md` —— 用条件轮询替换任意超时
- `find-polluter.sh` —— 二分查找哪个测试造成污染的脚本
- `condition-based-waiting-example.ts` —— 来自真实调试会话的完整实现

**测试反模式引用**

`test-driven-development` 现在包含 `testing-anti-patterns.md`，覆盖：
- 测试 mock 行为而非真实行为
- 向生产类添加仅测试方法
- 不理解依赖就 mock
- 不完整的 mock 隐藏了结构性假设

**Skill 测试基础设施**

三个新的测试框架用于验证 skill 行为：

`tests/skill-triggering/` —— 验证 skill 从朴素 prompt 触发而无需明确命名。测试 6 个 skill 以确保仅凭描述就足够。

`tests/claude-code/` —— 使用 `claude -p` 进行 headless 测试的集成测试。通过会话记录（JSONL）分析验证 skill 使用。包含 `analyze-token-usage.py` 用于成本跟踪。

`tests/subagent-driven-dev/` —— 端到端工作流验证，带两个完整测试项目：
- `go-fractals/` —— 带 Sierpinski/Mandelbrot 的 CLI 工具（10 个任务）
- `svelte-todo/` —— 带 localStorage 和 Playwright 的 CRUD 应用（12 个任务）

### 主要变更

**DOT 流程图作为可执行规范**

使用 DOT/GraphViz 流程图作为权威流程定义重写关键 skill。散文成为支持内容。

**Description Trap**（记录在 `writing-skills` 中）：发现当 description 包含工作流摘要时，skill description 会覆盖流程图内容。Claude 会遵循简短 description 而非阅读详细流程图。修复：description 必须仅用于触发（"Use when X"），不带流程细节。

**using-superpowers 中的 skill 优先级**

当多个 skill 适用时，流程 skill（brainstorming、debugging）现在明确排在实现 skill 之前。"Build X"先触发 brainstorming，然后是领域 skill。

**brainstorming 触发强化**

Description 改为命令式："You MUST use this before any creative work—creating features, building components, adding functionality, or modifying behavior."

### 破坏性变更

**Skill 整合** —— 六个独立 skill 合并：
- `root-cause-tracing`、`defense-in-depth`、`condition-based-waiting` → 打包在 `systematic-debugging/`
- `testing-skills-with-subagents` → 打包在 `writing-skills/`
- `testing-anti-patterns` → 打包在 `test-driven-development/`
- `sharing-skills` 移除（过时）

### 其他改进

- **render-graphs.js** —— 从 skill 提取 DOT 图并渲染为 SVG 的工具
- **using-superpowers 中的 Rationalizations 表** —— 可扫描格式，包含新条目："I need more context first"、"Let me explore first"、"This feels productive"
- **docs/testing.md** —— 用 Claude Code 集成测试测试 skill 的指南

---

## v3.6.2 (2025-12-03)

### 修复

- **Linux 兼容性**：修复 polyglot hook wrapper（`run-hook.cmd`）以使用 POSIX 兼容语法
  - 在第 16 行将 bash 特定的 `${BASH_SOURCE[0]:-$0}` 替换为标准 `$0`
  - 解决 Ubuntu/Debian 系统（`/bin/sh` 为 dash）上的"Bad substitution"错误
  - 修复 #141

---

## v3.5.1 (2025-11-24)

### 变更

- **OpenCode Bootstrap 重构**：从 `chat.message` hook 切换到 `session.created` 事件进行 bootstrap 注入
  - Bootstrap 现在通过带 `noReply: true` 的 `session.prompt()` 在会话创建时注入
  - 明确告诉模型 using-superpowers 已加载，防止冗余 skill 加载
  - 将 bootstrap 内容生成整合到共享 `getBootstrapContent()` helper
  - 更干净的单实现方式（移除 fallback 模式）

---

## v3.5.0 (2025-11-23)

### 新增

- **OpenCode 支持**：OpenCode.ai 的原生 JavaScript plugin
  - 自定义工具：`use_skill` 和 `find_skills`
  - 用于 skill 在上下文压缩期间持久化的消息插入模式
  - 通过 chat.message hook 自动上下文注入
  - 在 session.compacted 事件时自动重新注入
  - 三层 skill 优先级：project > personal > superpowers
  - 项目本地 skill 支持（`.opencode/skills/`）
  - 共享核心模块（`lib/skills-core.js`）用于与 Codex 代码复用
  - 带适当隔离的自动化测试套件（`tests/opencode/`）
  - 平台特定文档（`docs/README.opencode.md`、`docs/README.codex.md`）

### 变更

- **重构 Codex 实现**：现在使用共享 `lib/skills-core.js` ES 模块
  - 消除 Codex 和 OpenCode 间的代码重复
  - skill 发现和解析的单一真相源
  - Codex 通过 Node.js interop 成功加载 ES 模块

- **改进文档**：重写 README 以清晰解释问题/解决方案
  - 移除重复章节和冲突信息
  - 添加完整工作流描述（brainstorm → plan → execute → finish）
  - 简化平台安装说明
  - 强调 skill 检查协议而非自动激活声明

---

## v3.4.1 (2025-10-31)

### 改进

- 优化 superpowers bootstrap 以消除冗余 skill 执行。`using-superpowers` skill 内容现在直接在会话上下文中提供，并明确指导仅对其他 skill 使用 Skill 工具。这减少了开销并防止了 agent 尽管已在会话开始时获得内容却手动执行 `using-superpowers` 的令人困惑的循环。

## v3.4.0 (2025-10-30)

### 改进

- 简化 `brainstorming` skill 以回归原始对话式愿景。移除了带正式 checklist 的重量级 6 阶段流程，改为自然对话：一次问一个问题，然后以 200-300 字的章节呈现设计并验证。保留文档和实现交接功能。

## v3.3.1 (2025-10-28)

### 改进

- 更新 `brainstorming` skill，要求在提问前进行自主侦察，鼓励以推荐驱动的决策，并防止 agent 将优先级判断交还给人类。
- 按照 Strunk《Elements of Style》原则对 `brainstorming` skill 应用写作清晰度改进（省略冗词、将否定式改为肯定式、改善平行结构）。

### Bug 修复

- 澄清 `writing-skills` 指导，使其指向正确的 agent 专属个人 skill 目录（Claude Code 为 `~/.claude/skills`，Codex 为 `~/.codex/skills`）。

## v3.3.0 (2025-10-28)

### 新功能

**实验性 Codex 支持**
- 添加统一的 `superpowers-codex` 脚本，带 bootstrap/use-skill/find-skills 命令
- 跨平台 Node.js 实现（在 Windows、macOS、Linux 上工作）
- 命名空间 skill：superpowers skill 为 `superpowers:skill-name`，个人 skill 为 `skill-name`
- 名称匹配时个人 skill 覆盖 superpowers skill
- 干净的 skill 显示：显示名称/描述而非原始 frontmatter
- 有用的上下文：为每个 skill 显示支持文件目录
- Codex 的工具映射：TodoWrite→update_plan、subagent→手动 fallback 等
- 带最小 AGENTS.md 的 bootstrap 集成以实现自动启动
- 完整的安装指南和 Codex 专属的 bootstrap 说明

**与 Claude Code 集成的主要区别：**
- 单一统一脚本而非分离的工具
- 针对 Codex 专属等价物的工具替换系统
- 简化的 subagent 处理（手动工作而非委派）
- 更新术语："Superpowers skills"而非"Core skills"

### 新增文件
- `.codex/INSTALL.md` —— Codex 用户安装指南
- `.codex/superpowers-bootstrap.md` —— 带 Codex 适配的 bootstrap 说明
- `.codex/superpowers-codex` —— 带全部功能的统一 Node.js 可执行文件

**注意：** Codex 支持是实验性的。该集成提供核心 superpowers 功能，但可能需要根据用户反馈进行完善。

## v3.2.3 (2025-10-23)

### 改进

**更新 using-superpowers skill 以使用 Skill 工具而非 Read 工具**
- 将 skill 调用指令从 Read 工具改为 Skill 工具
- 更新描述："using Read tool" → "using Skill tool"
- 更新步骤 3："Use the Read tool" → "Use the Skill tool to read and run"
- 更新 rationalization 列表："Read the current version" → "Run the current version"

Skill 工具是在 Claude Code 中调用 skill 的正确机制。此更新更正了 bootstrap 指令以引导 agent 使用正确工具。

### 变更文件
- 更新：`skills/using-superpowers/SKILL.md` —— 将工具引用从 Read 改为 Skill

## v3.2.2 (2025-10-21)

### 改进

**强化 using-superpowers skill 以对抗 agent rationalization**
- 添加 EXTREMELY-IMPORTANT 块，用绝对语言说明强制 skill 检查
  - "If even 1% chance a skill applies, you MUST read it"
  - "You do not have a choice. You cannot rationalize your way out."
- 添加 MANDATORY FIRST RESPONSE PROTOCOL checklist
  - agent 在任何响应前必须完成的 5 步流程
  - 明确的"responding without this = failure"后果
- 添加 Common Rationalizations 章节，包含 8 个具体的逃避模式
  - "This is just a simple question" → WRONG
  - "I can check files quickly" → WRONG
  - "Let me gather information first" → WRONG
  - 外加在 agent 行为中观察到的 5 个常见模式

这些变更解决了观察到的 agent 尽管有明确指令仍 rationalization 绕过 skill 使用的行为。强硬的语言和预先反驳旨在让不合规更难。

### 变更文件
- 更新：`skills/using-superpowers/SKILL.md` —— 添加三层强制以防止 skill 跳过 rationalization

## v3.2.1 (2025-10-20)

### 新功能

**Code reviewer agent 现包含在 plugin 中**
- 在 plugin 的 `agents/` 目录中添加 `superpowers:code-reviewer` agent
- Agent 针对计划和编码标准提供系统性代码审查
- 此前需要用户拥有个人 agent 配置
- 所有 skill 引用更新为使用命名空间 `superpowers:code-reviewer`
- 修复 #55

### 变更文件
- 新增：`agents/code-reviewer.md` —— 带审查 checklist 和输出格式的 agent 定义
- 更新：`skills/requesting-code-review/SKILL.md` —— 引用 `superpowers:code-reviewer`
- 更新：`skills/subagent-driven-development/SKILL.md` —— 引用 `superpowers:code-reviewer`

## v3.2.0 (2025-10-18)

### 新功能

**brainstorming 工作流中的设计文档**
- 在 brainstorming skill 中添加 Phase 4: Design Documentation
- 设计文档现在在实现前写入 `docs/plans/YYYY-MM-DD-<topic>-design.md`
- 恢复在 skill 转换期间丢失的原始 brainstorming 命令功能
- 文档在 worktree 设置和实现计划前编写
- 用 subagent 测试以验证在时间压力下的合规性

### 破坏性变更

**Skill 引用命名空间标准化**
- 所有内部 skill 引用现在使用 `superpowers:` 命名空间前缀
- 更新格式：`superpowers:test-driven-development`（此前仅 `test-driven-development`）
- 影响所有 REQUIRED SUB-SKILL、RECOMMENDED SUB-SKILL 和 REQUIRED BACKGROUND 引用
- 与使用 Skill 工具调用 skill 的方式保持一致
- 更新文件：brainstorming、executing-plans、subagent-driven-development、systematic-debugging、testing-skills-with-subagents、writing-plans、writing-skills

### 改进

**设计 vs 实现计划命名**
- 设计文档使用 `-design.md` 后缀以防止文件名冲突
- 实现计划继续使用现有 `YYYY-MM-DD-<feature-name>.md` 格式
- 两者都存储在 `docs/plans/` 目录中，命名清晰区分

## v3.1.1 (2025-10-17)

### Bug 修复

- **修复 README 中的命令语法** (#44) —— 更新所有命令引用以使用正确的命名空间语法（`/superpowers:brainstorm` 而非 `/brainstorm`）。Plugin 提供的命令由 Claude Code 自动命名空间化以避免 plugin 间冲突。

## v3.1.0 (2025-10-17)

### 破坏性变更

**Skill 名称标准化为小写**
- 所有 skill frontmatter `name:` 字段现在使用与目录名匹配的小写 kebab-case
- 示例：`brainstorming`、`test-driven-development`、`using-git-worktrees`
- 所有 skill 公告和交叉引用更新为小写格式
- 这确保目录名、frontmatter 和文档间命名一致

### 新功能

**增强 brainstorming skill**
- 添加 Quick Reference 表，显示阶段、活动和工具使用
- 添加可复制的工作流 checklist 用于跟踪进度
- 添加决策流程图，说明何时重访早期阶段
- 添加全面的 AskUserQuestion 工具指导，带具体示例
- 添加"Question Patterns"章节，解释何时使用结构化 vs 开放式问题
- 将 Key Principles 重构为可扫描表格

**Anthropic 最佳实践集成**
- 添加 `skills/writing-skills/anthropic-best-practices.md` —— 官方 Anthropic skill 编写指南
- 在 writing-skills SKILL.md 中引用以提供全面指导
- 提供渐进式披露、工作流和评估的模式

### 改进

**Skill 交叉引用清晰度**
- 所有 skill 引用现在使用明确的需求标记：
  - `**REQUIRED BACKGROUND:**` —— 你必须理解的先决条件
  - `**REQUIRED SUB-SKILL:**` —— 工作流中必须使用的 skill
  - `**Complementary skills:**` —— 可选但有帮助的相关 skill
- 移除旧路径格式（`skills/collaboration/X` → 仅 `X`）
- 用分类关系（Required vs Complementary）更新 Integration 章节
- 用最佳实践更新交叉引用文档

**与 Anthropic 最佳实践对齐**
- 修复描述语法和语态（完全第三人称）
- 添加 Quick Reference 表以便扫描
- 添加 Claude 可复制和跟踪的工作流 checklist
- 适当使用流程图处理非显而易见的决策点
- 改进可扫描表格格式
- 所有 skill 都远低于 500 行建议

### Bug 修复

- **重新添加缺失的命令重定向** —— 恢复在 v3.0 迁移中意外移除的 `commands/brainstorm.md` 和 `commands/write-plan.md`
- 修复 `defense-in-depth` 名称不匹配（原为 `Defense-in-Depth-Validation`）
- 修复 `receiving-code-review` 名称不匹配（原为 `Code-Review-Reception`）
- 修复 `commands/brainstorm.md` 对正确 skill 名称的引用
- 移除对不存在相关 skill 的引用

### 文档

**writing-skills 改进**
- 用明确需求标记更新交叉引用指导
- 添加对 Anthropic 官方最佳实践的引用
- 改进示例，展示正确的 skill 引用格式

## v3.0.1 (2025-10-16)

### 变更

我们现在使用 Anthropic 的第一方 skill 系统！

## v2.0.2 (2025-10-12)

### Bug 修复

- **修复本地 skill 仓库领先上游时的误警告** —— 初始化脚本在本地仓库有领先于上游的 commit 时错误地警告"New skills available from upstream"。逻辑现在正确区分三种 git 状态：本地落后（应更新）、本地领先（无警告）、已分叉（应警告）。

## v2.0.1 (2025-10-12)

### Bug 修复

- **修复 plugin 上下文中的 session-start hook 执行** (#8, PR #9) —— hook 静默失败并显示"Plugin hook error"，阻止 skill 上下文加载。修复方式：
  - 在 Claude Code 的执行上下文中 BASH_SOURCE 未绑定时使用 `${BASH_SOURCE[0]:-$0}` fallback
  - 添加 `|| true` 以在过滤状态标志时空 grep 结果时优雅处理

---

# Superpowers v2.0.0 发布说明

## 概览

Superpowers v2.0 通过重大架构转变使 skill 更易访问、更易维护、更社区驱动。

头条变更是**skill 仓库分离**：所有 skill、脚本和文档已从 plugin 移至专用仓库（[obra/superpowers-skills](https://github.com/obra/superpowers-skills)）。这将 superpowers 从单体 plugin 转变为管理 skill 仓库本地 clone 的轻量 shim。Skill 在会话开始时自动更新。用户 fork 并通过标准 git 工作流贡献改进。Skill 库与 plugin 独立版本化。

在基础设施之外，本次发布新增了九个专注于问题解决、研究和架构的 skill。我们用命令式语气和更清晰的结构重写了核心 **using-skills** 文档，使 Claude 更容易理解何时以及如何使用 skill。**find-skills** 现在输出的路径可直接粘贴到 Read 工具中，消除了 skill 发现工作流中的摩擦。

用户体验无缝操作：plugin 自动处理 clone、fork 和更新。贡献者发现新架构使改进和分享 skill 变得轻而易举。本次发布为 skill 作为社区资源快速发展奠定了基础。

## 破坏性变更

### Skill 仓库分离

**最大的变更：** Skill 不再位于 plugin 中。它们已移至单独仓库 [obra/superpowers-skills](https://github.com/obra/superpowers-skills)。

**这对你意味着什么：**

- **首次安装：** Plugin 自动 clone skill 到 `~/.config/superpowers/skills/`
- **Fork：** 在设置期间，你会被提供 fork skill 仓库的选项（如果安装了 `gh`）
- **更新：** Skill 在会话开始时自动更新（尽可能 fast-forward）
- **贡献：** 在分支上工作，本地 commit，向上游提交 PR
- **不再有 shadowing：** 旧的两层系统（personal/core）被单仓库分支工作流取代

**迁移：**

如果你有现有安装：
1. 你的旧 `~/.config/superpowers/.git` 将被备份到 `~/.config/superpowers/.git.bak`
2. 旧 skill 将被备份到 `~/.config/superpowers/skills.bak`
3. 将在 `~/.config/superpowers/skills/` 创建 obra/superpowers-skills 的全新 clone

### 移除的功能

- **个人 superpowers overlay 系统** —— 被 git 分支工作流取代
- **setup-personal-superpowers hook** —— 被 initialize-skills.sh 取代

## 新功能

### Skill 仓库基础设施

**自动 Clone 和设置**（`lib/initialize-skills.sh`）
- 首次运行时 clone obra/superpowers-skills
- 如果安装了 GitHub CLI 则提供 fork 创建
- 正确设置 upstream/origin remote
- 处理从旧安装的迁移

**自动更新**
- 每次会话开始时从 tracking remote fetch
- 可能时自动以 fast-forward 合并
- 需要手动同步时通知（分支分叉）
- 使用 pulling-updates-from-skills-repository skill 进行手动同步

### 新 Skill

**问题解决 Skill**（`skills/problem-solving/`）
- **collision-zone-thinking** —— 强制将不相关概念组合以获得涌现洞察
- **inversion-exercise** —— 翻转假设以揭示隐藏约束
- **meta-pattern-recognition** —— 跨领域识别通用原则
- **scale-game** —— 在极端情况下测试以暴露基本真理
- **simplification-cascades** —— 寻找能消除多个组件的洞察
- **when-stuck** —— dispatch 到正确的问题解决技术

**研究 Skill**（`skills/research/`）
- **tracing-knowledge-lineages** —— 理解思想如何随时间演变

**架构 Skill**（`skills/architecture/`）
- **preserving-productive-tensions** —— 保留多种有效方法而非过早解决

### Skill 改进

**using-skills（原名 getting-started）**
- 从 getting-started 重命名为 using-skills
- 用命令式语气完全重写（v4.0.0）
- 前置关键规则
- 为所有工作流添加"Why"解释
- 在引用中始终包含 /SKILL.md 后缀
- 更清晰地区分刚性规则和灵活模式

**writing-skills**
- 交叉引用指导从 using-skills 移入
- 添加 token 效率章节（字数目标）
- 改进 CSO（Claude Search Optimization）指导

**sharing-skills**
- 为新的分支加 PR 工作流更新（v2.0.0）
- 移除 personal/core 分离引用

**pulling-updates-from-skills-repository**（新）
- 与上游同步的完整工作流
- 替换旧的"updating-skills" skill

### 工具改进

**find-skills**
- 现在输出带 /SKILL.md 后缀的完整路径
- 使路径可直接用于 Read 工具
- 更新帮助文本

**skill-run**
- 从 scripts/ 移至 skills/using-skills/
- 改进文档

### Plugin 基础设施

**Session Start Hook**
- 现在从 skill 仓库位置加载
- 在会话开始时显示完整 skill 列表
- 打印 skill 位置信息
- 显示更新状态（成功更新 / 落后上游）
- 将"skills behind"警告移至输出末尾

**环境变量**
- `SUPERPOWERS_SKILLS_ROOT` 设置为 `~/.config/superpowers/skills`
- 在所有路径中一致使用

## Bug 修复

- 修复 fork 时重复添加 upstream remote
- 修复 find-skills 输出中双重的"skills/"前缀
- 从 session-start 中移除过时的 setup-personal-superpowers 调用
- 修复贯穿 hook 和命令的路径引用

## 文档

### README
- 为新的 skill 仓库架构更新
- 突出指向 superpowers-skills 仓库的链接
- 更新自动更新描述
- 修复 skill 名称和引用
- 更新 Meta skill 列表

### 测试文档
- 添加全面的测试 checklist（`docs/TESTING-CHECKLIST.md`）
- 创建本地 marketplace 配置用于测试
- 记录手动测试场景

## 技术细节

### 文件变更

**新增：**
- `lib/initialize-skills.sh` —— skill 仓库初始化和自动更新
- `docs/TESTING-CHECKLIST.md` —— 手动测试场景
- `.claude-plugin/marketplace.json` —— 本地测试配置

**移除：**
- `skills/` 目录（82 个文件）—— 现在在 obra/superpowers-skills
- `scripts/` 目录 —— 现在在 obra/superpowers-skills/skills/using-skills/
- `hooks/setup-personal-superpowers.sh` —— 过时

**修改：**
- `hooks/session-start.sh` —— 使用 ~/.config/superpowers/skills 中的 skill
- `commands/brainstorm.md` —— 更新路径到 SUPERPOWERS_SKILLS_ROOT
- `commands/write-plan.md` —— 更新路径到 SUPERPOWERS_SKILLS_ROOT
- `commands/execute-plan.md` —— 更新路径到 SUPERPOWERS_SKILLS_ROOT
- `README.md` —— 为新架构完全重写

### Commit 历史

本次发布包括：
- 20+ 个用于 skill 仓库分离的 commit
- PR #1：受 Amplifier 启发的问题解决和研究 skill
- PR #2：个人 superpowers overlay 系统（后被替换）
- 多项 skill 改进和文档改进

## 升级说明

### 全新安装

```bash
# 在 Claude Code 中
/plugin marketplace add obra/superpowers-marketplace
/plugin install superpowers@superpowers-marketplace
```

Plugin 自动处理一切。

### 从 v1.x 升级

1. **备份你的个人 skill**（如果有）：
   ```bash
   cp -r ~/.config/superpowers/skills ~/superpowers-skills-backup
   ```

2. **更新 plugin：**
   ```bash
   /plugin update superpowers
   ```

3. **在下次会话开始时：**
   - 旧安装将自动备份
   - 将 clone 全新的 skill 仓库
   - 如果有 GitHub CLI，你将被提供 fork 选项

4. **迁移个人 skill**（如果有的话）：
   - 在本地 skill 仓库中创建分支
   - 从备份复制你的个人 skill
   - commit 并 push 到你的 fork
   - 考虑通过 PR 贡献回上游

## 下一步

### 对于用户

- 探索新的问题解决 skill
- 尝试基于分支的工作流改进 skill
- 将 skill 贡献回社区

### 对于贡献者

- Skill 仓库现在位于 https://github.com/obra/superpowers-skills
- Fork → Branch → PR 工作流
- 参见 skills/meta/writing-skills/SKILL.md 了解文档的 TDD 方法

## 已知问题

目前无。

## 致谢

- 问题解决 skill 受 Amplifier 模式启发
- 社区贡献和反馈
- 对 skill 有效性进行的大量测试和迭代

---

**完整 Changelog：** https://github.com/obra/superpowers/compare/dd013f6...main
**Skill 仓库：** https://github.com/obra/superpowers-skills
**Issues：** https://github.com/obra/superpowers/issues
