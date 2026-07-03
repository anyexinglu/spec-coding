# 视觉伴侣最终加固修复设计

**日期：** 2026-06-11
**状态：** 待 Drew 审查的草案

## 目标

完成 PR #1720 视觉伴侣加固 pass，使分支准备好供
Jesse 审查，具有干净的安全行为、确定性测试，以及一个仅包含伴侣工作的 PR diff。

这是现有认证加固设计之上的修复。它不应重新设计伴侣或扩展功能面。

## 背景

之前的加固 pass 添加了密钥会话、同源 WebSocket 检查、URL 密钥剥离、`/files/*` 包含、泄漏减少头、IPv6 URL 格式化、Windows 生命周期覆盖和 PR 证据更新。

最终审查 pass 发现五个遗留问题：

1. 根 `GET /` 屏幕选择路径仍可能服务 `content/` 下指向内容目录之外的符号链接或硬链接。
2. 当首选端口被占用时，回退服务器可能复用持久化的 `.last-token`，创建两个使用相同 bearer 密钥的实时同项目伴侣服务器。
3. 当强所有权证明不可用时，`stop-server.sh` 可能向无关的 `node server.cjs` 进程发信号。
4. 某些测试可能针对错误的回退进程通过、在失败时泄漏后台进程，或在类 Windows 主机上假设符号链接支持。
5. PR 当前冲突，因为分支包含一个之前单独处理的较旧 `evals` 子模块升级。

## 非目标

- 此 pass 不添加 HTTPS 隧道或 `wss://` origin 语义。
- 不实现退出、自由文本或对比辅助伴侣功能。
- 不 vendor Alpine、Three.js 或任何其他 JavaScript 库。
- 不尝试沙箱化恶意代理编写的屏幕 HTML。
- 除非 Drew 显式批准该权衡，否则不为陈旧的 stop-server PID 文件添加向后兼容。

## 继承的安全不变量

此修复保留已设计和实现的认证加固：

- `.last-token` 和 `state/server-info` 保持敏感的仅所有者状态。
- 回退令牌可能出现在启动 JSON 和 `state/server-info` 中，但不得写入 `.last-token`。
- Cookie 保持按端口命名、`HttpOnly`、`SameSite=Strict`、作用域为 `/`。
- WebSocket 升级仍需要有效密钥或 cookie。
- 当浏览器提供 `Origin` 头时，WebSocket `Origin` 检查保持强制执行。
- 直接无 `Origin` 客户端仅在携带会话密钥时保持允许。
- 生成的同源屏幕 JavaScript 和未来的同源 vendored 库是可信的。沙箱化恶意屏幕 HTML 保持延期。

## 设计

### 1. 重新变基到当前 `dev`

在实现工作之前将 `brainstorming-companion` 重新变基到当前 `origin/dev`。通过采用 `dev` 解决 `evals` 子模块冲突。

重新变基之后：

- `evals` 不得出现在 PR diff 中。
- PR #1720 仍可提及在别处运行的评估证据，但必须包含确切的外部证据：评估仓库提交、场景路径、命令、结果工件路径或 id，以及 RED/GREEN 结果。
- PR 正文不得暗示 evals 子模块升级是此 PR 的一部分。
- 任何暗示包含子模块升级的早期 PR 正文文本或评论必须被最终 PR 正文证据取代。

### 2. 根屏幕包含

根屏幕路由必须使用与 `/files/*` 相同的包含边界。

`getNewestScreen()` 应忽略任何未通过"内容目录内常规文件"守卫的 `.html` 候选。该守卫必须解析真实路径并确保服务的文件在 `CONTENT_DIR` 内。它还必须通过在平台报告链接计数时拒绝链接计数不正好为一的文件来保留现有的硬链接保护。

预期行为：

- `content/` 下指向 `content/` 之外的符号链接被忽略。
- 当 `fs.linkSync` 成功且 `lstat.nlink > 1` 时，`content/` 下到 `state/server-info` 的硬链接被忽略。
- 如果没有安全的屏幕文件保留，服务等待页面。
- 现有 `/files/*` 包含行为保持不变：空名称、点文件、符号链接、硬链接和目录仍返回 404。

### 3. 回退令牌隔离

端口回退不得复用从持久化 `.last-token` 加载的令牌。

令牌来源在代码中应显式：

- 来自环境的 `BRAINSTORM_TOKEN` 是有意的操作员/测试覆盖。如果首选端口在显式环境令牌设置时被占用，服务器必须失败关闭而非回退，因为被占用的服务器可能正在使用相同的显式令牌。
- `.last-token` 是用于同端口重连便利的持久化状态。如果服务器因首选端口被占用而回退，丢弃该加载的令牌并为回退进程生成一个全新的未持久化令牌。
- 一个新生成的、未从 `.last-token` 加载的令牌可以在同一进程内复用，因为不知道有其他实时进程拥有它。

回退服务器必须继续避免覆盖 `.last-port` 和 `.last-token`。

### 4. Stop-Server 所有权证明

`start-server.sh` 应创建一个每次启动的服务器实例 id 并将其作为惰性命令行参数传递给 Node，例如：

```text
node server.cjs --brainstorm-server-id=<id>
```

该 id 不是认证凭证。它只是本地生命周期脚本的进程所有权证据。`server.cjs` 可以忽略该参数。

该 id 必须使用 shell/MSYS 安全的字母表，例如 `^[A-Za-z0-9_-]{32,64}$`。将其存储在 `state/server-instance-id` 中，权限为仅所有者。

`stop-server.sh` 应从状态读取预期 id，仅当目标进程 argv 包含确切参数 `--brainstorm-server-id=<id>` 作为完整 argv token 而非松散子字符串时才向 PID 发信号。优先使用 `/proc/<pid>/cmdline`（如果可用），然后回退到宽 `ps` 输出。匹配的实例 id 是足够的证明，即使 `server-info` 缺失或 `lsof` 不可用。现有的端口到 PID 检查可作为额外证据保留。

当无法证明所有权时失败关闭：

- 缺失 PID 文件
- 缺失或格式错误的服务器 id
- 目标命令行不可用
- 目标命令行不包含预期 id
- 旧/陈旧会话元数据没有新 id

这有意地偏好保留陈旧进程运行而非杀死无关进程。

操作员可见的结果应显式：

- 缺失 PID 文件返回 `not_running`
- 缺失或格式错误的服务器 id 返回 `stale_pid`
- 不可用的命令行返回 `stale_pid`
- 错误或缺失的 argv id 返回 `stale_pid`
- 成功停止返回 `stopped`

在 `stale_pid` 和 `stopped` 结果上，移除 `server.pid` 和 `server-instance-id`，以便未来的停止尝试不会继续针对相同的模糊进程。不要移除持久会话内容。

### 5. 测试加固

测试 pass 应在 macOS 和用于验证的 Windows Git Bash 主机上确定。

必需变更：

- 固定端口套件必须在服务器报告回退端口时快速失败，或从报告的启动端口驱动所有客户端。
- `stop-server.test.sh` 需要在启动任何后台进程之前有一个顶层清理 trap。
- 符号链接特定的断言应探测符号链接能力并仅当主机无法创建可用测试符号链接时跳过该断言。
- 创建冒充进程的测试必须断言当生命周期元数据缺失或不充足时冒充者存活。
- Windows/MSYS start-server 测试必须断言类 Windows 检测仍清除 `BRAINSTORM_OWNER_PID`、在适当时仍自动前台化、并且仍精确传递 instance-id argv。

### 6. 文档和 PR 一致性

在 Jesse 审查之前，调和审查者可见文档和 PR 元数据：

- 更新 issue 目录使处置与此 PR 实际发布的内容匹配。
- 保持自动打开文档与实现的 `--open` 行为一致。
- 在各处保持文档化默认空闲超时为 4 小时。
- 重新变基后根据模板审查 PR 正文。
- 在 PR 正文中记录 macOS、Windows、浏览器/手动和外部评估证据，带具体命令和结果。

## 测试策略

对每个行为变更使用 TDD：

1. 添加或收紧聚焦回归测试。
2. 运行并确认它因预期原因失败。
3. 实现最小修复。
4. 重新运行聚焦测试。
5. 重新运行完整 brainstorm-server 套件。

必需的聚焦回归：

| 行为 | 测试文件 | 聚焦命令 | 预期 RED | 预期 GREEN |
| --- | --- | --- | --- | --- |
| 根路由忽略符号链接逃逸 | `tests/brainstorm-server/server.test.js` | `node tests/brainstorm-server/server.test.js` | 认证的 `GET /` 服务链接到内容之外 | 响应服务等待页面或安全屏幕 |
| 根路由忽略支持的硬链接逃逸 | `tests/brainstorm-server/server.test.js` | `node tests/brainstorm-server/server.test.js` | 认证的 `GET /` 服务硬链接的 `server-info` | 当 `nlink > 1` 时硬链接候选被忽略 |
| `/files/*` 包含保持不变 | `tests/brainstorm-server/server.test.js` | `node tests/brainstorm-server/server.test.js` | 现有包含测试回归 | 空、点文件、目录、符号链接、硬链接案例保持 404 |
| 持久化令牌回退轮换令牌 | `tests/brainstorm-server/lifecycle.test.js` | `node tests/brainstorm-server/lifecycle.test.js` | 回退 URL 密钥等于持久化的首选端口密钥 | 回退 URL 密钥不同且未写入 `.last-token` |
| 显式令牌回退失败关闭 | `tests/brainstorm-server/lifecycle.test.js` | `node tests/brainstorm-server/lifecycle.test.js` | 服务器在设置 `BRAINSTORM_TOKEN` 时回退 | 进程非零退出且不启动回退 |
| 回退密钥无法向原始服务器认证 | `tests/brainstorm-server/lifecycle.test.js` | `node tests/brainstorm-server/lifecycle.test.js` | 回退密钥从原始端口收到 200 | 原始端口拒绝回退密钥 |
| 正确的实例 id 允许停止 | `tests/brainstorm-server/stop-server.test.sh` | `bash tests/brainstorm-server/stop-server.test.sh` | 真实的 start-server 启动的服务器存活 | 停止返回 `stopped` 且进程退出 |
| 错误、缺失、格式错误或陈旧的 id 安全 | `tests/brainstorm-server/stop-server.test.sh` | `bash tests/brainstorm-server/stop-server.test.sh` | 冒充者被发信号 | 停止返回 `stale_pid` 且冒充者存活 |
| 固定端口套件无法通过回退通过 | `tests/brainstorm-server/server.test.js`、`tests/brainstorm-server/auth.test.js` | 各自的 `node` 命令 | 测试静默地与回退端口通信 | 测试清晰失败或有意图地使用报告端口 |
| Shell 清理 trap 在失败时运行 | `tests/brainstorm-server/stop-server.test.sh` | `bash tests/brainstorm-server/stop-server.test.sh` | 失败留下子进程 | trap 收割后台子进程 |
| Windows/MSYS 启动行为保持生命周期不变量 | `tests/brainstorm-server/start-server.test.sh`、`tests/brainstorm-server/windows-lifecycle.test.sh` | macOS 和 `ballmer` 上的 `bash` 测试命令 | owner PID 或 argv 处理回归 | owner PID 被清除、前台检测保持、id argv 存在 |

每个 RED/GREEN 周期应为 PR 正文留下简短证据注记：聚焦命令、修复前的失败断言、修复后的通过断言，以及证据是在 macOS 还是 Windows 上收集的。

## 验证

在调用修复完成之前，运行：

- `git fetch origin dev && git rebase origin/dev`
- `git diff --quiet origin/dev...HEAD -- evals`
- `gh pr view 1720 --json mergeStateStatus,statusCheckRollup,headRefOid`
- `cd tests/brainstorm-server && npm test`
- TDD 期间使用的相关聚焦测试命令
- `git diff --check`
- 触碰过的 JavaScript 文件的 Node 语法检查
- 触碰过的 shell 文件的 shell lint
- `ballmer` 上的 Windows 验证：完整可运行的 brainstorm-server 套件加独立的 Windows 生命周期探针

手动/浏览器测试仅在自动化 pass 通过之后进行。

## 验收标准

- PR #1720 干净地重新变基到当前 `dev`。
- `evals` 不在 PR diff 中。
- 根屏幕服务无法通过符号链接或支持的硬链接逃逸读取 `content/` 之外。
- `/files/*` 包含保护保持不变。
- 没有回退服务器运行可能被占用首选端口服务器共享的令牌。
- 当所有权证明缺失或模糊时，`stop-server.sh` 不向无关进程发信号。
- 当 `server-info` 或 `lsof` 不可用时，`stop-server.sh` 仍可通过匹配的实例 id 停止合法服务器。
- 为每个回归记录聚焦的 RED/GREEN 证据。
- macOS 和 Windows 验证证据记录在 PR 正文中。
- PR 正文准确描述分支中的内容和外部收集的证据。
