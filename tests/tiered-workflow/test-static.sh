#!/usr/bin/env bash
# 静态测试：验证 skill 与设计文档是否包含三档分档规则与 skill 链
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
SKILL_FILE="$REPO_ROOT/skills/using-superpowers/SKILL.md"
DESIGN_DOC="$REPO_ROOT/docs/superpowers/specs/2026-07-03-local-p2c-tiered-workflow-design.md"
BRAINSTORM_SKILL="$REPO_ROOT/skills/brainstorming/SKILL.md"

FAILURES=0

pass() { echo "  [PASS] $1"; }
fail() {
    echo "  [FAIL] $1"
    FAILURES=$((FAILURES + 1))
}

assert_file_contains() {
    local file="$1"
    local pattern="$2"
    local name="$3"
    if grep -qE "$pattern" "$file"; then
        pass "$name"
    else
        fail "$name (expected pattern in $(basename "$file"): $pattern)"
    fi
}

assert_file_not_contains() {
    local file="$1"
    local pattern="$2"
    local name="$3"
    if grep -qE "$pattern" "$file"; then
        fail "$name (unexpected pattern in $(basename "$file"): $pattern)"
    else
        pass "$name"
    fi
}

echo "=== Tiered Workflow Static Tests ==="
echo "Repo: $REPO_ROOT"
echo ""

echo "--- using-superpowers: 分档入口 ---"
assert_file_contains "$SKILL_FILE" "需求分档" "SKILL 含「需求分档」章节"
assert_file_contains "$SKILL_FILE" "trivial" "SKILL 含 trivial 档"
assert_file_contains "$SKILL_FILE" "lite" "SKILL 含 lite 档"
assert_file_contains "$SKILL_FILE" "standard" "SKILL 含 standard 档"
assert_file_contains "$SKILL_FILE" "full" "SKILL 含 full 档"
assert_file_contains "$SKILL_FILE" "2026-07-03-local-p2c-tiered-workflow-design.md" "SKILL 引用设计文档"

echo ""
echo "--- using-superpowers: 各档 skill 链 ---"
assert_file_contains "$SKILL_FILE" "瞬时 trivial" "含瞬时档说明"
assert_file_contains "$SKILL_FILE" "轻量 lite" "含轻量档说明"
assert_file_contains "$SKILL_FILE" "中等 standard" "含中等档说明"
assert_file_contains "$SKILL_FILE" "复杂 full" "含复杂档说明"

assert_file_contains "$SKILL_FILE" "verification-before-completion" "各档含 verification"
assert_file_contains "$SKILL_FILE" "brainstorming.*standard|standard.*brainstorming" "standard 链含 brainstorming"
assert_file_contains "$SKILL_FILE" "writing-plans" "standard 链含 writing-plans"
assert_file_contains "$SKILL_FILE" "executing-plans" "standard 链含 executing-plans"
assert_file_contains "$SKILL_FILE" "subagent-driven-development" "full 链含 SDD"
assert_file_contains "$SKILL_FILE" "using-git-worktrees" "full 链含 worktree"

echo ""
echo "--- using-superpowers: 简单档应跳过 ---"
assert_file_contains "$SKILL_FILE" "跳过.*brainstorming|brainstorming.*跳过" "简单档跳过 brainstorming"
assert_file_contains "$SKILL_FILE" "跳过.*writing-plans|writing-plans.*跳过" "简单档跳过 writing-plans"

echo ""
echo "--- brainstorming: 档位门控 ---"
assert_file_contains "$BRAINSTORM_SKILL" "standard" "brainstorming 含 standard 模式"
assert_file_contains "$BRAINSTORM_SKILL" "full" "brainstorming 含 full 模式"
assert_file_contains "$BRAINSTORM_SKILL" "瞬时|轻量|简单档" "brainstorming 排除简单档"

echo ""
echo "--- 设计文档: 流程与 gate ---"
assert_file_contains "$DESIGN_DOC" "简单需求" "设计文档含简单需求"
assert_file_contains "$DESIGN_DOC" "中等需求" "设计文档含中等需求"
assert_file_contains "$DESIGN_DOC" "复杂需求" "设计文档含复杂需求"
assert_file_contains "$DESIGN_DOC" "spec-document-reviewer" "中等档含 spec review"
assert_file_contains "$DESIGN_DOC" "plan-document-reviewer" "中等档含 plan review"
assert_file_contains "$DESIGN_DOC" "Gate 0" "复杂档含 Gate 定义"
assert_file_contains "$DESIGN_DOC" "vertical slices" "复杂档含 slice 拆分"

echo ""
echo "--- 用例资产 ---"
CASES_FILE="$SCRIPT_DIR/cases.md"
PROMPTS_DIR="$SCRIPT_DIR/prompts"
assert_file_contains "$CASES_FILE" "T01" "cases.md 含 trivial 用例"
assert_file_contains "$CASES_FILE" "L01" "cases.md 含 lite 用例"
assert_file_contains "$CASES_FILE" "S01" "cases.md 含 standard 用例"
assert_file_contains "$CASES_FILE" "F01" "cases.md 含 full 用例"
assert_file_contains "$CASES_FILE" "E01" "cases.md 含边界用例"

CASES_JSON="$SCRIPT_DIR/cases.json"
if [ -f "$CASES_JSON" ]; then
    local_count=$(node -e "console.log(JSON.parse(require('fs').readFileSync('$CASES_JSON','utf8')).length)")
    if [ "$local_count" -eq 17 ]; then
        pass "cases.json 含 17 条用例"
    else
        fail "cases.json 应有 17 条，实际 $local_count"
    fi
else
    fail "cases.json 缺失"
fi

echo ""
echo "--- 用例一致性 ---"
if node "$SCRIPT_DIR/classify-tier.mjs" --validate; then
    :
else
    fail "cases.json / prompts / cases.md / skill 链不一致"
fi

for script in test-static.sh test-tier-rules.sh test-tier-classification.sh run-all.sh test-agent-smoke.sh; do
    if [ -x "$SCRIPT_DIR/$script" ]; then
        pass "可执行: $script"
    else
        fail "不可执行: $script"
    fi
done

echo ""
echo "=== Summary ==="
if [ "$FAILURES" -eq 0 ]; then
    echo "All static checks passed."
    exit 0
else
    echo "$FAILURES check(s) failed."
    exit 1
fi
