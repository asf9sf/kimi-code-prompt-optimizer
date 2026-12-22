#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${PATCH_FILE:-$SCRIPT_DIR/../patches/kimi-code-prompt-optimizer.patch}"

usage() {
  echo "用法: bash apply-patch.sh [kimi-code源码目录]"
  echo "也可通过环境变量 KIMI_SRC_DIR 指定目录，通过 PATCH_FILE 指定补丁路径。"
}

TARGET="${1:-${KIMI_SRC_DIR:-}}"
if [ -z "$TARGET" ]; then
  if [ -f "packages/agent-core-v2/package.json" ] && [ -d "apps/desktop" ]; then
    TARGET="$(pwd)"
  else
    usage >&2
    exit 2
  fi
fi

if [ ! -f "$PATCH_FILE" ]; then
  echo "错误：找不到补丁文件 $PATCH_FILE" >&2
  exit 1
fi
PATCH_ABS="$(cd "$(dirname "$PATCH_FILE")" && pwd)/$(basename "$PATCH_FILE")"

if [ ! -d "$TARGET/packages/agent-core-v2" ] || [ ! -d "$TARGET/apps/desktop" ]; then
  echo "错误：$TARGET 不像 kimi-code 源码仓库根目录（缺少 packages/agent-core-v2 或 apps/desktop）。" >&2
  exit 1
fi

REPO="$(cd "$TARGET" && pwd)"
echo "目标仓库：$REPO"
echo "补丁文件：$PATCH_ABS"

if git -C "$REPO" apply -R --check "$PATCH_ABS" >/dev/null 2>&1; then
  echo "检测结果：补丁已经应用过了，无需重复应用。"
  exit 0
fi

if ! git -C "$REPO" apply --check "$PATCH_ABS"; then
  echo "错误：补丁无法干净应用到当前源码树。" >&2
  echo "建议：基于上游基线 commit 33e51cc68f9a2ed4e019ea5d4fcd4088dc2abff7 的干净检出应用；" >&2
  echo "若源码有其他改动，请先备份/暂存改动，或使用 scripts/build-desktop.sh 在独立目录构建。" >&2
  exit 1
fi

git -C "$REPO" apply "$PATCH_ABS"
echo "成功：提示词优化器补丁已应用（共 31 个文件，含 12 个新文件）。"
echo "说明：脚本不会执行 git add / git commit，你可以随时运行 revert-patch.sh 回滚。"
