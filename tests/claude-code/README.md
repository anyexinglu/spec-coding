# Claude Code Skills 测试

使用 Claude Code CLI 对 superpowers skills 进行自动化测试。

## 概述

本测试套件验证 skill 是否被正确加载，以及 Claude 是否按预期遵循它们。测试以无头模式（`claude -p`）调用 Claude Code 并验证行为。

## 前置条件

- 已安装 Claude Code CLI 并在 PATH 中（`claude --version` 应可用）
- 已安装本地 superpowers plugin（安装方式见主 README）

## 运行测试

### 运行所有快速测试（推荐）：
```bash
./run-skill-tests.sh
```

### 运行集成测试（较慢，10-30 分钟）：
```bash
./run-skill-tests.sh --integration
```

### 运行指定测试：
```bash
./run-skill-tests.sh --test test-subagent-driven-development.sh
```

### 运行并显示详细输出：
```bash
./run-skill-tests.sh --verbose
```

### 设置自定义超时：
```bash
./run-skill-tests.sh --timeout 1800  # 集成测试用 30 分钟
```

## 测试结构

### test-helpers.sh
skill 测试的通用函数：
- `run_claude "prompt" [timeout]` - 带 prompt 运行 Claude
- `assert_contains output pattern name` - 验证 pattern 存在
- `assert_not_contains output pattern name` - 验证 pattern 不存在
- `assert_count output pattern count name` - 验证精确出现次数
- `assert_order output pattern_a pattern_b name` - 验证顺序
- `create_test_project` - 创建临时测试目录
- `create_test_plan project_dir` - 创建示例 plan 文件

### 测试文件

每个测试文件：
1. source `test-helpers.sh`
2. 使用特定 prompt 运行 Claude Code
3. 通过断言验证预期行为
4. 成功返回 0，失败返回非 0

## 测试示例

```bash
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/test-helpers.sh"

echo "=== Test: My Skill ==="

# 询问 Claude 关于该 skill 的信息
output=$(run_claude "What does the my-skill skill do?" 30)

# 验证响应
assert_contains "$output" "expected behavior" "Skill describes behavior"

echo "=== All tests passed ==="
```

## 当前测试

### 快速测试（默认运行）

#### test-subagent-driven-development.sh
测试 skill 内容和要求（约 2 分钟）：
- skill 的加载和可访问性
- 工作流顺序（spec 合规先于代码质量）
- 自我 review 要求已记录
- plan 读取效率已记录
- spec 合规 reviewer 的怀疑态度已记录
- review 循环已记录
- 任务上下文提供已记录

### 集成测试（使用 --integration 标志）

#### test-subagent-driven-development-integration.sh
完整工作流执行测试（约 10-30 分钟）：
- 创建带 Node.js 配置的真实测试项目
- 创建含 2 个任务的实现 plan
- 使用 subagent-driven-development 执行 plan
- 验证实际行为：
  - plan 在开始时读取一次（而非每个任务都读）
  - 完整任务文本在 subagent prompt 中提供
  - subagent 在报告前进行自我 review
  - spec 合规 review 先于代码质量 review
  - spec reviewer 独立阅读代码
  - 产出了可用的实现
  - 测试通过
  - 创建了正确的 git commit

**它测试什么：**
- 工作流端到端确实可用
- 我们的改进确实被应用
- subagent 正确遵循 skill
- 最终代码功能完备并经过测试

#### test-worktree-native-preference.sh
对 using-git-worktrees skill 的 RED-GREEN-REFACTOR 验证（约 5 分钟）：
- RED：不含 Step 1a 的 skill——agent 应使用 `git worktree add`
- GREEN：含 Step 1a 的 skill——agent 应使用原生的 EnterWorktree 工具
- PRESSURE：在紧急情境下与 GREEN 相同，且预先存在 `.worktrees/`
- 演练场景 `worktree-creation-under-pressure.yaml` 仅覆盖 PRESSURE 阶段

## 添加新测试

1. 创建新测试文件：`test-<skill-name>.sh`
2. source test-helpers.sh
3. 使用 `run_claude` 和断言编写测试
4. 在 `run-skill-tests.sh` 的测试列表中添加
5. 赋予可执行权限：`chmod +x test-<skill-name>.sh`

## 超时注意事项

- 默认超时：每个测试 5 分钟
- Claude Code 响应可能需要一些时间
- 如有需要可用 `--timeout` 调整
- 测试应聚焦，避免运行时间过长

## 调试失败的测试

使用 `--verbose` 可以看到 Claude 的完整输出：
```bash
./run-skill-tests.sh --verbose --test test-subagent-driven-development.sh
```

不加 verbose 时，仅失败的测试会显示输出。

## CI/CD 集成

在 CI 中运行：
```bash
# 为 CI 环境显式设置超时
./run-skill-tests.sh --timeout 900

# 退出码 0 = 成功，非 0 = 失败
```

## 注意事项

- 测试验证的是 skill 的*指令*，而非完整执行
- 完整工作流测试会非常慢
- 聚焦于验证关键 skill 要求
- 测试应具有确定性
- 避免测试实现细节
