# Superpowers for Kimi Code

使用 Superpowers 配合 [Kimi Code](https://github.com/MoonShotAI/kimi-code) 的完整指南。

## 安装

Superpowers 已上架 Kimi Code 的 plugin marketplace。

打开 plugin 管理器：

```text
/plugins
```

进入 `Marketplace` > `Superpowers` 并安装。

你也可以从本仓库安装：

```text
/plugins install https://github.com/obra/superpowers
```

如需对 `dev` 分支上未发布的版本进行验证，请显式指定该分支：

```text
/plugins install https://github.com/obra/superpowers/tree/dev
```

Kimi Code 将 plugin 修改应用到新会话。安装、更新、启用、禁用或重新加载 plugin 后，请使用 `/new` 开启一个新会话。

## 工作原理

Kimi 的 plugin manifest 位于 `.kimi-plugin/plugin.json`。

该 manifest 做三件事：

1. 将 Kimi Code 指向现有的 `skills/` 目录。
2. 通过 `sessionStart.skill` 在会话开始时加载 `using-superpowers`。
3. 通过 `skillInstructions` 提供 Kimi 专属的工具映射。

Kimi Code 直接从本仓库读取 Superpowers skill。没有复制的 skill、symlink、hook 或额外的运行时依赖。

## 工具映射

skill 以动作来描述，而非硬编码某个运行时的工具名。在 Kimi Code 上这些动作解析为：

- "Ask the user" / "ask clarifying questions" -> `AskUserQuestion`
- "Create a todo" / "mark complete in todo list" -> `TodoList`
- "Dispatch a subagent" -> `Agent`
- "Invoke a skill" -> Kimi Code 原生的 `Skill` 工具
- "Read a file" / "write a file" / "edit a file" -> `Read`、`Write`、`Edit`
- "Run a shell command" -> `Bash`
- "Search file contents" -> `Grep`
- "Find files by path or pattern" -> `Glob`
- "Fetch a URL" -> `FetchURL`
- "Search the web" -> `WebSearch`

## 更新

使用 Kimi Code 的 plugin 管理器：

```text
/plugins
```

选择 Superpowers 并在其中更新。更新后请使用 `/new` 开启一个新会话。

## 故障排查

### plugin 未加载

1. 运行 `/plugins info superpowers` 并检查诊断信息。
2. 确认 plugin 已启用。
3. 安装或更新后使用 `/new` 开启一个新会话。

### 直接从 GitHub 安装使用了旧版本

当存在已发布版本时，Kimi Code 会为裸仓库 URL 安装最新的 GitHub release。如需在下一个 Superpowers release 之前测试未发布的改动，请显式指定分支：

```text
/plugins install https://github.com/obra/superpowers/tree/dev
```

### skill 未触发

1. 确认 `/plugins info superpowers` 显示 plugin 已启用。
2. 使用 `/new` 开启一个新会话。
3. 尝试验收 prompt：`Let's make a react todo list`。正常的安装应该在写代码之前先加载 `brainstorming`。
