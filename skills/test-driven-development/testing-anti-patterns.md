# 测试反模式

**何时加载本参考：** 编写或修改测试、添加 mock，或 tempted to add test-only methods to production code 时。

## 概述

测试必须验证真实行为，而非 mock 行为。mock 是隔离的手段，不是被测试的对象。

**核心原则：** 测试代码做了什么，而不是 mock 做了什么。

**遵循严格的 TDD 可以防止这些反模式。**

## 铁律

```
1. NEVER test mock behavior
2. NEVER add test-only methods to production classes
3. NEVER mock without understanding dependencies
```

## 反模式 1：测试 mock 行为

**违规之处：**
```typescript
// ❌ BAD: Testing that the mock exists
test('renders sidebar', () => {
  render(<Page />);
  expect(screen.getByTestId('sidebar-mock')).toBeInTheDocument();
});
```

**为什么这是错的：**
- 你在验证 mock 是否工作，而不是组件是否工作
- mock 存在时测试通过，不存在时失败
- 对真实行为毫无说明

**你的人类搭档的纠正：** "我们是在测试 mock 的行为吗？"

**修复方法：**
```typescript
// ✅ GOOD: Test real component or don't mock it
test('renders sidebar', () => {
  render(<Page />);  // Don't mock sidebar
  expect(screen.getByRole('navigation')).toBeInTheDocument();
});

// OR if sidebar must be mocked for isolation:
// Don't assert on the mock - test Page's behavior with sidebar present
```

### 门控函数

```
BEFORE asserting on any mock element:
  Ask: "Am I testing real component behavior or just mock existence?"

  IF testing mock existence:
    STOP - Delete the assertion or unmock the component

  Test real behavior instead
```

## 反模式 2：生产代码中的测试专用方法

**违规之处：**
```typescript
// ❌ BAD: destroy() only used in tests
class Session {
  async destroy() {  // Looks like production API!
    await this._workspaceManager?.destroyWorkspace(this.id);
    // ... cleanup
  }
}

// In tests
afterEach(() => session.destroy());
```

**为什么这是错的：**
- 生产类被测试专用代码污染
- 在生产中意外调用会很危险
- 违反 YAGNI 和关注点分离
- 把对象生命周期与实体生命周期混为一谈

**修复方法：**
```typescript
// ✅ GOOD: Test utilities handle test cleanup
// Session has no destroy() - it's stateless in production

// In test-utils/
export async function cleanupSession(session: Session) {
  const workspace = session.getWorkspaceInfo();
  if (workspace) {
    await workspaceManager.destroyWorkspace(workspace.id);
  }
}

// In tests
afterEach(() => cleanupSession(session));
```

### 门控函数

```
BEFORE adding any method to production class:
  Ask: "Is this only used by tests?"

  IF yes:
    STOP - Don't add it
    Put it in test utilities instead

  Ask: "Does this class own this resource's lifecycle?"

  IF no:
    STOP - Wrong class for this method
```

## 反模式 3：不理解依赖就 mock

**违规之处：**
```typescript
// ❌ BAD: Mock breaks test logic
test('detects duplicate server', () => {
  // Mock prevents config write that test depends on!
  vi.mock('ToolCatalog', () => ({
    discoverAndCacheTools: vi.fn().mockResolvedValue(undefined)
  }));

  await addServer(config);
  await addServer(config);  // Should throw - but won't!
});
```

**为什么这是错的：**
- 被 mock 的方法有测试依赖的副作用（写 config）
- 为了"保险"而过度 mock 破坏了实际行为
- 测试因错误原因通过，或莫名其妙失败

**修复方法：**
```typescript
// ✅ GOOD: Mock at correct level
test('detects duplicate server', () => {
  // Mock the slow part, preserve behavior test needs
  vi.mock('MCPServerManager'); // Just mock slow server startup

  await addServer(config);  // Config written
  await addServer(config);  // Duplicate detected ✓
});
```

### 门控函数

```
BEFORE mocking any method:
  STOP - Don't mock yet

  1. Ask: "What side effects does the real method have?"
  2. Ask: "Does this test depend on any of those side effects?"
  3. Ask: "Do I fully understand what this test needs?"

  IF depends on side effects:
    Mock at lower level (the actual slow/external operation)
    OR use test doubles that preserve necessary behavior
    NOT the high-level method the test depends on

  IF unsure what test depends on:
    Run test with real implementation FIRST
    Observe what actually needs to happen
    THEN add minimal mocking at the right level

  Red flags:
    - "I'll mock this to be safe"
    - "This might be slow, better mock it"
    - Mocking without understanding the dependency chain
```

## 反模式 4：不完整的 mock

**违规之处：**
```typescript
// ❌ BAD: Partial mock - only fields you think you need
const mockResponse = {
  status: 'success',
  data: { userId: '123', name: 'Alice' }
  // Missing: metadata that downstream code uses
};

// Later: breaks when code accesses response.metadata.requestId
```

**为什么这是错的：**
- **部分 mock 隐藏了结构性假设** - 你只 mock 了你知道的字段
- **下游代码可能依赖你没包含的字段** - 静默失败
- **测试通过但集成失败** - mock 不完整，真实 API 完整
- **虚假信心** - 测试对真实行为毫无证明

**铁律：** mock 真实存在的完整数据结构，而不仅是你当前测试用到的字段。

**修复方法：**
```typescript
// ✅ GOOD: Mirror real API completeness
const mockResponse = {
  status: 'success',
  data: { userId: '123', name: 'Alice' },
  metadata: { requestId: 'req-789', timestamp: 1234567890 }
  // All fields real API returns
};
```

### 门控函数

```
BEFORE creating mock responses:
  Check: "What fields does the real API response contain?"

  Actions:
    1. Examine actual API response from docs/examples
    2. Include ALL fields system might consume downstream
    3. Verify mock matches real response schema completely

  Critical:
    If you're creating a mock, you must understand the ENTIRE structure
    Partial mocks fail silently when code depends on omitted fields

  If uncertain: Include all documented fields
```

## 反模式 5：集成测试被当作事后补充

**违规之处：**
```
✅ Implementation complete
❌ No tests written
"Ready for testing"
```

**为什么这是错的：**
- 测试是实施的一部分，不是可选的后续
- TDD 本可以避免这种情况
- 没有测试就不能声称完成

**修复方法：**
```
TDD cycle:
1. Write failing test
2. Implement to pass
3. Refactor
4. THEN claim complete
```

## 当 mock 变得过于复杂时

**警示信号：**
- mock setup 比测试逻辑还长
- 为了让测试通过而 mock 一切
- mock 缺少真实组件才有的方法
- mock 改动时测试就挂

**你的人类搭档的问题：** "我们这里需要用 mock 吗？"

**考虑：** 用真实组件做集成测试往往比复杂 mock 更简单

## TDD 防止这些反模式

**TDD 为何有效：**
1. **先写测试** → 强迫你思考到底在测什么
2. **看它失败** → 确认测试测的是真实行为，而非 mock
3. **最小实现** → 不会有测试专用方法混进来
4. **真实依赖** → 在 mock 之前你看到了测试真正需要什么

**如果你在测试 mock 行为，你就违反了 TDD** - 你没先看测试对真实代码失败就加了 mock。

## 快速参考

| 反模式 | 修复 |
|--------------|-----|
| 对 mock 元素断言 | 测试真实组件或取消 mock |
| 生产代码中的测试专用方法 | 移到测试工具中 |
| 不理解就 mock | 先理解依赖，最小化 mock |
| 不完整的 mock | 完整镜像真实 API |
| 测试作为事后补充 | TDD - 测试先行 |
| 过度复杂的 mock | 考虑集成测试 |

## 警示信号

- 断言检查 `*-mock` test ID
- 只在测试文件中调用的方法
- mock setup 占测试的 >50%
- 移除 mock 后测试失败
- 无法解释为什么需要 mock
- "以防万一"而 mock

## 结论

**mock 是隔离的工具，不是被测试的对象。**

如果 TDD 揭示你在测试 mock 行为，你就走偏了。

修复：测试真实行为，或质疑你为什么在 mock。
