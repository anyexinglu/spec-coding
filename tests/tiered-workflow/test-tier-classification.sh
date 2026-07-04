#!/usr/bin/env bash
# 分档测试：本地规则引擎，无需任何 agent CLI 或 API
# 用法：./test-tier-classification.sh [case-id]
exec "$(cd "$(dirname "$0")" && pwd)/test-tier-rules.sh" "${1:-}"
