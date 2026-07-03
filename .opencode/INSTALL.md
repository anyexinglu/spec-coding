# 为 OpenCode 安装 Superpowers

## 前置条件

- 已安装 [OpenCode.ai](https://opencode.ai)

## 安装

将 superpowers 添加到你的 `opencode.json`（全局或项目级）的 `plugin` 数组中：

```json
{
  "plugin": ["superpowers@git+https://github.com/obra/superpowers.git"]
}
```

重启 OpenCode。plugin 会通过 OpenCode 的 plugin 管理器安装并注册所有 skill。

验证方式：询问"Tell me about your superpowers"

OpenCode 使用自带的 plugin 安装机制。如果你同时还使用 Claude Code、Codex 或其他 harness，请为每一个分别安装 Superpowers。

## 从旧的基于 symlink 的安装迁移

如果你此前是通过 `git clone` 和 symlink 安装的 superpowers，请先移除旧的安装：

```bash
# 移除旧的 symlink
rm -f ~/.config/opencode/plugins/superpowers.js
rm -rf ~/.config/opencode/skills/superpowers

# 可选：移除克隆的仓库
rm -rf ~/.config/opencode/superpowers

# 如果你曾为 superpowers 在 opencode.json 中添加过 skills.paths，请一并移除
```

然后按上面的安装步骤操作。

## 使用

使用 OpenCode 原生的 `skill` 工具：

```
use skill tool to list skills
use skill tool to load brainstorming
```

## 更新

OpenCode 通过基于 git 的 package spec 安装 Superpowers。某些 OpenCode 和 Bun 版本会将解析后的 git 依赖固定在 lockfile 或缓存中，因此重启可能不会拉取到最新的 Superpowers commit。如果更新未出现，请清除 OpenCode 的 package 缓存或重新安装 plugin。

如需固定到某个版本：

```json
{
  "plugin": ["superpowers@git+https://github.com/obra/superpowers.git#v5.0.3"]
}
```

## 故障排查

### Plugin 未加载

1. 检查日志：`opencode run --print-logs "hello" 2>&1 | grep -i superpowers`
2. 核实 `opencode.json` 中的 plugin 行
3. 确保你运行的是较新版本的 OpenCode

### Windows 安装问题

某些 Windows OpenCode 版本在处理基于 git 的 plugin spec 时存在上游安装器问题，包括 `git+https` URL 的缓存路径问题，以及 Bun 在普通终端中可正常使用 `git.exe` 却无法找到它的问题。如果 OpenCode 无法安装该 plugin，请尝试用系统 npm 安装，并让 OpenCode 指向本地 package：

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

1. 使用 `skill` 工具列出已发现的 skill
2. 检查 plugin 是否已加载（见上文）

### 工具映射

skill 以动作表达（"create a todo"、"dispatch a subagent"、"read a file"）。在 OpenCode 中它们解析为：

- "Create a todo" / "mark complete in todo list" → `todowrite`
- `Subagent (general-purpose):` 模板 → `task` 工具，使用 `subagent_type: "general"`（或代码库探索用 `"explore"`）
- "Invoke a skill" → OpenCode 原生的 `skill` 工具
- "Read a file" → `read`
- "Create a file" / "edit a file" / "delete a file" → `apply_patch`
- "Run a shell command" → `bash`
- "Search file contents" / "find files by name" → `grep`、`glob`
- "Fetch a URL" → `webfetch`

## 获取帮助

- 提交 issue：https://github.com/obra/superpowers/issues
- 完整文档：https://github.com/obra/superpowers/blob/main/docs/README.opencode.md
