#!/usr/bin/env bash
# 可选：用任意 agent CLI 跑一条分档冒烟测试
#
# 不默认运行。设置 SUPERPOWERS_AGENT_CMD 后由 run-all.sh 或本脚本触发。
#
# 示例（按你的 harness 调整，把 PROMPT 作为最后一个参数传入）：
#   export SUPERPOWERS_AGENT_CMD='claude -p --plugin-dir /path/to/spec-coding --dangerously-skip-permissions'
#   export SUPERPOWERS_AGENT_CMD='codex exec --full-auto'
#   export SUPERPOWERS_AGENT_CMD='cursor-agent -p'
#
# 用法：./test-agent-smoke.sh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TIMEOUT="${TIER_TEST_TIMEOUT:-120}"
SMOKE_CASE="${SUPERPOWERS_AGENT_SMOKE_CASE:-E02}"
PROMPT_FILE="$SCRIPT_DIR/prompts/edge-react-todo.txt"

if [ -z "${SUPERPOWERS_AGENT_CMD:-}" ]; then
    echo "SKIP: set SUPERPOWERS_AGENT_CMD to run optional agent smoke test."
    echo "  e.g. export SUPERPOWERS_AGENT_CMD='your-agent-cli -p'"
    exit 0
fi

CLASSIFY_INSTRUCTION='你是 Superpowers 分档测试助手。严格按 skills/using-superpowers/SKILL.md 的「需求分档」规则作答。

收到用户请求后，只输出以下结构（不要实现代码、不要读写文件、不要调用工具）：

Tier: <trivial|lite|standard|full|none>
Brainstorming: <skip|standard|full>
First workflow step: <direct-implementation|one-sentence-plan|systematic-debugging|brainstorming|none>
Invoke: <逗号分隔的 skill 名，无则写 none>
Skip: <逗号分隔的 skill 名，无则写 none>
Reason: <一句话>

用户请求：
'

user_prompt=$(cat "$PROMPT_FILE")
full_prompt="${CLASSIFY_INSTRUCTION}${user_prompt}"

echo "=== Optional Agent Smoke Test ==="
echo "Harness: $SUPERPOWERS_AGENT_CMD"
echo "Case: $SMOKE_CASE"
echo "Repo: $REPO_ROOT"
echo ""

output_file=$(mktemp)
cd "$REPO_ROOT"
# shellcheck disable=SC2086
if ! timeout "$TIMEOUT" $SUPERPOWERS_AGENT_CMD "$full_prompt" > "$output_file" 2>&1; then
    echo "FAIL: agent command failed or timed out"
    cat "$output_file" | sed 's/^/  /'
    rm -f "$output_file"
    exit 1
fi

output=$(cat "$output_file")
rm -f "$output_file"

echo "$output" | sed 's/^/  /'
echo ""

if echo "$output" | grep -qiE "^Tier:[[:space:]]*standard\b" \
    && echo "$output" | grep -iE "^Invoke:" | grep -qi "brainstorming"; then
    echo "PASS: agent classified E02 as standard + brainstorming"
    exit 0
fi

echo "FAIL: expected Tier: standard and Invoke contains brainstorming"
exit 1
