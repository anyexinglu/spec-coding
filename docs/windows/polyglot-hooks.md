# Claude Code 的跨平台 polyglot hook

Claude Code plugin 需要能在 Windows、macOS 和 Linux 上工作的 hook。本文档描述 `hooks/run-hook.cmd` 中使用的单一通用 dispatcher 模式。

> **权威来源：** `hooks/run-hook.cmd` 是规范实现。当本文档与代码不一致时，以代码为准。

## 问题

Claude Code 通过系统默认 shell 运行 hook 命令：
- **Windows**：CMD.exe
- **macOS/Linux**：bash 或 sh

这带来几个挑战：

1. **脚本执行**：Windows CMD 无法直接执行 `.sh` 文件
2. **路径格式**：Windows 使用反斜杠（`C:\path`），Unix 使用正斜杠（`/path`）
3. **环境变量**：`$VAR` 语法在 CMD 中不工作
4. **`.sh` 自动前置**：Claude Code 在 Windows 上会自动给路径中包含 `.sh` 的命令前置 `bash`——如果脚本有扩展名，这会干扰 dispatcher

## 解决方案：无扩展名脚本 + 单一通用 dispatcher

仓库为所有 hook 使用一个通用的 `run-hook.cmd` dispatcher。Hook 脚本是**无扩展名的**（`session-start`，而不是 `session-start.sh`）。这是刻意为之：它阻止 Claude Code 在 Windows 上的自动检测给 dispatcher 命令前置 `bash` 而破坏它。

### 文件结构

```
hooks/
├── hooks.json          # 通过无扩展名脚本名指向 run-hook.cmd
├── run-hook.cmd        # 跨平台 dispatcher（polyglot 包装器）
└── session-start       # 实际的 hook 逻辑——无扩展名的 bash 脚本
```

### hooks.json

```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|clear|compact",
        "hooks": [
          {
            "type": "command",
            "command": "\"${CLAUDE_PLUGIN_ROOT}/hooks/run-hook.cmd\" session-start",
            "async": false
          }
        ]
      }
    ]
  }
}
```

路径用引号包裹，因为 `${CLAUDE_PLUGIN_ROOT}` 可能包含空格。

## `run-hook.cmd` 高层工作原理

`run-hook.cmd` 是一个 polyglot 脚本：Windows 把第一段当作 batch 命令执行，而 Unix shell 把那段当作 no-op heredoc 跳过、继续往后执行。

不要从本文档复制实现。修改 dispatcher 时直接读 `hooks/run-hook.cmd`，并在之后运行 `tests/hooks/test-session-start.sh`。

### 在 Windows（CMD.exe）上如何工作

1. batch 段校验脚本名并从 dispatcher 自身的位置解析 hook 目录。
2. 它在三个位置尝试 bash：
   - `C:\Program Files\Git\bin\bash.exe`
   - `C:\Program Files (x86)\Git\bin\bash.exe`
   - `PATH` 上的 `bash`（MSYS2、Cygwin 或非默认的 Git 安装）
3. 如果找到 bash，它从 hook 目录运行指定的无扩展名 hook 脚本。
4. 如果未找到 bash，dispatcher 静默 `exit 0`——plugin 仍可工作，只是跳过 hook。
5. `exit /b` 在到达 Unix 段之前停止 CMD。

### 在 Unix（bash/sh）上如何工作

1. `: << 'CMDBLOCK'` 在 no-op 命令上打开一个 heredoc。
2. 整个 CMD batch 段被 heredoc 消费并忽略。
3. `CMDBLOCK` 之后，bash 解析脚本目录并直接 `exec` 指定的无扩展名脚本。

### 关键设计决策

| 决策 | 原因 |
|----------|-----|
| 无扩展名脚本 | 阻止 Claude Code 在 Windows 上对 `.sh` 自动前置干扰 dispatcher 命令 |
| 不加 `-l`（login shell） | 不需要；hook 脚本应自包含，不依赖 login-shell 的 PATH 设置 |
| 不用 `cygpath` | Bash 直接接收 Windows 路径并正确处理；`cygpath` 是旧的 `-c "..."` 调用模式需要的，直接 exec 不需要 |
| 无 bash 时静默退出 | 避免对未安装 Git for Windows 的用户破坏 plugin；hook 上下文注入被优雅跳过 |

## 编写跨平台 hook 脚本

你的 hook 逻辑放在无扩展名的脚本文件中。一些可移植的模式：

### 推荐
- 尽可能使用纯 bash 内建
- 使用 `$(command)` 而非反引号
- 给所有变量扩展加引号：`"$VAR"`

### 避免
- 依赖 PATH 相关的工具而无后备（hook 不带 `-l` 运行，因此 login-shell 的 PATH 未设置）
- 给脚本加 `.sh` 扩展名——这会触发 Claude Code 在 Windows 上的自动前置

### 示例：不依赖外部工具的 JSON 转义

```bash
escape_for_json() {
    local input="$1"
    local output=""
    local i char
    for (( i=0; i<${#input}; i++ )); do
        char="${input:$i:1}"
        case "$char" in
            $'\\') output+='\\' ;;
            '"') output+='\"' ;;
            $'\n') output+='\n' ;;
            $'\r') output+='\r' ;;
            $'\t') output+='\t' ;;
            *) output+="$char" ;;
        esac
    done
    printf '%s' "$output"
}
```

## 故障排查

### "bash is not recognized"

CMD 在 dispatcher 尝试的三个位置都找不到 bash。dispatcher 静默退出（0）而非报错，因此 hook 被跳过。请将 Git for Windows 安装到标准路径，或确保 `bash` 在 `PATH` 上。

### hook 在 Unix 上运行但在 Windows 上无效果

检查 `hooks.json` 中的脚本文件名是否**无扩展名**。形如 `run-hook.cmd session-start.sh` 的命令可能触发 Claude Code 的 `.sh` 自动检测，绕过预期的 CMD dispatcher 路径，或者只是去运行一个不存在的 `session-start.sh` 脚本。

### hook 完全不触发

确认 `hooks.json` 中的 `matcher` 与你的 harness 发出的事件类型匹配。Claude Code 使用 `startup|clear|compact`；Cursor 使用 `sessionStart`。Cursor 的变体见 `hooks-cursor.json`。

## 相关 issue

- [anthropics/claude-code#9758](https://github.com/anthropics/claude-code/issues/9758)——`.sh` 脚本在 Windows 上被编辑器打开
- [anthropics/claude-code#3417](https://github.com/anthropics/claude-code/issues/3417)——hook 在 Windows 上不工作
