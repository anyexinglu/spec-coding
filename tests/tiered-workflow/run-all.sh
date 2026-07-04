#!/usr/bin/env bash
# 运行三档工作流全部测试（仅需 bash + node，不依赖任何 agent CLI）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

if ! command -v node &>/dev/null; then
    echo "ERROR: node is required"
    exit 1
fi

echo "========================================"
echo " Tiered Workflow Test Suite"
echo "========================================"
echo ""

STATIC_OK=0
RULES_OK=0

echo ">>> Static tests"
if "$SCRIPT_DIR/test-static.sh"; then
    STATIC_OK=1
fi
echo ""

echo ">>> Classification tests"
if "$SCRIPT_DIR/test-tier-classification.sh"; then
    RULES_OK=1
fi
echo ""

if [ -n "${SUPERPOWERS_AGENT_CMD:-}" ]; then
    echo ">>> Optional agent smoke test"
    if "$SCRIPT_DIR/test-agent-smoke.sh"; then
        echo "Agent smoke: PASS"
    else
        echo "Agent smoke: FAIL"
        exit 1
    fi
    echo ""
fi

echo "========================================"
echo " Results"
echo "========================================"
[ "$STATIC_OK" -eq 1 ] && echo "Static:         PASS" || echo "Static:         FAIL"
[ "$RULES_OK" -eq 1 ] && echo "Classification: PASS" || echo "Classification: FAIL"

if [ "$STATIC_OK" -eq 1 ] && [ "$RULES_OK" -eq 1 ]; then
    exit 0
fi
exit 1
