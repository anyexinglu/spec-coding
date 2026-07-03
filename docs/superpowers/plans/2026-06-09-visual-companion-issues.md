# 视觉头脑风暴伴侣 —— 问题与变更目录

**日期：** 2026-06-09
**状态：** 分析 / 分类。我们自行实现这些内容；所引用的
社区 PR 是证据和参考材料，**不是**我们打算合并的代码。

## 目的

用一个地方汇总所有涉及视觉头脑风暴伴侣（`skills/brainstorming/scripts/` 中的本地服务器）的未决问题和 PR，提炼到底层问题和我们会做出的变更。每一项都对照当前代码进行验证，而非 PR 作者的描述。

## 范围决策（Jesse，2026-06-09）

- **不 vendoring Alpine.js。** PR #1639（通过 vendored Alpine 构建实现交互式原型）被**放弃**。见 E3。
- **E1（终端与 HTML 的硬性门控）是一个研讨项。** 我们会一起设计它；
  此处不对其进行规格说明。
- **E2（存储位置，#975/#977）目前延期。**
- **远程服务是一等场景。** Superpowers 是通用的；
  用户从远程连接（SSH 隧道、Tailscale、`--host 0.0.0.0`）。安全修复
  必须保护这些用户，而不仅仅是回环。**决策：使用
  每会话密钥**，而非 Host 白名单。Host 白名单只能
  防御回环浏览器混淆代理；直接远程客户端只需
  发送预期的 `Host`，因此白名单对远程暴露而言形同虚设。密钥
  是唯一能在回环、隧道和直接远程之间统一认证客户端的东西，它也能
  击败 DNS 重绑定。见 A1。

## 组件映射

| 文件 | 角色 |
|------|------|
| `skills/brainstorming/scripts/server.cjs` | 零依赖 HTTP + WebSocket 服务器（RFC 6455 手写实现）。提供最新屏幕，监视 `content/`，将事件记录到 `state/events`。 |
| `skills/brainstorming/scripts/helper.js` | 注入到每个页面。WebSocket 客户端、点击捕获、`window.brainstorm` API。 |
| `skills/brainstorming/scripts/frame-template.html` | 围绕内容片段的框架（页眉、主题 CSS、状态点、指示器栏）。 |
| `skills/brainstorming/scripts/start-server.sh` | 启动包装器。会话目录、host/url-host、owner-PID 解析、平台后台化。 |
| `skills/brainstorming/scripts/stop-server.sh` | 通过 PID 文件杀死服务器，清理 `/tmp` 会话。 |
| `skills/brainstorming/visual-companion.md` | 代理接受伴侣时读取的操作指南。 |
| `skills/brainstorming/SKILL.md` | 提供伴侣以及按问题决策所在之处。 |

## 处置汇总

| ID | 项目 | 来源 | 处置 |
|----|------|--------|-------------|
| A1 | `/`、`/files/*` 和 WS 上的每会话密钥（取代 Host 白名单） | issues #1014、PRs #1110/#1553 | **执行** —— 选定方案 |
| A2 | Host 白名单；浏览器 WS Origin 检查 | PRs #1110/#1553 | Host 白名单放弃；WS Origin 检查在认证后保留，用于浏览器混淆代理防御 |
| A3 | `null` / 非对象 WS payload 导致崩溃 | PR #1504 | 执行 |
| A4 | `decodeFrame` 中的帧长度边界 | issue #1446 | 已修复 —— 验证/关闭 |
| B1 | 作为内容提供的点文件屏幕（`._*.html`） | PR #950 | 执行 |
| B2 | `stop-server.sh` 杀死复用/陈旧的 PID | PR #1703 | 执行 |
| B3 | WS 客户端重连退避 + 状态指示器 | PR #856 | 执行 |
| C1 | 空闲超时太短 / 不可配置；关闭时 WS 未关闭 | issue #1237（PR #1689） | 执行 |
| C2 | 服务器死亡对用户/代理不可见 | issue #1237（遗留） | 执行 |
| D1 | 永久退出伴侣 | issue #892 | 延期 —— 不在 PR #1720 中 |
| D2 | 来自浏览器的自由文本反馈 | issue #957 | 延期 —— 不在 PR #1720 中 |
| D3 | 自动打开伴侣 URL | PR #759（#755） | 在 PR #1720 中通过 `--open` 完成 |
| D4 | 框架中的亮/暗对比辅助 | PR #1683 | 延期 —— 不在 PR #1720 中 |
| E1 | 按问题硬性门控终端与 HTML | PR #1037 | **研讨** |
| E2 | 将会话状态移出工作树 | issue #975（PR #977） | **延期** |
| E3 | 为交互式原型 vendoring Alpine.js | PR #1639 | **放弃** |
| E4 | start/stop 脚本中的 shell-lint 警告 | PR #1677 | 仅机会性处理 |

---

## A. 服务器安全加固（`server.cjs`）

### A1 —— 每会话密钥（选定方案）

**威胁模型。** 两类资产：所提供屏幕（`/`）和文件（`/files/*`）的机密性，以及 `state/events` 的完整性——带有真值 `choice` 的 WebSocket 客户端会写入那里（`server.cjs:243-246`），代理在下一轮将其作为用户选择读取，即**对具有完整工具访问权限的实时会话进行提示注入**。攻击者：在默认 `127.0.0.1` 绑定下，用户浏览器中的恶意页面（一个混淆代理——运行攻击者 JS *并且*能访问回环）；在远程绑定（`--host 0.0.0.0`、tailnet/LAN）下，任何能路由到该端口的主机，直接访问，没有同源策略阻挡。如今 `handleUpgrade`（`server.cjs:176`）仅检查 `Sec-WebSocket-Key`，`handleRequest`（`server.cjs:138`）什么也不检查——两者都完全敞开。

**为什么用密钥而非 Host 白名单。** Host 白名单只能防御回环浏览器代理。直接远程客户端只需发送预期的 `Host` 并伪造/省略 `Origin`，因此白名单对我们必须保护的远程场景而言形同虚设。每会话密钥在回环、SSH 隧道和直接远程之间统一认证客户端，它还杀死 DNS 重绑定（重绑定页面既不知道密钥也收不到 host 作用域的 cookie）。因此密钥**完全取代** A1/A2 的 Host 白名单——不需要 `BRAINSTORM_ALLOWED_HOSTS`。

**设计。** 随机令牌（`crypto.randomBytes(32)` hex），在 `server.cjs` 启动时生成（可通过 `BRAINSTORM_TOKEN` 覆盖以用于确定性测试）：

1. **URL 携带它**，作为 `?key=<token>`。服务器已在 `server-started` JSON（`server.cjs:351`）中构建 `url` 并写入 `state/server-info`——在那里追加 `?key=` 意味着 `start-server.sh`（grep 并打印该 JSON）和技能（将该 URL 交给用户）**无需更改**。
2. **Cookie 引导。** `/` 上有效的 `?key` 会设置
   `brainstorm-key-<port>=<token>; HttpOnly; SameSite=Strict; Path=/`。浏览器随后自动将其附加到同源子资源（`/files/*`）和 WebSocket 握手，因此代理可以编写任何 URL 风格都能工作，`helper.js` 无需更改。Cookie 名称**按端口**以避免 Jupyter 多服务器冲突（cookie 不按端口作用域）。
   `SameSite=Strict` 对 CDN/Unsplash 内容是安全的——该 cookie 是 host 作用域的，因此出站 CDN 请求从不携带它；SameSite 仅管理回到我们 origin 的请求，而那些都是同站的。
3. **认证门控** = 在 `/`、`/files/*` 和 WS 升级上有效的 `?key` **或**有效 cookie（用 `crypto.timingSafeEqual` 比较）。缺失/错误的密钥 → 友好的 **403 HTML 页面**（"此页面需要你的编码代理给你的完整 URL，包括 `?key=…`"——通用的"编码代理"，而非"Claude"，因为这也发布在 Codex/Gemini/Copilot 上）。WS 升级 → 销毁 socket。

查询令牌是事实来源；cookie 是一种便利，从不承担初始认证负载。

**影响范围。** `server.cjs`（所有逻辑）。`helper.js` 可选的一行（从 `location.search` 将 `?key=` 附加到 WS URL 作为 cookie 被阻止时的回退）。`start-server.sh` 无。`visual-companion.md` 文档说明（URL 现在有 `?key=`；不要剥离它）。测试更新以传递令牌。

### A2 —— Host 白名单放弃；保留浏览器 WS Origin

被 A1 涵盖。密钥以一种机制关闭了 WS 注入向量（#1014）、HTTP/WS DNS 重绑定读取向量（PR #1553）和跨源 WS 向量（PR #1110），而且与白名单不同，它实际上保护了远程绑定场景。不需要 `BRAINSTORM_ALLOWED_HOSTS`，也不需要 Host 白名单。最终实现仍在会话认证之后检查浏览器 WebSocket `Origin`，以防止跨源 localhost 标签页搭乘伴侣 cookie。

### A3 —— 服务器在 `null` / 原始类型 WS payload 上崩溃

**问题。** `handleMessage`（`server.cjs:233`）执行 `JSON.parse(text)` 然后在 `server.cjs:243` 处 `if (event.choice)`。发送 4 字节文本帧 `null` 的客户端会产生 `event === null`，而 `null.choice` 会抛出异常。该抛出**未被捕获**——`handleMessage` 从 `socket.on('data')` 处理器（`server.cjs:207`）调用，位于 `try/catch` 之外，而后者仅包裹 `decodeFrame`。结果是未捕获异常和进程退出。任何本地客户端都能杀死服务器。

**变更。** 保护访问：`if (event && event.choice)`。最小且精确——`JSON.parse` 不会产生 `undefined`，原始类型对 `.choice` 返回 `undefined` 而不抛出，因此只有 `null` 是实际隐患。（避免更宽泛的修复——顶层 `try/catch` 或 `process.on('uncaughtException')` 会掩盖其他 bug。）

### A4 —— `decodeFrame` 中的帧长度边界（相邻）

被 PR #1504 引用为 #1446。当前代码**已经**限制了扩展帧长度：`MAX_FRAME_PAYLOAD_BYTES = 10MB`（`server.cjs:10`）在 `server.cjs:58-67` 处的任何 `Buffer.alloc` 之前执行。行动：对照当前 `dev` 验证 #1446，如果已解决则关闭，而非重新实现。

---

## B. 服务器健壮性 / 正确性

### B1 —— macOS 资源分叉点文件作为屏幕内容提供

**问题。** 最新屏幕选择器仅按 `f.endsWith('.html')` 过滤（`server.cjs:127-128`）。在 macOS/ExFAT 上，`._screen.html` 资源分叉文件通过该过滤器，并且由于与真实文件一起写入，可能排序为最新——因此浏览器收到的是二进制元数据而非原型。四个读取位置共享这个弱过滤器：`getNewestScreen`（`server.cjs:127`）、`knownFiles` 初始化（`server.cjs:279`）、`fs.watch` 处理器（`server.cjs:286`）和 `/files/` 端点（`server.cjs:154-156`）。

**变更。** 在所有四个位置拒绝点文件（`!f.startsWith('.')`）。覆盖 `._*`、`.DS_Store` 等。

### B2 —— `stop-server.sh` 可能杀死复用的 PID

**问题。** `stop-server.sh` 从 `state/server.pid`（`stop-server.sh:20`）读取 PID 并 `kill` 它（`:23`，在 `:35` 升级为 `-9`），而不确认该 PID 是否仍属于我们的服务器。重启或 PID 回绕后，文件可能指向一个无关进程，然后我们会将其 SIGKILL。

**变更。** 在发信号之前，验证所有权——该 PID 的命令是 `node` 且运行我们的 `server.cjs`，理想情况下匹配此会话。如果无法证明所有权，则失败关闭（报告 `stale_pid`，不杀死）。为真实场景保留现有的 `stopped` / `not_running` 输出。

### B3 —— WebSocket 客户端：静默重连，陈旧的"已连接"

**问题。** `helper.js` 以固定 1 秒计时器重连（`helper.js:21-23`），没有 `onerror` 处理器，关闭时从不将 `ws` 置为 null，也从不清除挂起的重连计时器。框架的状态元素硬编码为"Connected"，圆点固定为 `var(--success)`（`frame-template.html:77,200`）。当笔记本休眠或服务器重启时，页面在死掉的 socket 上显示"Connected"，并无反馈地排队事件。

**变更。**
- `helper.js`：指数退避（500ms → ×2 → 上限 30s，打开时重置）；`onerror` 委托给 `onclose`；关闭时 `ws = null`；重连前 `clearTimeout`。
- `frame-template.html`：从 `--status-color` 自定义属性驱动状态圆点，以便 JS 切换 Connected（绿色）/ Reconnecting（黄色）/ Disconnected（红色）。

---

## C. 生命周期 / 超时（issue #1237）

### C1 —— 空闲超时太短、不可配置，WS 使进程保持存活

**问题。** `IDLE_TIMEOUT_MS` 硬编码为 30 分钟（`server.cjs:258`），由 60 秒生命周期检查（`server.cjs:329-332`）执行。单个头脑风暴问题可能在用户思考或离开时停留超过 30 分钟，因此服务器在会话中途死亡。另外，`shutdown()`（`server.cjs:310-321`）调用 `server.close()` 但从不关闭 `clients`（`server.cjs:174`）中已升级的 socket，因此打开的浏览器连接可能使 Node 进程在关闭后仍保持存活。

**变更。**
- 将默认值提高到 4 小时并使其可配置：
  `start-server.sh` 中的 `--idle-timeout-minutes` → 一个环境变量 → `IDLE_TIMEOUT_MS`，并针对 Node 计时器溢出进行验证。
- 在启动 JSON / `state/server-info` 中暴露有效超时。
- 在 `shutdown()` 中，关闭 `clients` 中的每个 socket，以便进程实际退出。

### C2 —— 服务器死亡不可见

**问题。** 服务器退出时写入 `state/server-stopped` 并移除 `state/server-info`（`server.cjs:312-317`），并且技能被告知检查这些文件（`visual-companion.md:108`）——但这是模型会跳过的软性指导，浏览器只显示通用的"无法访问"。用户手动诊断；代理继续引用一个死掉的 URL。

**变更（两部分，独立于 C1）：**
- **面向浏览器的墓碑。** 在最后提供的 URL 留下内容，说明"此伴侣已过期——请 Claude 重启它"，而非连接错误。需要权衡的选项：当 socket 在退避之后仍断开时由 `helper.js` 渲染一个横幅（仅在页面已加载时有效），对比一种更复杂的方法，保持一个最小响应器存活以提供墓碑页面。
- **更严格的技能检查。** 收紧 `visual-companion.md` / `SKILL.md`，使"在引用 URL 或推送屏幕之前检查 `server-info`/`server-stopped`"成为必需步骤，而非备注。保持轻量——可能是代理总是运行的一行辅助。

---

## D. 功能

### D1 —— 永久退出视觉伴侣（issue #892）

**问题。** 伴侣每次会话作为独立消息提供（`SKILL.md:25,151-152`）。一个从不想要它的用户每次都要付出那次往返——以及 HTML 生成——的代价。没有办法说"永远不提供这个"。

**变更。** 在提供步骤之前，技能检查用户级设置，当设置了退出时完全跳过提供。

**设计选择待定。** 机制未定：
- 技能被告知读取的环境变量（例如 `SUPERPOWERS_VISUAL_COMPANION=off`）——最简单，符合 issue 的要求，存在于 `.zshrc` 中。
- 一个插件设置文件（`.claude/superpowers.local.md` frontmatter）——更结构化，支持按项目，但更重且按项目作用域。
- 来自 issue 的可靠性警告：一个单独的"无伴侣"技能在触发词上竞争，不可靠——被拒绝。

选择机制，然后就是一个小 `SKILL.md` 变更加上一个有文档说明的开关。

### D2 —— 来自浏览器的自由文本反馈（issue #957）

**问题。** 客户端仅捕获对 `[data-choice]` 的点击（`helper.js:36-62`）。想要为原型添加注释（"蓝色色调不对"）的用户必须切换到终端，打断了视觉流程。

**变更。** 添加一个反馈 `<textarea>`，其提交通过现有的 `window.brainstorm.send` 路径（`helper.js:82-85`）发送 `{"type":"feedback","text":...,"timestamp":...}`。

**跨切面——需要服务器变更。** `handleMessage` 仅在 `event.choice` 为真时持久化事件（`server.cjs:243`）。`feedback` 事件没有 `choice`，因此今天它会被记录但**从不写入 `state/events`**，代理看不到它。持久化条件还必须接受 `feedback` 事件。在 `visual-companion.md`（Browser Events Format，`:247-259`）中记录新的事件形状。决定提交触发器（按钮 vs blur vs 两者）以及 textarea 渲染位置（框架级 vs 按屏幕可选）。

### D3 —— 自动打开伴侣 URL（PR #759，issue #755）

**问题。** `start-server.sh` 仅打印 URL；用户手动打开。尤其在 WSL2 中，人们期望浏览器打开。

**变更。** 在 `server-started` JSON 解析后尽力打开：
Windows/WSL → `rundll32.exe url.dll,FileProtocolHandler <url>`，macOS → `open`，
Linux → 仅当设置了 `DISPLAY`/`WAYLAND_DISPLAY` 时 `xdg-open`。吞掉失败，从不阻塞启动，继续回显 URL。在
`visual-companion.md` 中记录。（考虑为弹出浏览器是错误的无头/远程运行提供退出——与 D1 的配置机制关联。）

### D4 —— 亮/暗对比辅助（PR #1683）

**问题。** 内容片段被包裹在感知操作系统的框架中（`frame-template.html`）。在暗模式下，快速原型常使用白色内联背景，同时继承低对比度的框架文本，使卡片/面板难以阅读。

**变更。** 添加 `.light-surface` / `.dark-surface` 辅助类，以及常见内联亮背景的保守回退，并在 `visual-companion.md` 的 CSS 参考中记录。纯 CSS，在 `frame-template.html` 中。

---

## E. 研讨 / 延期 / 放弃

### E1 —— 按问题硬性门控终端与 HTML（PR #1037）—— 研讨

软性指导已存在："按问题决策"，在 `SKILL.md:156-161` 和 `visual-companion.md:5-25` 中有浏览器与终端测试。投诉是模型为纯文本内容（A/B 列表、澄清问题）渲染 HTML，浪费 token 和一轮。PR #1037 将决策包裹在 `<HARD-GATE>` 中。**按 Jesse，我们会一起研讨措辞/机制** ——这是行为塑造的技能内容，此处不规格说明。

### E2 —— 将会话状态移出工作树（issue #975 / PR #977）—— 延期

如今 `--project-dir` 将会话状态写入 `<project>/.superpowers/brainstorm/`（`start-server.sh:80-84`），技能告诉用户 gitignore 它（`visual-companion.md:58`）。诉求是一个默认在仓库外（XDG）的 `--state-dir` / `SUPERPOWERS_STATE_DIR`，将 `--project-dir` 保留为别名。
**按 Jesse 目前延期。** 记录下来以免遗失。

### E3 —— 为交互式原型 vendoring Alpine.js（PR #1639）—— 放弃

添加一个 vendored Alpine 构建，以便原型可以无需手写 JS 即可交互（标签页、手风琴、表单）。**按 Jesse 放弃** ——我们不在伴侣运行时中引入 vendored 第三方依赖。底层需求（交互式原型）不会通过这条路线推进。

### E4 —— Shell-lint 警告（PR #1677）—— 机会性

`start-server.sh` / `stop-server.sh` 中的 SC2034（及其同类）。琐碎；在我们已经编辑这些脚本时折叠进 B2/C1/D3，而非作为独立变更。

---

## 建议的实现分组

这些聚集成几个连贯的轮次（每轮都可针对 `tests/brainstorm-server/` 独立测试）：

1. **安全轮**（进行中，分支 `brainstorm-companion-session-key`）——
   A1 每会话密钥（取代 A2）+ A3 null 崩溃防护。验证/关闭 A4。
   *最高优先级。*
2. **生命周期轮** —— C1 + C2 一起（都触及 `shutdown()` 和
   服务器死亡故事）。
3. **健壮性轮** —— B1、B2、B3（独立，小）。
4. **延期功能轮** - D1、D2、D4 不是 PR #1720 的一部分。D3
   通过 `--open` 流程发布。

E1 是一个单独的研讨会议。E2/E3 不在本次范围内。
