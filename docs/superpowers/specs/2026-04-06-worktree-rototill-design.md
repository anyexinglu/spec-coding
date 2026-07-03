# Worktree Rototill：检测并延迟

**日期：** 2026-04-06
**状态：** 草案
**工单：** PRI-974
**包含：** PRI-823（Codex App 兼容性）

## 问题

Superpowers 对 worktree 管理有自己的主张——特定路径（`.worktrees/<branch>`）、特定命令（`git worktree add`）、特定清理（`git worktree remove`）。与此同时，Claude Code、Codex App、Gemini CLI 和 Cursor 都提供原生 worktree 支持，各有各的路径、生命周期管理和清理方式。

这造成三种失败模式：

1. **重复** —— 在 Claude Code 上，技能做了 `EnterWorktree`/`ExitWorktree` 已经做的事
2. **冲突** —— 在 Codex App 上，技能试图在已经管理的 worktree 内创建 worktree
3. **幽灵状态** —— 技能在 `.worktrees/` 创建的 worktree 对 harness 不可见；harness 在 `.claude/worktrees/` 创建的 worktree 对技能不可见

对于没有原生支持的 harness（Codex CLI、OpenCode、Copilot standalone），superpowers 填补了真实空缺。技能不应消失——当原生支持存在时它应让路。

## 目标

1. 当原生 harness worktree 系统存在时延迟给它
2. 继续为缺乏该系统的 harness 提供 worktree 支持
3. 修复 finishing-a-development-branch 中的三个已知 bug（#940、#999、#238）
4. 使 worktree 创建可选而非强制（#991）
5. 用平台中立语言替换硬编码的 `CLAUDE.md` 引用（#1049）

## 非目标

- 每 worktree 环境约定（`.worktree-env.sh`、端口偏移）—— Phase 4
- 用于路径强制的 PreToolUse 钩子 —— Phase 4
- 多仓库 worktree 文档 —— Phase 4
- 针对工作树的头脑风暴清单变更 —— Phase 4
- `.superpowers-session.json` 元数据跟踪（有趣的 PR #997 想法，v1 不需要）
- 钩子符号链接到 worktree（PR #965 想法，独立关注点）

## 设计原则

### 检测状态，而非平台

使用 `GIT_DIR != GIT_COMMON` 来判断"我是否已在 worktree 中？"而不是通过嗅探环境变量来识别 harness。这是一个稳定的 git 原语（自 git 2.5，2015 年），在所有 harness 上普遍工作，并且随着新 harness 出现需要零维护。

### 声明式意图，规定式回退

技能描述目标（"确保工作在隔离工作区中进行"）并在可用时延迟给原生工具。它仅在没有原生 worktree 支持的 harness 上作为回退规定特定 git 命令。Step 1a 在前并显式命名原生工具（`EnterWorktree`、`WorktreeCreate`、`/worktree`、`--worktree`）；Step 1b 在其次提供 git 回退。原始规格让 Step 1a 保持抽象（"你知道自己的工具集"），但 TDD 证明当 Step 1a 太模糊时，代理会锚定在 Step 1b 的具体命令上。需要显式工具命名和同意-授权桥接才能使偏好可靠。

### 基于来源的所有权

谁创建 worktree 谁拥有其清理。如果 harness 创建了它，superpowers 不碰它。如果 superpowers 创建了它（通过 git 回退），superpowers 清理它。启发式判断：如果 worktree 位于 `.worktrees/` 或 `worktrees/` 下，superpowers 拥有它。其他任何位置（`.claude/worktrees/`、`~/.codex/worktrees/`、`.gemini/worktrees/`，或旧的用户全局 Superpowers 路径）属于 harness 或用户，保持原样。

## 设计

### 1. `using-git-worktrees` SKILL.md 重写

技能在创建前获得三个新步骤，并简化创建流程。

#### Step 0：检测现有隔离

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
```

三种结果：

| 条件 | 含义 | 动作 |
|-----------|---------|--------|
| `GIT_DIR == GIT_COMMON` | 正常仓库检出 | 继续到 Step 0.5 |
| `GIT_DIR != GIT_COMMON`，命名分支 | 已在链接的 worktree 中 | 跳到 Step 3（项目设置）。报告："已在隔离工作区中，位于 `<path>`，分支 `<name>`。" |
| `GIT_DIR != GIT_COMMON`，detached HEAD | 外部管理的 worktree（例如 Codex App 沙箱） | 跳到 Step 3。报告："已在隔离工作区中，位于 `<path>`（detached HEAD，外部管理）。" |

Step 0 不关心谁创建了 worktree 或哪个 harness 在运行。worktree 就是 worktree，无论来源。

**子模块守卫：** `GIT_DIR != GIT_COMMON` 在 git 子模块内也为真。在得出"已在 worktree 中"之前，检查我们不在子模块中：

```bash
# 如果这返回一个路径，我们在子模块中，而不是 worktree
git rev-parse --show-superproject-working-tree 2>/dev/null
```

如果在子模块中，按 `GIT_DIR == GIT_COMMON` 处理（继续到 Step 0.5）。

#### Step 0.5：同意

当 Step 0 未发现现有隔离（`GIT_DIR == GIT_COMMON`）时，在创建前询问：

> "你想让我设置一个隔离的 worktree 吗？这会保护你当前分支免受变更。（y/n）"

如果 yes，继续到 Step 1。如果 no，就地工作——跳到 Step 3，不创建 worktree。

当 Step 0 检测到现有隔离时，完全跳过此步骤（询问已存在的东西没意义）。

#### Step 1a：原生工具（首选）

> 用户已要求隔离工作区（Step 0 同意）。检查你的可用工具——你有 `EnterWorktree`、`WorktreeCreate`、`/worktree` 命令或 `--worktree` 标志吗？如果有 YES：用户创建 worktree 的同意就是你使用它的授权。现在使用它并跳到 Step 3。

使用原生工具后，跳到 Step 3（项目设置）。

**设计说明 —— TDD 修订：** 原始规格使用刻意简短、抽象的 Step 1a（"你知道自己的工具集——技能不需要命名具体工具"）。TDD 验证推翻了这一点：代理锚定在 Step 1b 的具体 git 命令上并忽略抽象指导（2/6 通过率）。三个修改修复了它（GREEN 和 PRESSURE 测试中 50/50 通过率）：

1. **显式工具命名** —— 列出 `EnterWorktree`、`WorktreeCreate`、`/worktree`、`--worktree` 将决策从解释（"我有原生工具吗？"）转变为事实查找（"`EnterWorktree` 在我的工具列表中吗？"）。没有这些工具的平台上的代理只需检查、找不到、并落到 Step 1b。未观察到误报。
2. **同意桥接** —— "用户创建 worktree 的同意就是你使用它的授权"直接解决了 `EnterWorktree` 的工具级护栏（"仅当用户明确要求时"）。工具描述覆盖技能指令（Claude Code #29950），因此技能必须将用户同意框定为工具所需的授权。
3. **红旗条目** —— 在红旗章节中命名具体反模式（"当你有原生 worktree 工具时使用 `git worktree add`——这是 #1 错误"）。

文件拆分（Step 1b 在单独技能中）经过测试并证明不必要。锚定问题由 Step 1a 文本的质量解决，而非通过 git 命令的物理分离。使用完整 240 行技能（所有 git 命令可见）的控制测试 20/20 通过。

#### Step 1b：Git Worktree 回退

当没有原生工具可用时，手动创建 worktree。

**目录选择**（优先级顺序）：
1. 检查项目的代理指令文件（CLAUDE.md、GEMINI.md、AGENTS.md、.cursorrules 或等效文件）了解 worktree 目录偏好。
2. 检查现有 `.worktrees/` 或 `worktrees/` 目录——如果找到，使用它。如果两者都存在，`.worktrees/` 优先。
3. 默认为 `.worktrees/`。

无交互式目录选择提示。不检测或提供旧的用户全局 Superpowers worktree 路径；新的手动 worktree 是项目本地的，除非用户显式指定其他位置。

**安全验证**（仅项目本地目录）：

```bash
git check-ignore -q .worktrees 2>/dev/null
```

如果未被忽略，添加到 `.gitignore` 并在继续前提交。

**创建：**

```bash
git worktree add "$path" -b "$BRANCH_NAME"
cd "$path"
```

**钩子感知：** Git worktree 不继承父仓库的钩子目录。通过 1b 创建 worktree 后，如果主仓库存在钩子目录，则从主仓库符号链接钩子目录：

```bash
if [ -d "$MAIN_ROOT/.git/hooks" ]; then
    ln -sf "$MAIN_ROOT/.git/hooks" "$path/.git/hooks"
fi
```

这防止预提交检查、linters 和其他钩子在工作移到 worktree 时静默停止。（想法来自 PR #965。）

**沙箱回退：** 如果 `git worktree add` 因权限错误失败，按受限环境处理。跳过创建，在当前目录工作，继续到 Step 3。

**步骤编号说明：** 当前技能有 Steps 1-4 作为扁平列表。此重新设计使用 0、0.5、1a、1b、3、4。没有 Step 2——它是旧的单一"创建隔离工作区"，现在拆分为 1a/1b 结构。实现应干净地重新编号（例如，0 → "Step 0: Detect"，0.5 → 在 Step 0 流程内，1a/1b → "Step 1"，3 → "Step 2"，4 → "Step 3"）或保留当前编号并加说明。实现者选择。

#### Steps 3-4：项目设置和基线测试（不变）

无论哪条路径创建了工作区（Step 0 检测到现有、Step 1a 原生工具、Step 1b git 回退，或根本没有 worktree），执行都收敛：

- **Step 3：** 自动检测并运行项目设置（`npm install`、`cargo build`、`pip install`、`go mod download` 等）
- **Step 4：** 运行测试套件。如果测试失败，报告失败并询问是否继续。

### 2. `finishing-a-development-branch` SKILL.md 重写

finishing 技能获得环境检测并修复三个 bug。

#### Step 1：验证测试（不变）

运行项目的测试套件。如果测试失败，停止。不提供完成选项。

#### Step 1.5：检测环境（新增）

重新运行与创建中 Step 0 相同的检测：

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
```

三条路径：

| 状态 | 菜单 | 清理 |
|-------|------|---------|
| `GIT_DIR == GIT_COMMON`（正常仓库） | 标准 4 选项 | 无 worktree 需清理 |
| `GIT_DIR != GIT_COMMON`，命名分支 | 标准 4 选项 | 基于来源（见 Step 5） |
| `GIT_DIR != GIT_COMMON`，detached HEAD | 简化菜单：作为新分支推送 + PR、保持原样、丢弃 | 无合并选项（无法从 detached HEAD 合并） |

#### Step 2：确定基础分支（不变）

#### Step 3：呈现选项

**正常仓库和命名分支 worktree：**

1. 本地合并回 `<base-branch>`
2. 推送并创建 Pull Request
3. 保持分支原样（我稍后处理）
4. 丢弃此工作

**Detached HEAD：**

1. 作为新分支推送并创建 Pull Request
2. 保持原样（我稍后处理）
3. 丢弃此工作

#### Step 4：执行选择

**选项 1（本地合并）：**

```bash
# 获取主仓库根目录用于 CWD 安全（Bug #238 修复）
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"

# 先合并，在移除任何东西之前验证成功
git checkout <base-branch>
git pull
git merge <feature-branch>
<run tests>

# 只有合并成功后：移除 worktree，然后删除分支（Bug #999 修复）
git worktree remove "$WORKTREE_PATH"  # 仅当 superpowers 拥有它
git branch -d <feature-branch>
```

顺序至关重要：合并 → 验证 → 移除 worktree → 删除分支。旧技能在移除 worktree 之前删除分支（这会失败，因为 worktree 仍引用该分支）。先移除 worktree 的简单修复也是错的——如果合并随后失败，工作目录就没了，变更丢失。

**选项 2（创建 PR）：**

推送分支，创建 PR。不要清理 worktree——用户需要它进行 PR 迭代。（Bug #940 修复：移除矛盾的"Then: Cleanup worktree"文字。）

**选项 3（保持原样）：** 无动作。

**选项 4（丢弃）：** 要求键入"discard"确认。然后移除 worktree（如果 superpowers 拥有它），强制删除分支。

#### Step 5：清理（更新）

```
if GIT_DIR == GIT_COMMON:
    # 正常仓库，无 worktree 需清理
    done

if worktree path is under .worktrees/ or worktrees/:
    # Superpowers 创建了它——我们拥有清理
    cd to main repo root       # Bug #238 修复
    git worktree remove <path>

else:
    # Harness 创建了它——不碰
    # 如果平台提供工作区退出工具，使用它
    # 否则，将 worktree 保留在原位
```

清理仅对选项 1 和 4 运行。选项 2 和 3 总是保留 worktree。（Bug #940 修复。）

**陈旧 worktree 修剪：** 任何 `git worktree remove` 之后，运行 `git worktree prune` 作为自愈步骤。Worktree 目录可能被带外删除（例如，通过 harness 清理、手动 `rm` 或 `.claude/` 清理），留下陈旧注册导致混乱错误。一行，防止静默腐烂。（想法来自 PR #1072。）

### 3. 集成更新

#### `subagent-driven-development` 和 `executing-plans`

两者当前在其集成章节中将 `using-git-worktrees` 列为 REQUIRED。改为：

> `using-git-worktrees` —— 确保隔离工作区（创建一个或验证现有）

技能本身现在处理同意（Step 0.5）和检测（Step 0），因此调用技能不需要门控或提示。

#### `writing-plans`

移除陈旧声称"应在专用 worktree 中运行（由头脑风暴技能创建）"。头脑风暴是设计技能，不创建 worktree。Worktree 提示在执行时通过 `using-git-worktrees` 发生。

### 4. 平台中立的指令文件引用

所有 worktree 相关技能中硬编码 `CLAUDE.md` 的实例替换为：

> "你项目的代理指令文件（CLAUDE.md、GEMINI.md、AGENTS.md、.cursorrules 或等效文件）"

这适用于 Step 1b 中的目录偏好检查。

## Bug 修复（捆绑）

| Bug | 问题 | 修复 | 位置 |
|-----|---------|-----|----------|
| #940 | 选项 2 文字说"Then: Cleanup worktree (Step 5)"但快速参考说保留它。Step 5 说"对于选项 1、2、4"但常见错误说"仅选项 1 和 4"。 | 从选项 2 移除清理。Step 5 仅适用于选项 1 和 4。 | finishing SKILL.md |
| #999 | 选项 1 在移除 worktree 之前删除分支。`git branch -d` 可能失败，因为 worktree 仍引用该分支。 | 重新排序为：合并 → 验证测试 → 移除 worktree → 删除分支。合并必须成功才能移除任何东西。 | finishing SKILL.md |
| #238 | 如果 CWD 在被移除的 worktree 内，`git worktree remove` 会静默失败。 | 添加 CWD 守卫：在 `git worktree remove` 之前 `cd` 到主仓库根目录。 | finishing SKILL.md |

## 已解决问题

| Issue | 解决方案 |
|-------|-----------|
| #940 | 直接修复（Bug #940） |
| #991 | Step 0.5 中的可选同意 |
| #918 | Step 0 检测 + Step 1.5 finishing 检测 |
| #1009 | 由 Step 1a 解决——代理使用原生工具（例如 `EnterWorktree`），在 harness 原生路径创建。取决于 Step 1a 工作；见风险。 |
| #999 | 直接修复（Bug #999） |
| #238 | 直接修复（Bug #238） |
| #1049 | 平台中立指令文件引用 |
| #279 | 由检测并延迟解决——原生路径被尊重，因为我们不覆盖它们 |
| #574 | **延期。** 此规格不触碰 bug 所在的头脑风暴技能。完整修复（向头脑风暴清单添加 worktree 步骤）是 Phase 4。 |

## 风险

### Step 1a 是承重假设 —— 已解决

Step 1a——代理偏好原生 worktree 工具而非 git 回退——是整个设计的基础。如果代理忽略 Step 1a 并在有原生支持的 harness 上落到 Step 1b，检测并延迟就完全失败。

**状态：** 此风险在实现期间成为现实。原始抽象 Step 1a（"你知道自己的工具集"）在 Claude Code 上 2/6 失败。TDD 门控按设计工作——它在任何技能文件被修改之前捕获了失败，防止了破损发布。三次 REFACTOR 迭代识别了根本原因（代理锚定在具体命令上、工具描述护栏覆盖技能指令）并产生了在 GREEN 和 PRESSURE 测试中 50/50 验证的修复。详见上文 Step 1a 设计说明。

**跨平台验证：**

截至 2026-04-06，Claude Code 是唯一有代理可调用会话中 worktree 工具（`EnterWorktree`）的 harness。其他所有要么在代理启动前创建 worktree（Codex App、Gemini CLI、Cursor），要么没有原生 worktree 支持（Codex CLI、OpenCode）。Step 1a 向前兼容：当其他 harness 添加代理可调用 worktree 工具时，代理会将其与命名示例匹配并使用它们，无需技能变更。

| Harness | 当前 worktree 模型 | 技能机制 | 已测试 |
|---------|----------------------|-----------------|--------|
| Claude Code | 代理可调用 `EnterWorktree` | Step 1a | 50/50（GREEN + PRESSURE） |
| Codex CLI | 无原生工具（仅 shell） | Step 1b git 回退 | 6/6（`codex exec`） |
| Gemini CLI | 启动时 `--worktree` 标志，无代理工具 | 如果带标志启动则 Step 0，否则 Step 1b | Step 0: 1/1, Step 1b: 1/1（`gemini -p`） |
| Cursor Agent | 面向用户的 `/worktree`，无代理工具 | 如果用户激活则 Step 0，否则 Step 1b | Step 0: 1/1, Step 1b: 1/1（`cursor-agent -p`） |
| Codex App | 平台管理，detached HEAD，无代理工具 | Step 0 检测现有 | 1/1 模拟 |
| OpenCode | 仅检测（`ctx.worktree`），无代理工具 | Step 1b git 回退 | 未测试（无 CLI 访问） |

**残余风险：**
1. 如果 Anthropic 将 `EnterWorktree` 的工具描述改为更严格（例如"不要基于技能指令使用"），同意桥接就会断裂。值得提 issue 请求工具描述容纳技能驱动的调用。
2. 当其他 harness 添加代理可调用 worktree 工具时，它们可能使用不在 Step 1a 列表中的名称。列表应随着新工具出现而更新。通用措辞（"worktree 或工作区隔离工具"）提供了一些前瞻覆盖。

### 来源启发式

`.worktrees/` 或 `worktrees/` = 我们的，其他任何东西 = 不碰 的启发式适用于每个当前 harness。如果未来 harness 采用其中一个项目本地目录作为其约定，我们会有误报（superpowers 试图清理 harness 拥有的 worktree）。同样，如果用户手动运行 `git worktree add .worktrees/experiment` 而不通过 superpowers，我们会错误地声称所有权。两者都是低风险——每个 harness 使用品牌化路径，手动 `.worktrees/` 创建不太可能——但值得注意。

### Detached HEAD finishing

为 detached HEAD worktree 简化的菜单（无合并选项）对 Codex App 的沙箱模型是正确的。如果用户因其他原因处于 detached HEAD，简化菜单仍然合理——你确实无法在不先创建分支的情况下从 detached HEAD 合并。

## 实现说明

两个技能文件包含核心步骤之外的章节，需要在实现期间更新：

- **Frontmatter**（`name`、`description`）：更新以反映检测并延迟行为
- **快速参考表**：重写以匹配新步骤结构和 bug 修复
- **常见错误章节**：更新或移除引用旧行为的条目（例如，"Skip CLAUDE.md check"现在错了）
- **红旗章节**：更新以反映新优先级（例如，"当 Step 0 检测到现有隔离时绝不创建 worktree"）
- **集成章节**：更新技能之间的交叉引用

规格描述*什么变更*；实现计划将指定对这些次要章节的精确编辑。

## 未来工作（不在此规格中）

- **Phase 3 剩余：** `$TMPDIR` 目录选项（#666）、缓存和环境继承的设置文档（#299）
- **Phase 4：** 用于路径强制的 PreToolUse 钩子（#1040）、每 worktree 环境约定（#597）、头脑风暴清单 worktree 步骤（#574）、多仓库文档（#710）
