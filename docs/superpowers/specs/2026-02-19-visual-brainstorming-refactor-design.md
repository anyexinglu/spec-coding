# 视觉头脑风暴重构：浏览器展示，终端命令

**日期：** 2026-02-19
**状态：** 已批准
**范围：** `lib/brainstorm-server/`、`skills/brainstorming/visual-companion.md`、`tests/brainstorm-server/`

## 问题

在视觉头脑风暴期间，Claude 将 `wait-for-feedback.sh` 作为后台任务运行并阻塞在 `TaskOutput(block=true, timeout=600s)` 上。这完全占用了 TUI——用户在视觉头脑风暴运行时无法键入给 Claude。浏览器成为唯一输入通道。

Claude Code 的执行模型是基于轮次的。无法在单个轮次内同时监听两个通道。阻塞的 `TaskOutput` 模式是错误的原语——它模拟了平台不支持的事件驱动行为。

## 设计

### 核心模型

**浏览器 = 交互式展示。** 显示 mockup，让用户点击选择选项。选择在服务器端记录。

**终端 = 对话通道。** 总是非阻塞，总是可用。用户在此与 Claude 对话。

### 循环

1. Claude 将 HTML 文件写入会话目录
2. 服务器通过 chokidar 检测它，向浏览器推送 WebSocket 重新加载（不变）
3. Claude 结束其轮次——告诉用户检查浏览器并在终端响应
4. 用户查看浏览器，可选地点击选择选项，然后在终端键入反馈
5. 在下一个轮次，Claude 读取 `$SCREEN_DIR/.events` 获取浏览器交互流（点击、选择），与终端文本合并
6. 迭代或推进

无后台任务。无 `TaskOutput` 阻塞。无轮询脚本。

### 关键删除：`wait-for-feedback.sh`

完全删除。其目的是桥接"服务器将事件记录到 stdout"和"Claude 需要接收这些事件"。`.events` 文件替换此——服务器直接写入用户交互事件，Claude 用平台提供的任何文件读取机制读取它们。

### 关键添加：`.events` 文件（每屏幕事件流）

服务器将所有用户交互事件写入 `$SCREEN_DIR/.events`，每行一个 JSON 对象。这给 Claude 当前屏幕的完整交互流——不仅是最终选择，还有用户的探索路径（点击 A，然后 B，定在 C）。

用户探索选项后的示例内容：

```jsonl
{"type":"click","choice":"a","text":"Option A - Preset-First Wizard","timestamp":1706000101}
{"type":"click","choice":"c","text":"Option C - Manual Config","timestamp":1706000108}
{"type":"click","choice":"b","text":"Option B - Hybrid Approach","timestamp":1706000115}
```

- 在屏幕内仅追加。每个用户事件作为新行追加。
- 当 chokidar 检测到新 HTML 文件（推送新屏幕）时，文件被清除（删除），防止陈旧事件延续。
- 如果 Claude 读取时文件不存在，无浏览器交互发生——Claude 仅使用终端文本。
- 文件仅包含用户事件（`click` 等）——不含服务器生命周期事件（`server-started`、`screen-added`）。这保持它小而聚焦。
- Claude 可以读取完整流以理解用户的探索模式，或仅看最后一个 `choice` 事件获取最终选择。

## 按文件变更

### `index.js`（服务器）

**A. 将用户事件写入 `.events` 文件。**

在 WebSocket `message` 处理器中，将事件记录到 stdout 之后：通过 `fs.appendFileSync` 将事件作为 JSON 行追加到 `$SCREEN_DIR/.events`。仅写入用户交互事件（那些带 `source: 'user-event'` 的），不写服务器生命周期事件。

**B. 新屏幕时清除 `.events`。**

在 chokidar `add` 处理器（检测到新 `.html` 文件）中，如果 `$SCREEN_DIR/.events` 存在则删除它。这是确定的"新屏幕"信号——比在 GET `/` 上清除更好，后者在每次重新加载时触发。

**C. 替换 `wrapInFrame` 内容注入。**

当前正则表达式锚定在 `<div class="feedback-footer">` 上，它正被移除。用注释占位符替换：移除 `#claude-content` 内的现有默认内容（`<h2>Visual Brainstorming</h2>` 和副标题段落），用单个 `<!-- CONTENT -->` 标记替换。内容注入变为 `frameTemplate.replace('<!-- CONTENT -->', content)`。更简单，且如果模板格式改变也不会破坏。

### `frame-template.html`（UI 框架）

**移除：**
- `feedback-footer` div（textarea、Send 按钮、标签、`.feedback-row`）
- 关联 CSS（`.feedback-footer`、`.feedback-footer label`、`.feedback-row`、其中的 textarea 和 button 样式）

**添加：**
- `#claude-content` 内的 `<!-- CONTENT -->` 占位符，替换默认文本
- 页脚所在位置的选择指示器栏，带两种状态：
  - 默认："Click an option above, then return to the terminal"
  - 选择后："Option B selected — return to terminal to continue"
- 指示器栏的 CSS（微妙，与现有页眉视觉权重相似）

**保持不变：**
- 带 "Brainstorm Companion" 标题和连接状态的页眉栏
- `.main` 包装器和 `#claude-content` 容器
- 所有组件 CSS（`.options`、`.cards`、`.mockup`、`.split`、`.pros-cons`、占位符、mock 元素）
- 深/浅主题变量和媒体查询

### `helper.js`（客户端脚本）

**移除：**
- `sendToClaude()` 函数和 "Sent to Claude" 页面接管
- `window.send()` 函数（与已移除的 Send 按钮绑定）
- 表单提交处理器——无反馈 textarea 无目的，添加日志噪声
- 输入变更处理器——相同原因
- `pageshow` 事件监听器（为修复 textarea 持久性而添加——不再有 textarea）

**保留：**
- WebSocket 连接、重连逻辑、事件队列
- 重新加载处理器（服务器推送时 `window.location.reload()`）
- `window.toggleSelect()` 用于选择高亮
- `window.selectedChoice` 跟踪
- `window.brainstorm.send()` 和 `window.brainstorm.choice()`——这些与已移除的 `window.send()` 不同。它们调用 `sendEvent`，后者通过 WebSocket 记录到服务器。对自定义完整文档页面有用。

**收窄：**
- 点击处理器：仅捕获 `[data-choice]` 点击，而非所有按钮/链接。当浏览器是反馈通道时需要广泛捕获；现在仅用于选择跟踪。

**添加：**
- 在 `data-choice` 点击时，更新选择指示器栏文本以显示选择了哪个选项。

**从 `window.brainstorm` API 移除：**
- `brainstorm.sendToClaude`——不再存在

### `visual-companion.md`（技能指令）

**重写"The Loop"章节**为上述非阻塞流程。移除所有对以下内容的引用：
- `wait-for-feedback.sh`
- `TaskOutput` 阻塞
- 超时/重试逻辑（600s 超时、30 分钟上限）
- 描述 `send-to-claude` JSON 的 "User Feedback Format" 章节

**替换为：**
- 新循环（编写 HTML → 结束轮次 → 用户在终端响应 → 读取 `.events` → 迭代）
- `.events` 文件格式文档
- 终端消息是主要反馈的指导；`.events` 提供完整浏览器交互流以获取附加上下文

**保留：**
- 服务器启动/关闭指令
- 内容片段 vs 完整文档指导
- CSS 类参考和可用组件
- 设计提示（按问题缩放保真度、每屏幕 2-4 个选项等）

### `wait-for-feedback.sh`

**完全删除。**

### `tests/brainstorm-server/server.test.js`

需要更新的测试：
- 断言片段响应中存在 `feedback-footer` 的测试——更新为断言选择指示器栏或 `<!-- CONTENT -->` 替换
- 断言 `helper.js` 包含 `send` 的测试——更新以反映收窄的 API
- 断言 `sendToClaude` CSS 变量使用的测试——移除（函数不再存在）

## 平台兼容性

服务器代码（`index.js`、`helper.js`、`frame-template.html`）完全平台无关——纯 Node.js 和浏览器 JavaScript。无 Claude Code 特定引用。已通过后台终端交互在 Codex 上证明工作。

技能指令（`visual-companion.md`）是平台自适应层。每个平台的 Claude 使用自己的工具启动服务器、读取 `.events` 等。非阻塞模型跨平台自然工作，因为它不依赖任何平台特定的阻塞原语。

## 这启用什么

- **TUI 在视觉头脑风暴期间总是响应**
- **混合输入** —— 浏览器中点击 + 终端中键入，自然合并
- **优雅降级** —— 浏览器宕机或用户不打开它？终端仍工作
- **更简单架构** —— 无后台任务、无轮询脚本、无超时管理
- **跨平台** —— 相同服务器代码在 Claude Code、Codex 和任何未来平台上工作

## 这放弃什么

- **纯浏览器反馈工作流** —— 用户必须返回终端以继续。选择指示器栏引导他们，但与旧的点击 Send 并等待流程相比多了一步。
- **来自浏览器的内联文本反馈** —— textarea 没了。所有文本反馈通过终端。这是有意的——终端是比框架中小 textarea 更好的文本输入通道。
- **浏览器 Send 上的即时响应** —— 旧系统在用户点击 Send 时立即响应。现在用户切换到终端时有间隙。实践中这是秒级，且用户可以在终端消息中添加上下文。
