# 来自用户反馈的 skill 改进

**日期：** 2025-11-28
**状态：** Draft
**来源：** 两个在真实开发场景中使用 superpowers 的 Claude 实例

---

## 执行摘要

两个 Claude 实例提供了来自真实开发会话的详细反馈。它们的反馈揭示了当前 skill 中存在的**系统性缺口**，这些缺口让可预防的 bug 即使在遵循 skill 的情况下也被发布。

**关键洞察：** 这些是问题报告，而不仅是解决方案提案。问题是真实的；解决方案需要仔细评估。

**关键主题：**
1. **验证缺口**——我们验证操作成功，但没验证它们达成了预期结果
2. **进程卫生**——后台进程在 subagent 之间累积并互相干扰
3. **上下文优化**——subagent 得到太多无关信息
4. **缺少自省**——在交接前没有提示批判自己的工作
5. **Mock 安全**——mock 可能偏离接口而未被检测
6. **skill 激活**——skill 存在但未被读取/使用

---

## 已识别的问题

### 问题 1：配置变更验证缺口

**发生了什么：**
- subagent 测试"OpenAI 集成"
- 设置 `OPENAI_API_KEY` 环境变量
- 收到状态 200 响应
- 报告"OpenAI 集成工作正常"
- **但是**响应包含 `"model": "claude-sonnet-4-20250514"`——实际上使用的是 Anthropic

**根本原因：**
`verification-before-completion` 检查操作是否成功，但不检查结果是否反映了预期的配置变更。

**影响：** 高——对集成测试产生虚假信心，bug 被发布到生产环境

**典型失败模式：**
- 切换 LLM provider → 验证状态 200 但不检查模型名
- 启用 feature flag → 验证无错误但不检查 feature 是否激活
- 变更环境 → 验证部署成功但不检查环境变量

---

### 问题 2：后台进程累积

**发生了什么：**
- 会话中分派了多个 subagent
- 每个都启动了后台服务器进程
- 进程累积（4+ 个服务器在运行）
- 残留进程仍占用端口
- 后来的 E2E 测试命中了配置错误的残留服务器
- 令人困惑/不正确的测试结果

**根本原因：**
subagent 是无状态的——不知道之前 subagent 的进程。没有清理协议。

**影响：** 中高——测试命中错误的服务器，虚假的通过/失败，调试困惑

---

### 问题 3：subagent prompt 中的上下文膨胀

**发生了什么：**
- 标准做法：给 subagent 完整 plan 文件阅读
- 实验：只给任务 + 模式 + 文件 + 验证命令
- 结果：更快、更聚焦，单次完成更常见

**根本原因：**
subagent 在无关的 plan 章节上浪费 token 和注意力。

**影响：** 中——执行更慢，更多失败尝试

**有效的做法：**
```
You are adding a single E2E test to packnplay's test suite.

**Your task:** Add `TestE2E_FeaturePrivilegedMode` to `pkg/runner/e2e_test.go`

**What to test:** A local devcontainer feature that requests `"privileged": true`
in its metadata should result in the container running with `--privileged` flag.

**Follow the exact pattern of TestE2E_FeatureOptionValidation** (at the end of the file)

**After writing, run:** `go test -v ./pkg/runner -run TestE2E_FeaturePrivilegedMode -timeout 5m`
```

---

### 问题 4：交接前没有自省

**发生了什么：**
- 添加了自省 prompt："Look at your work with fresh eyes - what could be better?"
- Task 5 的实现者识别出失败测试源于实现 bug，而非测试 bug
- 追溯到第 99 行：`strings.Join(metadata.Entrypoint, " ")` 创建了无效的 Docker 语法
- 没有自省，本会只报告"测试失败"而没有根本原因

**根本原因：**
实现者在报告完成前不会自然地退一步批判自己的工作。

**影响：** 中——本可由实现者发现的 bug 被交给 reviewer

---

### 问题 5：mock-接口漂移

**发生了什么：**
```typescript
// Interface defines close()
interface PlatformAdapter {
  close(): Promise<void>;
}

// Code (BUGGY) calls cleanup()
await adapter.cleanup();

// Mock (MATCHES BUG) defines cleanup()
vi.mock('web-adapter', () => ({
  WebAdapter: vi.fn().mockImplementation(() => ({
    cleanup: vi.fn().mockResolvedValue(undefined),  // Wrong!
  })),
}));
```
- 测试通过
- 运行时崩溃："adapter.cleanup is not a function"

**根本原因：**
mock 从有 bug 的代码调用派生，而非从接口定义派生。TypeScript 无法捕获方法名错误的内联 mock。

**影响：** 高——测试给出虚假信心，运行时崩溃

**为什么 testing-anti-patterns 没能阻止这个：**
该 skill 覆盖了测试 mock 行为和在不理解的情况下 mock，但没有覆盖"从接口派生 mock，而非实现"这一具体模式。

---

### 问题 6：代码 reviewer 文件访问

**发生了什么：**
- 分派了代码 reviewer subagent
- 找不到测试文件："The file doesn't appear to exist in the repository"
- 文件实际存在
- reviewer 不知道要先显式读取它

**根本原因：**
reviewer prompt 没有包含显式的文件读取指令。

**影响：** 低中——review 失败或不完整

---

### 问题 7：修复工作流延迟

**发生了什么：**
- 实现者在自省时识别出 bug
- 实现者知道修复方法
- 当前工作流：报告 → 我分派 fixer → fixer 修复 → 我验证
- 额外的往返增加延迟而无增值

**根本原因：**
当实现者已经诊断出问题时，实现者和 fixer 角色之间生硬分离。

**影响：** 低——延迟，但无正确性问题

---

### 问题 8：skill 未被读取

**发生了什么：**
- `testing-anti-patterns` skill 存在
- 人和 subagent 都没在写测试前读它
- 本可以预防一些问题（虽然不是全部——见问题 5）

**根本原因：**
没有强制 subagent 读取相关 skill。没有 prompt 包含 skill 读取。

**影响：** 中——skill 投资不被使用即被浪费

---

## 拟议改进

### 1. verification-before-completion：添加配置变更验证

**新增章节：**

```markdown
## Verifying Configuration Changes

When testing changes to configuration, providers, feature flags, or environment:

**Don't just verify the operation succeeded. Verify the output reflects the intended change.**

### Common Failure Pattern

Operation succeeds because *some* valid config exists, but it's not the config you intended to test.

### Examples

| Change | Insufficient | Required |
|--------|-------------|----------|
| Switch LLM provider | Status 200 | Response contains expected model name |
| Enable feature flag | No errors | Feature behavior actually active |
| Change environment | Deploy succeeds | Logs/vars reference new environment |
| Set credentials | Auth succeeds | Authenticated user/context is correct |

### Gate Function

```
BEFORE claiming configuration change works:

1. IDENTIFY: What should be DIFFERENT after this change?
2. LOCATE: Where is that difference observable?
   - Response field (model name, user ID)
   - Log line (environment, provider)
   - Behavior (feature active/inactive)
3. RUN: Command that shows the observable difference
4. VERIFY: Output contains expected difference
5. ONLY THEN: Claim configuration change works

Red flags:
  - "Request succeeded" without checking content
  - Checking status code but not response body
  - Verifying no errors but not positive confirmation
```

**Why this works:**
Forces verification of INTENT, not just operation success.
```

---

### 2. subagent-driven-development：为 E2E 测试添加进程卫生

**新增章节：**

```markdown
## Process Hygiene for E2E Tests

When dispatching subagents that start services (servers, databases, message queues):

### Problem

Subagents are stateless - they don't know about processes started by previous subagents. Background processes persist and can interfere with later tests.

### Solution

**Before dispatching E2E test subagent, include cleanup in prompt:**

```
BEFORE starting any services:
1. Kill existing processes: pkill -f "<service-pattern>" 2>/dev/null || true
2. Wait for cleanup: sleep 1
3. Verify port free: lsof -i :<port> && echo "ERROR: Port still in use" || echo "Port free"

AFTER tests complete:
1. Kill the process you started
2. Verify cleanup: pgrep -f "<service-pattern>" || echo "Cleanup successful"
```

### Example

```
Task: Run E2E test of API server

Prompt includes:
"Before starting the server:
- Kill any existing servers: pkill -f 'node.*server.js' 2>/dev/null || true
- Verify port 3001 is free: lsof -i :3001 && exit 1 || echo 'Port available'

After tests:
- Kill the server you started
- Verify: pgrep -f 'node.*server.js' || echo 'Cleanup verified'"
```

### Why This Matters

- Stale processes serve requests with wrong config
- Port conflicts cause silent failures
- Process accumulation slows system
- Confusing test results (hitting wrong server)
```

**权衡分析：**
- 给 prompt 添加样板
- 但避免非常令人困惑的调试
- 对 E2E 测试 subagent 值得

---

### 3. subagent-driven-development：添加精简上下文选项

**修改 Step 2：Execute Task with Subagent**

**之前：**
```
Read that task carefully from [plan-file].
```

**之后：**
```
## Context Approaches

**Full Plan (default):**
Use when tasks are complex or have dependencies:
```
Read Task N from [plan-file] carefully.
```

**Lean Context (for independent tasks):**
Use when task is standalone and pattern-based:
```
You are implementing: [1-2 sentence task description]

File to modify: [exact path]
Pattern to follow: [reference to existing function/test]
What to implement: [specific requirement]
Verification: [exact command to run]

[Do NOT include full plan file]
```

**Use lean context when:**
- Task follows existing pattern (add similar test, implement similar feature)
- Task is self-contained (doesn't need context from other tasks)
- Pattern reference is sufficient (e.g., "follow TestE2E_FeatureOptionValidation")

**Use full plan when:**
- Task has dependencies on other tasks
- Requires understanding of overall architecture
- Complex logic that needs context
```

**示例：**
```
Lean context prompt:

"You are adding a test for privileged mode in devcontainer features.

File: pkg/runner/e2e_test.go
Pattern: Follow TestE2E_FeatureOptionValidation (at end of file)
Test: Feature with `"privileged": true` in metadata results in `--privileged` flag
Verify: go test -v ./pkg/runner -run TestE2E_FeaturePrivilegedMode -timeout 5m

Report: Implementation, test results, any issues."
```

**Why this works:**
Reduces token usage, increases focus, faster completion when appropriate.

---

### 4. subagent-driven-development：添加自省步骤

**修改 Step 2：Execute Task with Subagent**

**添加到 prompt 模板：**

```
When done, BEFORE reporting back:

Take a step back and review your work with fresh eyes.

Ask yourself:
- Does this actually solve the task as specified?
- Are there edge cases I didn't consider?
- Did I follow the pattern correctly?
- If tests are failing, what's the ROOT CAUSE (implementation bug vs test bug)?
- What could be better about this implementation?

If you identify issues during this reflection, fix them now.

Then report:
- What you implemented
- Self-reflection findings (if any)
- Test results
- Files changed
```

**Why this works:**
Catches bugs implementer can find themselves before handoff. Documented case: identified entrypoint bug through self-reflection.

**权衡：**
每个任务增加约 30 秒，但在 review 前就捕获了问题。

---

### 5. requesting-code-review：添加显式文件读取

**修改 code-reviewer 模板：**

**在开头添加：**

```markdown
## Files to Review

BEFORE analyzing, read these files:

1. [List specific files that changed in the diff]
2. [Files referenced by changes but not modified]

Use Read tool to load each file.

If you cannot find a file:
- Check exact path from diff
- Try alternate locations
- Report: "Cannot locate [path] - please verify file exists"

DO NOT proceed with review until you've read the actual code.
```

**Why this works:**
Explicit instruction prevents "file not found" issues.

---

### 6. testing-anti-patterns：添加 mock-接口漂移反模式

**新增 Anti-Pattern 6：**

```markdown
## Anti-Pattern 6: Mocks Derived from Implementation

**The violation:**
```typescript
// Code (BUGGY) calls cleanup()
await adapter.cleanup();

// Mock (MATCHES BUG) has cleanup()
const mock = {
  cleanup: vi.fn().mockResolvedValue(undefined)
};

// Interface (CORRECT) defines close()
interface PlatformAdapter {
  close(): Promise<void>;
}
```

**Why this is wrong:**
- Mock encodes the bug into the test
- TypeScript can't catch inline mocks with wrong method names
- Test passes because both code and mock are wrong
- Runtime crashes when real object is used

**The fix:**
```typescript
// ✅ GOOD: Derive mock from interface

// Step 1: Open interface definition (PlatformAdapter)
// Step 2: List methods defined there (close, initialize, etc.)
// Step 3: Mock EXACTLY those methods

const mock = {
  initialize: vi.fn().mockResolvedValue(undefined),
  close: vi.fn().mockResolvedValue(undefined),  // From interface!
};

// Now test FAILS because code calls cleanup() which doesn't exist
// That failure reveals the bug BEFORE runtime
```

### Gate Function

```
BEFORE writing any mock:

  1. STOP - Do NOT look at the code under test yet
  2. FIND: The interface/type definition for the dependency
  3. READ: The interface file
  4. LIST: Methods defined in the interface
  5. MOCK: ONLY those methods with EXACTLY those names
  6. DO NOT: Look at what your code calls

  IF your test fails because code calls something not in mock:
    ✅ GOOD - The test found a bug in your code
    Fix the code to call the correct interface method
    NOT the mock

  Red flags:
    - "I'll mock what the code calls"
    - Copying method names from implementation
    - Mock written without reading interface
    - "The test is failing so I'll add this method to the mock"
```

**Detection:**

When you see runtime error "X is not a function" and tests pass:
1. Check if X is mocked
2. Compare mock methods to interface methods
3. Look for method name mismatches
```

**Why this works:**
Directly addresses the failure pattern from feedback.

---

### 7. subagent-driven-development：要求测试 subagent 读取 skill

**当任务涉及测试时添加到 prompt 模板：**

```markdown
BEFORE writing any tests:

1. Read testing-anti-patterns skill:
   Use Skill tool: superpowers:testing-anti-patterns

2. Apply gate functions from that skill when:
   - Writing mocks
   - Adding methods to production classes
   - Mocking dependencies

This is NOT optional. Tests that violate anti-patterns will be rejected in review.
```

**Why this works:**
Ensures skills are actually used, not just exist.

**权衡：**
每个任务增加时间，但预防整类 bug。

---

### 8. subagent-driven-development：允许实现者修复自识别的问题

**修改 Step 2：**

**当前：**
```
Subagent reports back with summary of work.
```

**拟议：**
```
Subagent performs self-reflection, then:

IF self-reflection identifies fixable issues:
  1. Fix the issues
  2. Re-run verification
  3. Report: "Initial implementation + self-reflection fix"

ELSE:
  Report: "Implementation complete"

Include in report:
- Self-reflection findings
- Whether fixes were applied
- Final verification results
```

**Why this works:**
Reduces latency when implementer already knows the fix. Documented case: would have saved one round-trip for entrypoint bug.

**权衡：**
prompt 略复杂，但端到端更快。

---

## 实现 plan

### Phase 1：高影响、低风险（先做）

1. **verification-before-completion：配置变更验证**
   - 清晰的增补，不改变现有内容
   - 解决高影响问题（测试中的虚假信心）
   - 文件：`skills/verification-before-completion/SKILL.md`

2. **testing-anti-patterns：mock-接口漂移**
   - 添加新反模式，不修改现有
   - 解决高影响问题（运行时崩溃）
   - 文件：`skills/testing-anti-patterns/SKILL.md`

3. **requesting-code-review：显式文件读取**
   - 简单添加到模板
   - 修复具体问题（reviewer 找不到文件）
   - 文件：`skills/requesting-code-review/SKILL.md`

### Phase 2：中等改动（谨慎测试）

4. **subagent-driven-development：进程卫生**
   - 新增章节，不改工作流
   - 解决中高影响（测试可靠性）
   - 文件：`skills/subagent-driven-development/SKILL.md`

5. **subagent-driven-development：自省**
   - 修改 prompt 模板（较高风险）
   - 但有文档证明能捕获 bug
   - 文件：`skills/subagent-driven-development/SKILL.md`

6. **subagent-driven-development：skill 读取要求**
   - 增加 prompt 开销
   - 但确保 skill 被实际使用
   - 文件：`skills/subagent-driven-development/SKILL.md`

### Phase 3：优化（先验证）

7. **subagent-driven-development：精简上下文选项**
   - 增加复杂性（两种方式）
   - 需要验证不会引起混乱
   - 文件：`skills/subagent-driven-development/SKILL.md`

8. **subagent-driven-development：允许实现者修复**
   - 改变工作流（较高风险）
   - 优化，而非 bug 修复
   - 文件：`skills/subagent-driven-development/SKILL.md`

---

## 待解决问题

1. **精简上下文方式：**
   - 是否应将其设为基于模式的任务的默认？
   - 如何决定使用哪种方式？
   - 过度精简而遗漏重要上下文的风险？

2. **自省：**
   - 是否会显著拖慢简单任务？
   - 是否只应应用于复杂任务？
   - 如何防止"反思疲劳"使其变成走过场？

3. **进程卫生：**
   - 应该放在 subagent-driven-development 还是单独的 skill？
   - 是否适用于 E2E 测试之外的工作流？
   - 如何处理进程应该持久存在的情况（开发服务器）？

4. **skill 读取强制：**
   - 是否应要求所有 subagent 读取相关 skill？
   - 如何防止 prompt 过长？
   - 过度文档化而失去焦点的风险？

---

## 成功指标

如何知道这些改进有效？

1. **配置验证：**
   - 零次"测试通过但使用了错误配置"
   - Jesse 不再说"那不是你以为在测试的东西"

2. **进程卫生：**
   - 零次"测试命中错误的服务器"
   - E2E 测试运行期间无端口冲突错误

3. **mock-接口漂移：**
   - 零次"测试通过但运行时因缺失方法崩溃"
   - mock 与接口之间无方法名不匹配

4. **自省：**
   - 可衡量：实现者报告是否包含自省发现？
   - 定性：到达 code review 的 bug 是否更少？

5. **skill 读取：**
   - subagent 报告引用 skill gate 函数
   - code review 中反模式违规更少

---

## 风险与缓解

### 风险：prompt 膨胀
**问题：** 添加所有这些要求让 prompt 难以承受
**缓解：**
- 分阶段实现（不要一次添加全部）
- 让部分添加有条件（E2E 卫生仅用于 E2E 测试）
- 考虑不同任务类型的模板

### 风险：分析瘫痪
**问题：** 过多反思/验证拖慢执行
**缓解：**
- 保持 gate 函数快速（秒级，非分钟级）
- 初期让精简上下文可选
- 监控任务完成时间

### 风险：虚假安全感
**问题：** 遵循清单不保证正确性
**缓解：**
- 强调 gate 函数是下限，不是上限
- 在 skill 中保留"运用判断"的措辞
- 文档化 skill 捕获常见失败，而非所有失败

### 风险：skill 分歧
**问题：** 不同 skill 给出冲突建议
**缓解：**
- 跨所有 skill 审查改动以求一致
- 文档化 skill 如何交互（Integration 章节）
- 部署前用真实场景测试

---

## 建议

**立即推进 Phase 1：**
- verification-before-completion：配置变更验证
- testing-anti-patterns：mock-接口漂移
- requesting-code-review：显式文件读取

**在最终确定前与 Jesse 测试 Phase 2：**
- 获取自省影响的反馈
- 验证进程卫生方式
- 确认 skill 读取要求值得开销

**Phase 3 待验证后进行：**
- 精简上下文需要真实世界测试
- 实现者修复工作流变更需要谨慎评估

这些改动解决了用户记录的真实问题，同时最小化让 skill 变糟的风险。
