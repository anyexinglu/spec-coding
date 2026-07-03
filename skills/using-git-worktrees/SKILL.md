---
name: using-git-worktrees
description: Use when starting feature work that needs isolation from current workspace or before executing implementation plans - ensures an isolated workspace exists via native tools or git worktree fallback
---

# 使用 Git Worktree

## 概述

确保工作在隔离的工作空间中进行。优先使用平台原生的 worktree 工具。仅在没有原生工具可用时才回退到手动 git worktree。

**核心原则：** 先检测已有隔离。然后使用原生工具。然后回退到 git。永远不要与 harness 对抗。

**开始时宣布：** "我正在使用 using-git-worktrees skill 来设置隔离的工作空间。"

## 步骤 0：检测已有隔离

**在创建任何东西之前，检查你是否已在隔离的工作空间中。**

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
BRANCH=$(git branch --show-current)
```

**子模块守卫：** 在 git 子模块内部 `GIT_DIR != GIT_COMMON` 也为真。在得出"已在 worktree 中"的结论之前，验证你不在子模块中：

```bash
# If this returns a path, you're in a submodule, not a worktree — treat as normal repo
git rev-parse --show-superproject-working-tree 2>/dev/null
```

**如果 `GIT_DIR != GIT_COMMON`（且不是子模块）：** 你已在一个链接的 worktree 中。跳到步骤 2（项目设置）。不要创建另一个 worktree。

按 branch 状态报告：
- 在 branch 上："已在隔离的工作空间 `<path>` 中，位于 branch `<name>`。"
- detached HEAD："已在隔离的工作空间 `<path>` 中（detached HEAD，外部管理）。完成时需要创建 branch。"

**如果 `GIT_DIR == GIT_COMMON`（或在子模块中）：** 你在普通仓库 checkout 中。

用户是否已在你的指令中表明其 worktree 偏好？如果没有，在创建 worktree 之前征求同意：

> "你想让我设置一个隔离的 worktree 吗？它会保护你当前的 branch 免受变更。"

遵循任何已声明的偏好，无需询问。如果用户拒绝同意，就地工作并跳到步骤 2。

## 步骤 1：创建隔离的工作空间

**你有两种机制。按此顺序尝试。**

### 1a. 原生 Worktree 工具（首选）

用户已要求隔离的工作空间（步骤 0 同意）。你已有创建 worktree 的方式吗？它可能是一个名为 `EnterWorktree`、`WorktreeCreate` 的工具，一个 `/worktree` 命令，或一个 `--worktree` 标志。如果有，使用它并跳到步骤 2。

原生工具自动处理目录放置、branch 创建和清理。当你有原生工具时使用 `git worktree add` 会创建你的 harness 无法看到或管理的幻影状态。

仅在你没有原生 worktree 工具可用时才进入步骤 1b。

### 1b. Git Worktree 回退

**仅当步骤 1a 不适用时使用** ——你没有原生 worktree 工具可用。使用 git 手动创建 worktree。

#### 目录选择

按此优先级顺序遵循。显式用户偏好总是胜过观察到的文件系统状态。

1. **检查你的指令中是否有已声明的 worktree 目录偏好。** 如果用户已经指定了一个，使用它而不再询问。

2. **检查已有的项目本地 worktree 目录：**
   ```bash
   ls -d .worktrees 2>/dev/null     # Preferred (hidden)
   ls -d worktrees 2>/dev/null      # Alternative
   ```
   如果找到，使用它。如果两者都存在，`.worktrees` 胜出。

3. **如果没有其他指导可用**，默认在项目根目录使用 `.worktrees/`。

#### 安全验证（仅项目本地目录）

**必须在创建 worktree 之前验证目录被忽略：**

```bash
git check-ignore -q .worktrees 2>/dev/null || git check-ignore -q worktrees 2>/dev/null
```

**如果未被忽略：** 添加到 .gitignore，commit 变更，然后继续。

**为什么关键：** 防止意外将 worktree 内容 commit 到仓库。

#### 创建 Worktree

```bash
# Determine path based on chosen location
path="$LOCATION/$BRANCH_NAME"

git worktree add "$path" -b "$BRANCH_NAME"
cd "$path"
```

**沙箱回退：** 如果 `git worktree add` 因权限错误失败（沙箱拒绝），告诉用户沙箱阻止了 worktree 创建，你改为在当前目录工作。然后就地运行设置和基线测试。

## 步骤 2：项目设置

自动检测并运行适当的设置：

```bash
# Node.js
if [ -f package.json ]; then npm install; fi

# Rust
if [ -f Cargo.toml ]; then cargo build; fi

# Python
if [ -f requirements.txt ]; then pip install -r requirements.txt; fi
if [ -f pyproject.toml ]; then poetry install; fi

# Go
if [ -f go.mod ]; then go mod download; fi
```

## 步骤 3：验证干净基线

运行测试确保工作空间从干净状态开始：

```bash
# Use project-appropriate command
npm test / cargo test / pytest / go test ./...
```

**如果测试失败：** 报告失败，询问是继续还是调查。

**如果测试通过：** 报告就绪。

### 报告

```
Worktree ready at <full-path>
Tests passing (<N> tests, 0 failures)
Ready to implement <feature-name>
```

## 快速参考

| 情况 | 行动 |
|-----------|--------|
| 已在链接的 worktree 中 | 跳过创建（步骤 0） |
| 在子模块中 | 当作普通仓库（步骤 0 守卫） |
| 有原生 worktree 工具 | 使用它（步骤 1a） |
| 无原生工具 | Git worktree 回退（步骤 1b） |
| `.worktrees/` 存在 | 使用它（验证被忽略） |
| `worktrees/` 存在 | 使用它（验证被忽略） |
| 两者都存在 | 使用 `.worktrees/` |
| 两者都不存在 | 检查指令文件，然后默认 `.worktrees/` |
| 目录未被忽略 | 添加到 .gitignore + commit |
| 创建时权限错误 | 沙箱回退，就地工作 |
| 基线测试失败 | 报告失败 + 询问 |
| 无 package.json/Cargo.toml | 跳过依赖安装 |

## 常见错误

### 与 harness 对抗

- **问题：** 当平台已提供隔离时使用 `git worktree add`
- **修复：** 步骤 0 检测已有隔离。步骤 1a 委托给原生工具。

### 跳过检测

- **问题：** 在已有 worktree 内部创建嵌套 worktree
- **修复：** 总是在创建任何东西之前运行步骤 0

### 跳过忽略验证

- **问题：** Worktree 内容被追踪，污染 git status
- **修复：** 在创建项目本地 worktree 之前总是使用 `git check-ignore`

### 假设目录位置

- **问题：** 造成不一致，违反项目约定
- **修复：** 遵循优先级：显式指令 > 已有项目本地目录 > 默认

### 带着失败测试继续

- **问题：** 无法区分新 bug 和已有问题
- **修复：** 报告失败，获取明确许可再继续

## 红旗

**绝不：**
- 当步骤 0 检测到已有隔离时创建 worktree
- 当你有原生 worktree 工具（例如 `EnterWorktree`）时使用 `git worktree add`。这是第 1 号错误——如果你有它，就使用它。
- 通过直接跳到步骤 1b 的 git 命令来跳过步骤 1a
- 在不验证被忽略的情况下创建 worktree（项目本地）
- 跳过基线测试验证
- 在不询问的情况下带着失败测试继续

**总是：**
- 先运行步骤 0 检测
- 优先使用原生工具而非 git 回退
- 遵循目录优先级：显式指令 > 已有项目本地目录 > 默认
- 对项目本地目录验证被忽略
- 自动检测并运行项目设置
- 验证干净的测试基线
