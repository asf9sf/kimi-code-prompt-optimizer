#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${PATCH_FILE:-$SCRIPT_DIR/../patches/kimi-code-prompt-optimizer.patch}"

TARGET="${1:-${KIMI_SRC_DIR:-}}"
if [ -z "$TARGET" ]; then
  if [ -f "packages/agent-core-v2/package.json" ] && [ -d "apps/desktop" ]; then
    TARGET="$(pwd)"
  else
    echo "用法: bash revert-patch.sh [kimi-code源码目录]" >&2
    exit 2
  fi
fi

if [ ! -f "$PATCH_FILE" ]; then
  echo "错误：找不到补丁文件 $PATCH_FILE" >&2
  exit 1
fi
PATCH_ABS="$(cd "$(dirname "$PATCH_FILE")" && pwd)/$(basename "$PATCH_FILE")"
REPO="$(cd "$TARGET" && pwd)"

echo "目标仓库：$REPO"
echo "正在检查可回滚性..."

if ! git -C "$REPO" apply -R --check "$PATCH_ABS" >/dev/null 2>&1; then
  if git -C "$REPO" apply --check "$PATCH_ABS" >/dev/null 2>&1; then
    echo "提示：当前源码未应用本补丁，无需回滚。"
    exit 0
  fi
  echo "错误：无法干净回滚。git apply 诊断信息：" >&2
  git -C "$REPO" apply -R --check "$PATCH_ABS" >&2 || true
  echo "若你在应用补丁后又手动改过这些文件，git apply -R 会拒绝覆盖以避免丢失你的改动。" >&2
  echo "请先用 git diff 查看并备份你对这些文件的新增改动，再执行回滚。" >&2
  exit 1
fi

git -C "$REPO" apply -R "$PATCH_ABS"
rmdir "$REPO/packages/agent-core-v2/src/features/promptOptimization" 2>/dev/null || true
rmdir "$REPO/packages/agent-core-v2/test/features/promptOptimization" 2>/dev/null || true

echo "成功：补丁已完整回滚，源码恢复到应用补丁前的状态（未跟踪的新建文件也已删除）。"
