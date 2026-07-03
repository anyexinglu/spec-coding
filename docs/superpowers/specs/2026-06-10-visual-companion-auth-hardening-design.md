# 视觉伴侣认证加固设计

**日期：** 2026-06-10
**状态：** 待 Drew 审查的草案

## 目标

修复 PR #1720 的头脑风暴视觉伴侣中发现的安全和可靠性缺口，而不改变伴侣的核心工作流或添加运行时依赖。

修复必须测试优先，并必须为以下内容留下清晰的自动化证据：

- 跨源浏览器标签页无法通过搭乘 cookie 注入伴侣事件
- 重启重连工作而不仅依赖浏览器 cookie 行为
- bearer 密钥在引导后不保留在可见 URL 中
- `/files/*` 无法服务内容目录之外的文件
- 未来的同源 vendored UI 库仍工作

## 威胁模型

伴侣为单个头脑风暴会话服务代理生成的本地 UI。重要资产是：

- 从伴侣服务的屏幕内容
- 会话密钥
- `state/events`，代理将其作为用户反馈读取
- 伴侣会话目录下的本地文件

范围内的攻击者：

- 另一个 `localhost` 端口上的恶意浏览器标签页
- 一个能向伴侣发出请求但不应能作为伴侣 UI 认证的浏览器页面
- 当服务器绑定到非回环接口时的直接远程客户端
- 通过 URL 历史记录、referrer 或提交的本地状态的意外泄漏
- 逃逸 `/files/*` 的内容目录符号链接或路径诡计

此修复的范围外：

- 恶意代理编写的屏幕 HTML
- 伴侣屏幕加载的恶意同源 vendored JavaScript

此范围外边界是有意的。伴侣屏幕是代理 UI 面的一部分。它们今天可能使用内联脚本，某天可能使用同源 vendored 库如 Alpine 或 Three.js。针对恶意屏幕 HTML 的保护需要更大的沙箱化 iframe 架构，带窄消息桥；这不是此 PR 加固 pass 的范围。

## 当前失败

自动化和有头浏览器测试在 PR 分支中发现这些失败：

1. 跨源 localhost 页面可以打开 cookie 认证的 WebSocket，并在真实伴侣页面设置 cookie 后向 `state/events` 写入攻击者控制的选择。
2. `/files/*` 服务指向 `content/` 之外的符号链接，包括指向包含密钥 URL 的 `state/server-info` 的符号链接。
3. 会话密钥保留在实际屏幕页面的 URL 中，因此同源屏幕 JavaScript 和意外的 referrer/历史记录可以看到它。
4. 辅助用无密钥的 `ws://host` URL 重连。在有头 Chrome 中，在同端口/同令牌重启后，浏览器停止向重启的服务器提供 cookie，因此打开的标签页停留在墓碑上直到手动重新加载。
5. Shell lint 和生命周期测试需要清理，以便测试 pass 在 Codex 中稳定。

## 设计

### 1. 引导密钥加载

`GET /?key=<token>` 成为引导响应，而非屏幕响应。

当密钥有效时，服务器：

1. 像今天一样设置 HttpOnly 会话 cookie
2. 返回小 HTML 引导页面
3. 引导页面将密钥存储在标签页作用域的 `sessionStorage` 中
4. 引导页面使用 `location.replace('/')` 导航到 `/`

此后，可见屏幕 URL 是裸 `/`，而非 `/?key=...`。

带有效 cookie 的 `GET /` 服务当前屏幕。不带有效 cookie 的 `GET /` 仍返回友好的 403 页面。`GET /?key=<wrong>` 返回 403。

为什么用 `sessionStorage`：辅助需要一个在同端口重启后存活的重连凭证，且不仅依赖 cookie 行为。因为屏幕 HTML 是可信的同源 UI，将密钥存储在标签页作用域存储中对此威胁模型可接受。它实质上比将密钥留在地址栏、历史记录和 referrer 面中更好。

### 2. WebSocket 同源强制

WebSocket 升级必须通过两个检查：

1. 通过查询密钥或 cookie 的有效会话认证
2. 如果存在 `Origin` 头，它必须匹配请求目标 origin

origin 检查应比较：

```text
Origin === "http://" + req.headers.host
```

浏览器攻击者页面示例：

```text
Origin: http://localhost:9999
Host: localhost:58088
```

即使浏览器发送伴侣 cookie，这也必须被拒绝。

合法伴侣页面示例：

```text
Origin: http://localhost:58088
Host: localhost:58088
```

当密钥或 cookie 有效时，这应被接受。

直接非浏览器客户端可能省略 `Origin`；它们仍需要会话密钥。

### 3. 辅助重连凭证

`helper.js` 应从 `sessionStorage` 读取标签页作用域密钥并将其附加到 WebSocket URL：

```text
ws://<host>/?key=<stored-key>
```

如果没有存储的密钥，辅助回退到当前仅 cookie 的 `ws://<host>` 行为。这为已加载的、有有效 cookie 但无存储条目的页面保留兼容性。

### 4. `/files/*` 包含

文件服务器应继续拒绝空名称和点文件。它还必须确保文件是 `CONTENT_DIR` 内的真实常规文件。

使用 realpath 包含作为边界：

- 计算 `realContentDir = fs.realpathSync(CONTENT_DIR)`
- 计算 `realFilePath = fs.realpathSync(filePath)`
- 仅当 `realFilePath` 等于 `realContentDir` 的后代时服务
- 用 404 拒绝符号链接和内容目录之外的任何东西

服务器应继续使用 `path.basename`，因此嵌套路径仍不受支持。

### 5. 泄漏减少头

添加不阻止内联脚本或未来同源 vendored 库的保守头：

```text
Referrer-Policy: no-referrer
Cache-Control: no-store
X-Frame-Options: DENY
Content-Security-Policy: frame-ancestors 'none'
Cross-Origin-Resource-Policy: same-origin
```

此 pass 不添加限制性 `script-src` CSP。伴侣当前注入内联辅助 JavaScript，未来屏幕可能加载同源 vendored 库。

### 6. Gitignore 持久会话状态

将 `.superpowers/` 添加到仓库根 `.gitignore`，以便使用 `--project-dir` 时持久化的伴侣状态和 `.last-token` 不会被意外提交。

### 7. 测试稳定性和 Lint

清理触碰过的 start/stop 脚本中的 shell lint 警告。

更新调用 `start-server.sh --idle-timeout-minutes` 的生命周期测试，使其在 Codex 的 `CODEX_CI` 前台自动检测下不会挂起。当期望脚本返回启动 JSON 时，测试应使用 `--background` 强制后台模式。

## 测试策略

所有行为变更应为 TDD：

1. 编写失败的聚焦测试
2. 运行并确认它因预期原因失败
3. 实现最小修复
4. 重新运行聚焦测试
5. 重新运行完整 brainstorm-server 套件

必需的聚焦回归：

- 有效密钥的 `/` 返回引导，而非屏幕内容
- 引导将密钥存储在 `sessionStorage` 中并剥离 URL
- 仅 cookie 的 `/` 仍服务屏幕内容
- 辅助使用 `sessionStorage` 密钥用于 WebSocket URL
- 同源 cookie WebSocket 打开
- 跨源 cookie WebSocket 被拒绝且不写事件
- 直接密钥 WebSocket 仍无 `Origin` 打开
- `content/` 下指向 `state/server-info` 的符号链接返回 404
- 安全头出现在正常 HTML、引导、403 和文件响应上
- 同端口/同令牌重启可用存储的密钥自动重连认证
- 触碰过的 shell 脚本通过 shell lint
- 生命周期套件在 Codex 下不挂起

## 验收标准

- `cd tests/brainstorm-server && npm test` 反复通过而不挂起。
- 之前从另一个 localhost origin 写入 `attacker-injected` 的安全探针现在无法打开 WebSocket 并保持 `state/events` 不变。
- 符号链接到 `server-info` 的探针返回 404。
- 有头或无头浏览器密钥加载结束于裸 `/` URL，状态丸达到 Connected。
- 同端口/同令牌重启自动重连而无需手动重新加载。
- `scripts/lint-shell.sh` 对触碰过的 shell 脚本通过。

## 延期工作

如果项目后来需要将屏幕 HTML 视为不可信，设计单独的沙箱化 iframe 架构。那应将生成的屏幕隔离在单独 origin 或沙箱化框架上，并仅暴露窄 `postMessage` 桥用于用户选择。不要将其捆绑到此修复中。
