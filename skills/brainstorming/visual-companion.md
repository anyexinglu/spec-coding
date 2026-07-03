# 可视化伴侣指南

基于浏览器的可视化头脑风暴伴侣，用于展示 mockup、图表和选项。

## 何时使用

按问题决定，而非按会话决定。判断标准：**用户看图比读文字更容易理解吗？**

**使用浏览器**当内容本身就是可视化的：

- **UI mockup** — 线框图、布局、导航结构、组件设计
- **架构图** — 系统组件、数据流、关系图
- **并排可视化对比** — 对比两种布局、两种配色方案、两种设计方向
- **设计打磨** — 当问题涉及外观和感觉、间距、视觉层级时
- **空间关系** — 状态机、流程图、渲染为图的实体关系

**使用终端**当内容是文本或表格时：

- **需求和范围问题** — "X 是什么意思？"、"哪些功能在范围内？"
- **概念性的 A/B/C 选择** — 在用文字描述的方案间选择
- **权衡清单** — 优缺点、对比表
- **技术决策** — API 设计、数据建模、架构方案选择
- **澄清性问题** — 答案是文字而非视觉偏好的任何问题

一个关于 UI 主题的问题不自动就是视觉问题。"你想要哪种向导？"是概念性的 — 用终端。"这些向导布局哪个感觉对？"是视觉的 — 用浏览器。

## 工作原理

服务器监视一个目录中的 HTML 文件，并把最新的那个提供给浏览器。你把 HTML 内容写入 `screen_dir`，用户在浏览器中看到它，并可以点击选择选项。选择记录到 `state_dir/events`，你在下一轮读取。

**内容片段 vs 完整文档：** 如果你的 HTML 文件以 `<!DOCTYPE` 或 `<html` 开头，服务器原样提供（仅注入 helper 脚本）。否则，服务器自动把你的内容包装在框架模板中 — 添加页眉、CSS 主题、连接状态和所有交互基础设施。**默认写内容片段。** 仅在你需要完全控制页面时才写完整文档。

## 启动会话

```bash
# Start AFTER the user approves the companion. --open auto-opens their browser on
# the first screen; --project-dir persists mockups and enables same-port restart.
scripts/start-server.sh --project-dir /path/to/project --open

# Returns: {"type":"server-started","port":52341,
#           "url":"http://localhost:52341/?key=ab12…",
#           "screen_dir":"/path/to/project/.superpowers/brainstorm/12345-1706000000/content",
#           "state_dir":"/path/to/project/.superpowers/brainstorm/12345-1706000000/state"}
```

保存响应中的 `screen_dir` 和 `state_dir`。使用 `--open` 时，当你推送第一个屏幕浏览器会自动打开 — 你不需要让用户去打开它，但仍要把 URL 作为后备分享（无头/远程环境不会自动打开）。

**URL 包含一个会话密钥（`?key=…`）。** 服务器拒绝任何没有密钥的请求，所以始终给用户 `url` 字段中的**完整** URL —
永远不要去掉查询字符串，永远不要只给一个裸 `http://host:port`。该密钥控制 HTTP 和 WebSocket 访问，这样多余的浏览器标签页或网络上其他机器无法读取屏幕或注入事件。首次加载后浏览器通过 cookie 记住密钥，因此刷新和 `/files/*` 资源无需重复密钥即可工作。

**查找连接信息：** 服务器把启动 JSON 写入 `$STATE_DIR/server-info`。如果你在后台启动了服务器却没捕获 stdout，读取该文件获取 URL 和端口。使用 `--project-dir` 时，在 `<project>/.superpowers/brainstorm/` 查找会话目录。

**注意：** 把项目根目录作为 `--project-dir` 传入，这样 mockup 会持久化在 `.superpowers/brainstorm/` 中并在服务器重启后保留。没有它，文件会进入 `/tmp` 并被清理。提醒用户把 `.superpowers/` 加入 `.gitignore`（如果还没有的话）。

**按平台启动服务器：**

**Claude Code:**
```bash
# Default mode works — the script backgrounds the server itself.
scripts/start-server.sh --project-dir /path/to/project --open
```

在 Windows 上，脚本会自动检测并切换到前台模式（会阻塞 tool call）。在 Bash tool call 上使用 `run_in_background: true` 让服务器跨对话轮次存活，然后在下一轮读取 `$STATE_DIR/server-info` 获取 URL 和端口。

**Codex:**
```bash
# Codex reaps background processes. The script auto-detects CODEX_CI and
# switches to foreground mode. Run it normally — no extra flags needed.
scripts/start-server.sh --project-dir /path/to/project --open
```

**Copilot CLI:**
```bash
# Use --foreground and start the server via the bash tool with mode: "async"
# so the process survives across turns. Capture the returned shellId for
# read_bash / stop_bash if you need to interact with it later.
scripts/start-server.sh --project-dir /path/to/project --open --foreground
```

**其他环境：** 服务器必须跨对话轮次在后台持续运行。如果你的环境会回收分离的进程，使用 `--foreground` 并用你平台的后台执行机制启动命令。

如果 URL 在你的浏览器中无法访问（在远程/容器化环境中常见），绑定一个非回环主机：

```bash
scripts/start-server.sh \
  --project-dir /path/to/project \
  --host 0.0.0.0 \
  --url-host localhost
```

使用 `--url-host` 控制返回的 URL JSON 中打印的主机名。

## 循环

1. **确认服务器存活**，然后向 `screen_dir` 中的新文件**写入 HTML**：
   - **必需：在引用 URL 或推送屏幕之前确认服务器存活。** 检查 `$STATE_DIR/server-info` 存在且 `$STATE_DIR/server-stopped` 不存在。如果它已关闭，用 `start-server.sh` 以**相同的 `--project-dir`** 重启 — 它会复用同一端口，所以用户打开的标签页会自行重连（服务器关闭期间显示"已暂停"覆盖层），你不需要发新 URL。服务器空闲 4 小时后自动退出（可用 `--idle-timeout-minutes` 配置）。
   - 使用语义化文件名：`platform.html`、`visual-style.html`、`layout.html`
   - **永远不要复用文件名** — 每个屏幕都用新文件
   - 用你的文件创建工具 — **永远不要用 cat/heredoc**（会把噪音 dumping 到终端）
   - 服务器自动提供最新文件

2. **告诉用户会看到什么，然后结束你的轮次：**
   - 提醒他们 URL（每一步都要，不只是第一次）
   - 简要文字概述屏幕上的内容（例如，"展示首页的 3 种布局方案"）
   - 请他们在终端中回应："看一下然后告诉我你的想法。如果想选某个选项可以点击它。"

3. **在下一轮** — 用户在终端回应后：
   - 如果 `$STATE_DIR/events` 存在则读取它 — 这包含用户在浏览器中的交互（点击、选择），格式为 JSON 行
   - 与用户的终端文字合并以获得完整图景
   - 终端消息是主要反馈；`state_dir/events` 提供结构化交互数据

4. **迭代或推进** — 如果反馈改变了当前屏幕，写一个新文件（例如 `layout-v2.html`）。只有当前步骤验证通过后才进入下一个问题。

5. **返回终端时卸载** — 当下一步不需要浏览器时（例如一个澄清问题、一个权衡讨论），推送一个等待屏幕以清除陈旧内容：

   ```html
   <!-- filename: waiting.html (or waiting-2.html, etc.) -->
   <div style="display:flex;align-items:center;justify-content:center;min-height:60vh">
     <p class="subtitle">Continuing in terminal...</p>
   </div>
   ```

   这防止用户盯着一个已决定的选择，而对话已经继续。当下一个视觉问题出现时，照常推送新内容文件。

6. 重复直到完成。

## 编写内容片段

只写要放入页面的内容。服务器自动把它包装在框架模板中（页眉、主题 CSS、连接状态和所有交互基础设施）。

**最小示例：**

```html
<h2>Which layout works better?</h2>
<p class="subtitle">Consider readability and visual hierarchy</p>

<div class="options">
  <div class="option" data-choice="a" onclick="toggleSelect(this)">
    <div class="letter">A</div>
    <div class="content">
      <h3>Single Column</h3>
      <p>Clean, focused reading experience</p>
    </div>
  </div>
  <div class="option" data-choice="b" onclick="toggleSelect(this)">
    <div class="letter">B</div>
    <div class="content">
      <h3>Two Column</h3>
      <p>Sidebar navigation with main content</p>
    </div>
  </div>
</div>
```

就这样。不需要 `<html>`、不需要 CSS、不需要 `<script>` 标签。服务器提供了所有这些。

## 可用的 CSS 类

框架模板为你的内容提供这些 CSS 类：

### 选项（A/B/C 选择）

```html
<div class="options">
  <div class="option" data-choice="a" onclick="toggleSelect(this)">
    <div class="letter">A</div>
    <div class="content">
      <h3>Title</h3>
      <p>Description</p>
    </div>
  </div>
</div>
```

**多选：** 在容器上添加 `data-multiselect` 让用户选多个选项。每次点击切换该项目的选中样式。

```html
<div class="options" data-multiselect>
  <!-- same option markup — users can select/deselect multiple -->
</div>
```

### 卡片（视觉设计）

```html
<div class="cards">
  <div class="card" data-choice="design1" onclick="toggleSelect(this)">
    <div class="card-image"><!-- mockup content --></div>
    <div class="card-body">
      <h3>Name</h3>
      <p>Description</p>
    </div>
  </div>
</div>
```

### Mockup 容器

```html
<div class="mockup">
  <div class="mockup-header">Preview: Dashboard Layout</div>
  <div class="mockup-body"><!-- your mockup HTML --></div>
</div>
```

### 分屏视图（并排）

```html
<div class="split">
  <div class="mockup"><!-- left --></div>
  <div class="mockup"><!-- right --></div>
</div>
```

### 优缺点

```html
<div class="pros-cons">
  <div class="pros"><h4>Pros</h4><ul><li>Benefit</li></ul></div>
  <div class="cons"><h4>Cons</h4><ul><li>Drawback</li></ul></div>
</div>
```

### Mock 元素（线框图构建块）

```html
<div class="mock-nav">Logo | Home | About | Contact</div>
<div style="display: flex;">
  <div class="mock-sidebar">Navigation</div>
  <div class="mock-content">Main content area</div>
</div>
<button class="mock-button">Action Button</button>
<input class="mock-input" placeholder="Input field">
<div class="placeholder">Placeholder area</div>
```

### 排版和章节

- `h2` — 页面标题
- `h3` — 章节标题
- `.subtitle` — 标题下的次要文字
- `.section` — 带下边距的内容块
- `.label` — 小号大写标签文字

## 浏览器事件格式

当用户在浏览器中点击选项时，他们的交互被记录到 `$STATE_DIR/events`（每行一个 JSON 对象）。当你推送新屏幕时该文件会自动清空。

```jsonl
{"type":"click","choice":"a","text":"Option A - Simple Layout","timestamp":1706000101}
{"type":"click","choice":"c","text":"Option C - Complex Grid","timestamp":1706000108}
{"type":"click","choice":"b","text":"Option B - Hybrid","timestamp":1706000115}
```

完整的事件流显示用户的探索路径 — 他们可能在确定前点击多个选项。最后一个 `choice` 事件通常是最终选择，但点击的模式可能揭示犹豫或值得询问的偏好。

如果 `$STATE_DIR/events` 不存在，说明用户没有与浏览器交互 — 只用他们的终端文字。

## 设计技巧

- **保真度与问题相称** — 布局用线框图，打磨问题用精细稿
- **在每页解释问题** — "哪种布局看起来更专业？"而不只是"选一个"
- **推进前先迭代** — 如果反馈改变了当前屏幕，写一个新版本
- **每屏最多 2-4 个选项**
- **在重要时使用真实内容** — 对于摄影作品集，使用真实图片（Unsplash）。占位内容会掩盖设计问题。
- **保持 mockup 简单** — 关注布局和结构，而非像素级完美的设计

## 文件命名

- 使用语义化名称：`platform.html`、`visual-style.html`、`layout.html`
- 永远不要复用文件名 — 每个屏幕必须是一个新文件
- 迭代时：追加版本后缀，如 `layout-v2.html`、`layout-v3.html`
- 服务器按修改时间提供最新文件

## 清理

```bash
scripts/stop-server.sh $SESSION_DIR
```

如果会话使用了 `--project-dir`，mockup 文件会持久化在 `.superpowers/brainstorm/` 中供日后参考。只有 `/tmp` 会话在停止时被删除。

## 参考

- 框架模板（CSS 参考）：`scripts/frame-template.html`
- Helper 脚本（客户端）：`scripts/helper.js`
