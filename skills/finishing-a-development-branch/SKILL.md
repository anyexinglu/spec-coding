---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work - guides completion of development work by presenting structured options for merge, PR, or cleanup
---

# 完成开发分支

## 概述

通过呈现清晰的选项并处理所选工作流，引导完成开发工作。

**核心原则：** 验证测试 → 收尾检查 → 检测环境 → 呈现选项 → 执行选择 → 清理。

**档位跳过：** **瞬时/轻量**简单需求，且当前不在待合并的 feature branch 上时，**不要**调用本 skill，也不要呈现四选项菜单——`verification-before-completion` 后一句交付摘要即可。在 feature branch 上收尾时仍调用本 skill。

**开始时宣布：** "我正在使用 finishing-a-development-branch skill 来完成这项工作。"

## 流程

### 步骤 1：验证测试

**在呈现选项之前，验证测试通过：**

```bash
# Run project's test suite
npm test / cargo test / pytest / go test ./...
```

**如果测试失败：**
```
Tests failing (<N> failures). Must fix before completing:

[Show failures]

Cannot proceed with merge/PR until tests pass.
```

停止。不要继续到步骤 2。

**如果测试通过：** 继续到步骤 1.5。

### 步骤 1.5：收尾检查

**中等及以上档位**（或人类伙伴要求时），在呈现选项之前回答：

- 是否满足验收标准？
- 验证命令是什么，结果是什么？
- 是否有浏览器、截图、trace、日志或 CI 证据？
- 是否存在未解决风险？
- 是否需要更新长期文档、runbook、API 文档或监控说明？
- 是否需要回写 PRD、issue 或 release note？

**复杂（full）档位**额外确认上线 gate（若适用）：preview、灰度、监控、回滚方案是否就绪。

逐项简要汇报。有未解决风险时说明，不要假装完成。

### 步骤 2：检测环境

**在呈现选项之前确定工作空间状态：**

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
```

这决定显示哪个菜单以及清理如何工作：

| 状态 | 菜单 | 清理 |
|-------|------|---------|
| `GIT_DIR == GIT_COMMON`（普通仓库） | 标准 4 选项 | 无 worktree 需要清理 |
| `GIT_DIR != GIT_COMMON`，命名 branch | 标准 4 选项 | 基于来源（见步骤 6） |
| `GIT_DIR != GIT_COMMON`，detached HEAD | 简化 3 选项（无 merge） | 无清理（外部管理） |

### 步骤 3：确定 base branch

```bash
# Try common base branches
git merge-base HEAD main 2>/dev/null || git merge-base HEAD master 2>/dev/null
```

或者询问："这个分支是从 main 分出来的——对吗？"

### 步骤 4：呈现选项

**普通仓库和命名 branch 的 worktree——精确呈现这 4 个选项：**

```
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)
4. Discard this work

Which option?
```

**detached HEAD——精确呈现这 3 个选项：**

```
Implementation complete. You're on a detached HEAD (externally managed workspace).

1. Push as new branch and create a Pull Request
2. Keep as-is (I'll handle it later)
3. Discard this work

Which option?
```

**不要添加解释** ——保持选项简洁。

### 步骤 5：执行选择

#### 选项 1：本地 merge

```bash
# Get main repo root for CWD safety
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"

# Merge first — verify success before removing anything
git checkout <base-branch>
git pull
git merge <feature-branch>

# Verify tests on merged result
<test command>

# Only after merge succeeds: cleanup worktree (Step 6), then delete branch
```

然后：清理 worktree（步骤 6），再删除 branch：

```bash
git branch -d <feature-branch>
```

#### 选项 2：push 并创建 PR

```bash
# Push branch
git push -u origin <feature-branch>
```

**不要清理 worktree** ——用户需要它保持活跃以迭代 PR 反馈。

#### 选项 3：保持原样

报告："保留 branch <name>。Worktree 保留在 <path>。"

**不要清理 worktree。**

#### 选项 4：丢弃

**先确认：**
```
This will permanently delete:
- Branch <name>
- All commits: <commit-list>
- Worktree at <path>

Type 'discard' to confirm.
```

等待精确确认。

如果确认：
```bash
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"
```

然后：清理 worktree（步骤 6），再强制删除 branch：
```bash
git branch -D <feature-branch>
```

### 步骤 6：清理工作空间

**仅对选项 1 和 4 运行。** 选项 2 和 3 总是保留 worktree。

```bash
GIT_DIR=$(cd "$(git rev-parse --git-dir)" 2>/dev/null && pwd -P)
GIT_COMMON=$(cd "$(git rev-parse --git-common-dir)" 2>/dev/null && pwd -P)
WORKTREE_PATH=$(git rev-parse --show-toplevel)
```

**如果 `GIT_DIR == GIT_COMMON`：** 普通仓库，无 worktree 需要清理。完成。

**如果 worktree 路径位于 `.worktrees/` 或 `worktrees/` 下：** Superpowers 创建了这个 worktree——我们负责清理。

```bash
MAIN_ROOT=$(git -C "$(git rev-parse --git-common-dir)/.." rev-parse --show-toplevel)
cd "$MAIN_ROOT"
git worktree remove "$WORKTREE_PATH"
git worktree prune  # Self-healing: clean up any stale registrations
```

**否则：** 宿主环境（harness）拥有此工作空间。不要移除它。如果你的平台提供了 workspace-exit 工具，使用它。否则，保留工作空间不动。

## 快速参考

| 选项 | Merge | Push | 保留 Worktree | 清理 Branch |
|--------|-------|------|---------------|----------------|
| 1. 本地 merge | 是 | - | - | 是 |
| 2. 创建 PR | - | 是 | 是 | - |
| 3. 保持原样 | - | - | 是 | - |
| 4. 丢弃 | - | - | - | 是（强制） |

## 常见错误

**跳过测试验证**
- **问题：** Merge 了坏代码，创建了失败的 PR
- **修复：** 总是在提供选项前验证测试

**开放式问题**
- **问题：** "我接下来该做什么？"含义模糊
- **修复：** 精确呈现 4 个结构化选项（detached HEAD 为 3 个）

**为选项 2 清理 worktree**
- **问题：** 移除了用户进行 PR 迭代所需的 worktree
- **修复：** 仅对选项 1 和 4 清理

**在移除 worktree 之前删除 branch**
- **问题：** `git branch -d` 失败，因为 worktree 仍引用该 branch
- **修复：** 先 merge，移除 worktree，再删除 branch

**从 worktree 内部运行 git worktree remove**
- **问题：** 当 CWD 位于被移除的 worktree 内时命令静默失败
- **修复：** 总是在 `git worktree remove` 之前 `cd` 到主仓库根目录

**清理 harness 拥有的 worktree**
- **问题：** 移除 harness 创建的 worktree 会导致幻影状态
- **修复：** 仅清理 `.worktrees/` 或 `worktrees/` 下的 worktree

**丢弃时不确认**
- **问题：** 意外删除工作
- **修复：** 要求键入 "discard" 确认

## 红旗

**绝不：**
- 在测试失败时继续
- 不验证结果就 merge
- 不确认就删除工作
- 未被明确要求就 force-push
- 在确认 merge 成功之前移除 worktree
- 清理不是你创建的 worktree（来源检查）
- 从 worktree 内部运行 `git worktree remove`

**总是：**
- 在提供选项前验证测试
- 在呈现菜单前检测环境
- 精确呈现 4 个选项（detached HEAD 为 3 个）
- 为选项 4 获取键入确认
- 仅对选项 1 和 4 清理 worktree
- 在移除 worktree 前 `cd` 到主仓库根目录
- 在移除后运行 `git worktree prune`
