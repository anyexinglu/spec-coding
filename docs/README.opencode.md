# Superpowers for OpenCode

使用 Superpowers 配合 [OpenCode.ai](https://opencode.ai) 的完整指南。

## 安装

将 superpowers 添加到你的 `opencode.json`（全局或项目级）的 `plugin` 数组中：

```json
{
  "plugin": ["superpowers@git+https://github.com/obra/superpowers.git"]
}
```

重启 OpenCode。plugin 会通过 OpenCode 的 plugin 管理器安装并注册所有 skill。

验证方式：询问 "Tell me about your superpowers"

OpenCode 使用其自带的 plugin 安装机制。如果你同时使用 Claude Code、Codex 或其他 harness，请分别为每一个单独安装 Superpowers。

### 从旧的基于 symlink 的安装迁移

如果你之前是通过 `git clone` 和 symlink 安装的 superpowers，请先移除旧的安装：

```bash
# Remove old symlinks
rm -f ~/.config/opencode/plugins/superpowers.js
rm -rf ~/.config/opencode/skills/superpowers

# Optionally remove the cloned repo
rm -rf ~/.config/opencode/superpowers

# Remove skills.paths from opencode.json if you added one for superpowers
```

然后按照上面的安装步骤操作。

## 用法

### 查找 skill

使用 OpenCode 原生的 `skill` 工具列出所有可用 skill：

```
use skill tool to list skills
```

### 加载一个 skill

```
use skill tool to load brainstorming
```

### 个人 skill

在 `~/.config/opencode/skills/` 目录下创建你自己的 skill：

```bash
mkdir -p ~/.config/opencode/skills/my-skill
```

创建 `~/.config/opencode/skills/my-skill/SKILL.md`：

```markdown
---
name: my-skill
description: Use when [condition] - [what it does]
---

# My Skill

[Your skill content here]
```

### 项目 skill

在项目内的 `.opencode/skills/` 目录下创建项目专属 skill。

**Skill 优先级：** 项目 skill > 个人 skill > Superpowers skill

## 更新

OpenCode 通过 git-backed package spec 安装 Superpowers。某些 OpenCode 和 Bun 版本会将解析到的 git 依赖固定在 lockfile 或缓存中，因此重启可能不会拉取到最新的 Superpowers commit。如果更新未生效，请清除 OpenCode 的 package 缓存或重新安装 plugin。

如需固定到某个版本，使用 branch 或 tag：

```json
{
  "plugin": ["superpowers@git+https://github.com/obra/superpowers.git#v5.0.3"]
}
```

## 工作原理

plugin 做两件事：

1. **注入 bootstrap 上下文**——通过 `experimental.chat.messages.transform` hook，为每次对话添加 superpowers 感知。
2. **注册 skill 目录**——通过 `config` hook，让 OpenCode 无需 symlink 或手动配置即可发现所有 superpowers skill。

### 工具映射

skill 以动作来表述，而不绑定任何特定运行时的工具名。在 OpenCode 上这些动作解析为：

- "Create a todo" / "mark complete in todo list" → `todowrite`
- `Subagent (general-purpose):` 模板 → OpenCode 的 `task` 工具，传入 `subagent_type: "general"`（或 `"explore"` 用于代码库探索）
- "Invoke a skill" → OpenCode 原生的 `skill` 工具
- "Read a file" → `read`
- "Create a file" / "edit a file" / "delete a file" → `apply_patch`
- "Run a shell command" → `bash`
- "Search file contents" / "find files by name" → `grep`、`glob`
- "Fetch a URL" → `webfetch`

（已对照已安装的 OpenCode CLI 工具清单验证。）

## 故障排查

### plugin 未加载

1. 检查 OpenCode 日志：`opencode run --print-logs "hello" 2>&1 | grep -i superpowers`
2. 确认 `opencode.json` 中的 plugin 行配置正确
3. 确保你运行的是较新版本的 OpenCode

### Windows 安装问题

某些 Windows OpenCode build 在 git-backed plugin spec 上存在上游安装器问题，包括 `git+https` URL 的缓存路径问题，以及 Bun 在普通终端能正常使用 `git.exe` 却找不到的问题。如果 OpenCode 无法安装 plugin，请尝试用系统 npm 安装，并让 OpenCode 指向本地 package：

```powershell
npm install superpowers@git+https://github.com/obra/superpowers.git --prefix "$HOME\.config\opencode"
```

然后在 `opencode.json` 中使用已安装的 package 路径：

```json
{
  "plugin": ["~/.config/opencode/node_modules/superpowers"]
}
```

### 找不到 skill

1. 使用 OpenCode 的 `skill` 工具列出可用 skill
2. 检查 plugin 是否正在加载（见上文）
3. 每个 skill 都需要一个带有效 YAML frontmatter 的 `SKILL.md` 文件

### bootstrap 未出现

1. 检查 OpenCode 版本是否支持 `experimental.chat.messages.transform` hook
2. 修改配置后重启 OpenCode

## 获取帮助

- 提交 issue：https://github.com/obra/superpowers/issues
- 主文档：https://github.com/obra/superpowers
- OpenCode 文档：https://opencode.ai/docs/
