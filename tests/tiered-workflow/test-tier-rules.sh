#!/usr/bin/env bash
# 规则分档测试（仅需 node，不依赖 agent CLI / API）
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
node "$SCRIPT_DIR/classify-tier.mjs" "${1:-}"
