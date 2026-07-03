# OpenCode 支持设计

**日期：** 2025-11-22
**作者：** Bot & Jesse
**状态：** 设计完成，等待实现

## 概述

使用原生 OpenCode plugin 架构为 OpenCode.ai 添加完整 superpowers 支持，与现有 Codex 实现共享核心功能。

## 背景

OpenCode.ai 是一个类似 Claude Code 和 Codex 的编码 agent。之前将 superpowers 移植到 OpenCode 的尝试（PR #93、PR #116）采用文件拷贝方式。本设计采用不同方法：使用 OpenCode 的 JavaScript/TypeScript plugin 系统构建原生 OpenCode plugin，同时与 Codex 实现共享代码。

### 平台之间的关键差异

- **Claude Code**：Anthropic 原生 plugin 系统 + 基于文件的 skill
- **Codex**：无 plugin 系统 → bootstrap markdown + CLI 脚本
- **OpenCode**：JavaScript/TypeScript plugin，带事件 hook 和自定义工具 API

### OpenCode 的 agent 系统

- **主 agent**：Build（默认，完全访问）和 Plan（受限，只读）
- **Subagent**：General（研究、搜索、多步任务）
- **调用**：由主 agent 自动分派，或手动 `@mention` 语法
- **配置**：在 `opencode.json` 或 `~/.config/opencode/agent/` 中自定义 agent

## 架构

### 高层结构

1. **共享核心模块**（`lib/skills-core.js`）
   - 公共 skill 发现和解析逻辑
   - 被 Codex 和 OpenCode 实现共同使用

2. **平台专属包装器**
   - Codex：CLI 脚本（`.codex/superpowers-codex`）
   - OpenCode：plugin 模块（`.opencode/plugin/superpowers.js`）

3. **Skill 目录**
   - 核心：`~/.config/opencode/superpowers/skills/`（或安装位置）
   - 个人：`~/.config/opencode/skills/`（遮蔽核心 skill）

### 代码复用策略

从 `.codex/superpowers-codex` 抽取公共功能到共享模块：

```javascript
// lib/skills-core.js
module.exports = {
  extractFrontmatter(filePath),      // Parse name + description from YAML
  findSkillsInDir(dir, maxDepth),    // Recursive SKILL.md discovery
  findAllSkills(dirs),                // Scan multiple directories
  resolveSkillPath(skillName, dirs), // Handle shadowing (personal > core)
  checkForUpdates(repoDir)           // Git fetch/status check
};
```

### Skill frontmatter 格式

当前格式（无 `when_to_use` 字段）：

```yaml
---
name: skill-name
description: Use when [condition] - [what it does]; [additional context]
---
```

## OpenCode plugin 实现

### 自定义工具

**工具 1：`use_skill`**

加载特定 skill 的内容到对话中（等价于 Claude 的 Skill 工具）。

```javascript
{
  name: 'use_skill',
  description: 'Load and read a specific skill to guide your work',
  schema: z.object({
    skill_name: z.string().describe('Name of skill (e.g., "superpowers:brainstorming")')
  }),
  execute: async ({ skill_name }) => {
    const { skillPath, content, frontmatter } = resolveAndReadSkill(skill_name);
    const skillDir = path.dirname(skillPath);

    return `# ${frontmatter.name}
# ${frontmatter.description}
# Supporting tools and docs are in ${skillDir}
# ============================================

${content}`;
  }
}
```

**工具 2：`find_skills`**

列出所有可用 skill 及其元数据。

```javascript
{
  name: 'find_skills',
  description: 'List all available skills',
  schema: z.object({}),
  execute: async () => {
    const skills = discoverAllSkills();
    return skills.map(s =>
      `${s.namespace}:${s.name}
  ${s.description}
  Directory: ${s.directory}
`).join('\n');
  }
}
```

### 会话启动 hook

当新会话启动时（`session.started` 事件）：

1. **注入 using-superpowers 内容**
   - using-superpowers skill 的完整内容
   - 确立强制工作流

2. **自动运行 find_skills**
   - 预先展示完整可用 skill 列表
   - 为每个 skill 包含 skill 目录

3. **注入工具映射说明**
   ```markdown
   **Tool Mapping for OpenCode:**
   When skills reference tools you don't have, substitute:
   - `TodoWrite` → `update_plan`
   - `Task` with subagents → Use OpenCode subagent system (@mention)
   - `Skill` tool → `use_skill` custom tool
   - Read, Write, Edit, Bash → Your native equivalents

   **Skill directories contain:**
   - Supporting scripts (run with bash)
   - Additional documentation (read with read tool)
   - Utilities specific to that skill
   ```

4. **检查更新**（非阻塞）
   - 带超时的快速 git fetch
   - 有更新时通知

### Plugin 结构

```javascript
// .opencode/plugin/superpowers.js
const skillsCore = require('../../lib/skills-core');
const path = require('path');
const fs = require('fs');
const { z } = require('zod');

export const SuperpowersPlugin = async ({ client, directory, $ }) => {
  const superpowersDir = path.join(process.env.HOME, '.config/opencode/superpowers');
  const personalDir = path.join(process.env.HOME, '.config/opencode/skills');

  return {
    'session.started': async () => {
      const usingSuperpowers = await readSkill('using-superpowers');
      const skillsList = await findAllSkills();
      const toolMapping = getToolMappingInstructions();

      return {
        context: `${usingSuperpowers}\n\n${skillsList}\n\n${toolMapping}`
      };
    },

    tools: [
      {
        name: 'use_skill',
        description: 'Load and read a specific skill',
        schema: z.object({
          skill_name: z.string()
        }),
        execute: async ({ skill_name }) => {
          // Implementation using skillsCore
        }
      },
      {
        name: 'find_skills',
        description: 'List all available skills',
        schema: z.object({}),
        execute: async () => {
          // Implementation using skillsCore
        }
      }
    ]
  };
};
```

## 文件结构

```
superpowers/
├── lib/
│   └── skills-core.js           # NEW: Shared skill logic
├── .codex/
│   ├── superpowers-codex        # UPDATED: Use skills-core
│   ├── superpowers-bootstrap.md
│   └── INSTALL.md
├── .opencode/
│   ├── plugin/
│   │   └── superpowers.js       # NEW: OpenCode plugin
│   └── INSTALL.md               # NEW: Installation guide
└── skills/                       # Unchanged
```

## 实现 plan

### Phase 1：重构共享核心

1. 创建 `lib/skills-core.js`
   - 从 `.codex/superpowers-codex` 抽取 frontmatter 解析
   - 抽取 skill 发现逻辑
   - 抽取路径解析（含遮蔽）
   - 更新为只用 `name` 和 `description`（无 `when_to_use`）

2. 更新 `.codex/superpowers-codex` 使用共享核心
   - 从 `../lib/skills-core.js` 导入
   - 移除重复代码
   - 保留 CLI 包装器逻辑

3. 测试 Codex 实现仍工作
   - 验证 bootstrap 命令
   - 验证 use-skill 命令
   - 验证 find-skills 命令

### Phase 2：构建 OpenCode plugin

1. 创建 `.opencode/plugin/superpowers.js`
   - 从 `../../lib/skills-core.js` 导入共享核心
   - 实现 plugin 函数
   - 定义自定义工具（use_skill、find_skills）
   - 实现 session.started hook

2. 创建 `.opencode/INSTALL.md`
   - 安装说明
   - 目录设置
   - 配置指引

3. 测试 OpenCode 实现
   - 验证会话启动 bootstrap
   - 验证 use_skill 工具工作
   - 验证 find_skills 工具工作
   - 验证 skill 目录可访问

### Phase 3：文档和打磨

1. 更新 README 加入 OpenCode 支持
2. 将 OpenCode 安装加入主文档
3. 更新 RELEASE-NOTES
4. 测试 Codex 和 OpenCode 都正确工作

## 后续步骤

1. **创建隔离工作空间**（使用 git worktree）
   - 分支：`feature/opencode-support`

2. **在适用处遵循 TDD**
   - 测试共享核心函数
   - 测试 skill 发现和解析
   - 两个平台的集成测试

3. **增量实现**
   - Phase 1：重构共享核心 + 更新 Codex
   - 在继续之前验证 Codex 仍工作
   - Phase 2：构建 OpenCode plugin
   - Phase 3：文档和打磨

4. **测试策略**
   - 用真实 OpenCode 安装做手动测试
   - 验证 skill 加载、目录、脚本工作
   - 并排测试 Codex 和 OpenCode
   - 验证工具映射工作正确

5. **PR 和合并**
   - 创建包含完整实现的 PR
   - 在干净环境测试
   - 合并到 main

## 收益

- **代码复用**：skill 发现/解析的单一事实来源
- **可维护性**：bug 修复同时适用于两个平台
- **可扩展性**：便于添加未来平台（Cursor、Windsurf 等）
- **原生集成**：正确使用 OpenCode 的 plugin 系统
- **一致性**：所有平台相同的 skill 体验
