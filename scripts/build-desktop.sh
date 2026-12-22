#!/usr/bin/env bash
set -euo pipefail

# Kimi Code Desktop「提示词优化器」一键源码构建脚本（Windows + Git Bash）。
# 所有下载、缓存、pnpm store、Electron 缓存、临时目录均强制放在非 C 盘路径。

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_FILE="${PATCH_FILE:-$SCRIPT_DIR/../patches/kimi-code-prompt-optimizer.patch}"
UPSTREAM_COMMIT="${UPSTREAM_COMMIT:-33e51cc68f9a2ed4e019ea5d4fcd4088dc2abff7}"

KIMI_SRC_DIR="${KIMI_SRC_DIR:-F:/jubensha2/src/kimi-code-prompt-opt}"
KIMI_BUILD_CACHE="${KIMI_BUILD_CACHE:-F:/jubensha2/.cache/kimi-prompt-opt-build}"
PNPM_VERSION="${PNPM_VERSION:-10.33.0}"
NPM_REGISTRY="${NPM_REGISTRY:-https://registry.npmmirror.com}"
ELECTRON_MIRROR="${ELECTRON_MIRROR:-https://npmmirror.com/mirrors/electron/}"
EB_BINARIES_MIRROR="${EB_BINARIES_MIRROR:-https://npmmirror.com/mirrors/electron-builder-binaries/}"
NODE_VERSION_FALLBACK="${NODE_VERSION_FALLBACK:-v24.24.0}"
NODE_DIST_MIRROR="${NODE_DIST_MIRROR:-https://npmmirror.com/mirrors/node}"
WIN_TARGETS="${WIN_TARGETS:-nsis}"

to_win_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -m "$1"
  else
    printf '%s' "$1"
  fi
}

to_msys_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -u "$1"
  else
    printf '%s' "$1"
  fi
}

assert_non_c_path() {
  local label="$1" raw="$2" win
  win="$(to_win_path "$raw")"
  case "$win" in
    [cC]:/*|[cC]:\\*)
      echo "[错误] $label 不能位于 C 盘：$raw（解析为 $win）" >&2
      exit 1
      ;;
    //*)
      echo "[错误] $label 不能是网络共享路径：$raw" >&2
      exit 1
      ;;
  esac
}

KIMI_SRC_WIN="$(to_win_path "$KIMI_SRC_DIR")"
CACHE_WIN="$(to_win_path "$KIMI_BUILD_CACHE")"
assert_non_c_path "KIMI_SRC_DIR" "$KIMI_SRC_WIN"
assert_non_c_path "KIMI_BUILD_CACHE" "$CACHE_WIN"

PATCH_ABS="$(cd "$(dirname "$PATCH_FILE")" && pwd)/$(basename "$PATCH_FILE")"
PATCH_WIN="$(to_win_path "$PATCH_ABS")"

mkdir -p \
  "$CACHE_WIN/tmp" \
  "$CACHE_WIN/npm" \
  "$CACHE_WIN/corepack" \
  "$CACHE_WIN/xdg" \
  "$CACHE_WIN/pnpm-home" \
  "$CACHE_WIN/pnpm-store" \
  "$CACHE_WIN/electron" \
  "$CACHE_WIN/electron-builder" \
  "$CACHE_WIN/pnpm-cli" \
  "$CACHE_WIN/node" \
  "$CACHE_WIN/tools"

# Node 子进程读取 Windows 格式（F:/...）的 TEMP/TMP；bash 内部 PATH 使用 MSYS 格式。
export npm_config_cache="$CACHE_WIN/npm"
export npm_config_registry="$NPM_REGISTRY"
export COREPACK_HOME="$CACHE_WIN/corepack"
export XDG_CACHE_HOME="$CACHE_WIN/xdg"
export PNPM_HOME="$CACHE_WIN/pnpm-home"
export pnpm_config_store_dir="$CACHE_WIN/pnpm-store"
export ELECTRON_CACHE="$CACHE_WIN/electron"
export electron_config_cache="$CACHE_WIN/electron"
export ELECTRON_MIRROR
export ELECTRON_BUILDER_CACHE="$CACHE_WIN/electron-builder"
export ELECTRON_BUILDER_BINARIES_MIRROR="$EB_BINARIES_MIRROR"
export CSC_IDENTITY_AUTO_DISCOVERY=false
export KIMI_SKIP_DESKTOP_PTY_REBUILD=1
export RAYON_NUM_THREADS=2
export TEMP="$CACHE_WIN/tmp"
export TMP="$CACHE_WIN/tmp"
export TMPDIR="$CACHE_WIN/tmp"
export CI=false

node_version_ok() {
  local ver major minor patch
  ver="$("$1" -p "process.versions.node")"
  major="${ver%%.*}"
  minor="$(printf '%s' "$ver" | cut -d. -f2)"
  patch="$(printf '%s' "$ver" | cut -d. -f3)"
  if [ "$major" -gt 24 ] 2>/dev/null; then return 0; fi
  if [ "$major" -eq 24 ] 2>/dev/null && [ "$minor" -gt 16 ] 2>/dev/null; then return 0; fi
  if [ "$major" -eq 24 ] 2>/dev/null && [ "$minor" -eq 16 ] 2>/dev/null && [ "${patch:-0}" -ge 0 ] 2>/dev/null; then return 0; fi
  return 1
}

NODE_EXE=""
NODE_CANDIDATES=()
if [ -n "${KIMI_NODE_HOME:-}" ]; then
  NODE_CANDIDATES+=("$(to_msys_path "$KIMI_NODE_HOME")/node.exe")
fi
NODE_CANDIDATES+=("$(to_msys_path "$CACHE_WIN/node")/node-v$NODE_VERSION_FALLBACK-win-x64/node.exe")
if [ -d "/f/jubensha2/.cache/node24/node-v24.24.0-win-x64" ]; then
  NODE_CANDIDATES+=("/f/jubensha2/.cache/node24/node-v24.24.0-win-x64/node.exe")
fi
NODE_CANDIDATES+=("node")

for cand in "${NODE_CANDIDATES[@]}"; do
  if command -v "$cand" >/dev/null 2>&1; then
    resolved="$(command -v "$cand")"
    if node_version_ok "$resolved"; then
      NODE_EXE="$resolved"
      break
    fi
  fi
done

if [ -z "$NODE_EXE" ]; then
  echo "[Node] 未找到 Node >= 24.16.0，正在从镜像下载 Node $NODE_VERSION_FALLBACK 到非 C 盘缓存目录..."
  NODE_ZIP="$CACHE_WIN/node/node-$NODE_VERSION_FALLBACK-win-x64.zip"
  NODE_URL="$NODE_DIST_MIRROR/$NODE_VERSION_FALLBACK/node-$NODE_VERSION_FALLBACK-win-x64.zip"
  curl.exe -fL --retry 3 --connect-timeout 20 -o "$(to_win_path "$NODE_ZIP")" "$NODE_URL"
  /c/Windows/System32/tar.exe -xf "$(to_win_path "$NODE_ZIP")" -C "$(to_win_path "$CACHE_WIN/node")"
  NODE_EXE="$(to_msys_path "$CACHE_WIN/node/node-$NODE_VERSION_FALLBACK-win-x64/node.exe")"
  if ! node_version_ok "$NODE_EXE"; then
    echo "[错误] 下载的 Node 版本校验失败。" >&2
    exit 1
  fi
fi

NODE_DIR_MSYS="$(cd "$(dirname "$NODE_EXE")" && pwd)"
export PATH="$NODE_DIR_MSYS:$PATH"
NODE_NPM_CLI="$NODE_DIR_MSYS/node_modules/npm/bin/npm-cli.js"
echo "[环境] Node: $("$NODE_DIR_MSYS/node.exe" -v) ($NODE_DIR_MSYS)"

PNPM_CJS_WIN="$CACHE_WIN/pnpm-cli/node_modules/pnpm/bin/pnpm.cjs"
PNPM_CJS_MSYS="$(to_msys_path "$PNPM_CJS_WIN")"
if [ ! -f "$PNPM_CJS_MSYS" ]; then
  echo "[pnpm] 安装 pnpm@$PNPM_VERSION 到非 C 盘目录 $CACHE_WIN/pnpm-cli ..."
  "$NODE_DIR_MSYS/node.exe" "$NODE_NPM_CLI" install \
    --prefix "$CACHE_WIN/pnpm-cli" \
    --cache "$CACHE_WIN/npm" \
    --registry "$NPM_REGISTRY" \
    --no-audit --no-fund \
    "pnpm@$PNPM_VERSION"
fi
run_pnpm() {
  "$NODE_DIR_MSYS/node.exe" "$PNPM_CJS_MSYS" --store-dir "$CACHE_WIN/pnpm-store" "$@"
}

# 让 electron-builder 识别 pnpm 并用 PnpmNodeModulesCollector 收集依赖（否则会回退 npm 遍历软链接树）。
export npm_config_user_agent="pnpm/$PNPM_VERSION node/${NODE_VERSION_FALLBACK} win32 x64"
export npm_execpath="$PNPM_CJS_WIN"
export PATH="$(to_msys_path "$CACHE_WIN/pnpm-cli/node_modules/.bin"):$PATH"

echo "[源码] 准备 kimi-code 源码目录：$KIMI_SRC_WIN"
if [ ! -d "$KIMI_SRC_WIN/.git" ]; then
  mkdir -p "$(dirname "$KIMI_SRC_WIN")"
  git clone https://github.com/MoonshotAI/kimi-code "$KIMI_SRC_WIN"
  git -C "$KIMI_SRC_WIN" checkout --detach "$UPSTREAM_COMMIT"
fi

REPO="$(to_msys_path "$KIMI_SRC_WIN")"
if git -C "$REPO" apply -R --check "$PATCH_WIN" >/dev/null 2>&1; then
  echo "[补丁] 检测到补丁已应用，跳过 git apply。"
elif git -C "$REPO" apply --check "$PATCH_WIN"; then
  echo "[补丁] 应用提示词优化器补丁..."
  git -C "$REPO" apply "$PATCH_WIN"
else
  echo "[错误] 补丁无法干净应用到 $KIMI_SRC_WIN 的当前 HEAD。" >&2
  echo "若该目录已存在其他改动，请清理或更换 KIMI_SRC_DIR 后重试（基线 commit：$UPSTREAM_COMMIT）。" >&2
  exit 1
fi

cd "$REPO"
if [ "${SKIP_PNPM_INSTALL:-0}" != "1" ] || [ ! -d "node_modules/.pnpm" ]; then
  echo "[依赖] pnpm install（frozen-lockfile, ignore-scripts, npmmirror，store 在非 C 盘）..."
  run_pnpm install --frozen-lockfile --ignore-scripts --registry="$NPM_REGISTRY" --store-dir "$CACHE_WIN/pnpm-store"
fi

DESKTOP_DIR="$REPO/apps/desktop"
EB_PKG_JSON="$DESKTOP_DIR/node_modules/electron-builder/package.json"
VITE_PKG_JSON="$DESKTOP_DIR/node_modules/vite/package.json"
TSDOWN_PKG_JSON="$DESKTOP_DIR/node_modules/tsdown/package.json"
for pkg_json in "$EB_PKG_JSON" "$VITE_PKG_JSON" "$TSDOWN_PKG_JSON"; do
  if [ ! -f "$pkg_json" ]; then
    echo "[错误] 依赖缺失：$pkg_json（pnpm install 可能未成功完成）" >&2
    exit 1
  fi
done

resolve_bin() {
  "$NODE_DIR_MSYS/node.exe" -e 'const fs=require("fs"),p=require("path");const j=JSON.parse(fs.readFileSync(process.argv[1],"utf8"));const b=typeof j.bin==="string"?j.bin:j.bin[process.argv[2]];console.log(p.resolve(p.dirname(process.argv[1]),b));' "$1" "$2"
}
EB_CLI="$(resolve_bin "$EB_PKG_JSON" electron-builder)"
VITE_CLI="$(resolve_bin "$VITE_PKG_JSON" vite)"
TSDOWN_CLI="$(resolve_bin "$TSDOWN_PKG_JSON" tsdown)"

if [ ! -f "$DESKTOP_DIR/node_modules/electron/dist/electron.exe" ]; then
  echo "[Electron] 下载 Electron Windows 二进制到非 C 盘缓存..."
  (cd "$DESKTOP_DIR/node_modules/electron" && "$NODE_DIR_MSYS/node.exe" install.js)
fi

if [ ! -f "$DESKTOP_DIR/resources-stage/windows-bash/usr/bin/bash.exe" ] || [ "${FORCE_WINDOWS_BASH:-0}" = "1" ]; then
  echo "[Windows-Bash] 下载并组装内置 Bash 运行时（缓存位于 apps/desktop/resources-stage，非 C 盘）..."
  (cd "$DESKTOP_DIR" && "$NODE_DIR_MSYS/node.exe" scripts/prepare-windows-bash.mjs)
fi

MSVC_READY=0
VSWHERE="C:\\Program Files (x86)\\Microsoft Visual Studio\\Installer\\vswhere.exe"
if [ -f "$(to_msys_path "$VSWHERE")" ]; then
  VS_INSTALL="$("$(to_msys_path "$VSWHERE")" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>/dev/null | tr -d '\r' || true)"
  if [ -n "$VS_INSTALL" ] && [ -f "$(to_msys_path "$VS_INSTALL")/VC/Auxiliary/Build/vcvars64.bat" ]; then
    MSVC_READY=1
  fi
fi

if [ "$MSVC_READY" = "1" ]; then
  echo "[原生工具] 检测到 MSVC C++ 工具链，编译 Windows 截图窗口枚举辅助程序..."
  (cd "$DESKTOP_DIR" && "$NODE_DIR_MSYS/node.exe" native/screenshot-window-list/build.mjs)
else
  echo "[原生工具] 未检测到 MSVC（vswhere/VC.Tools），跳过截图浮层辅助 exe。"
  echo "           仅影响 Windows 截图浮层的原生窗口贴边定位；主程序与提示词优化器不受影响。"
fi

LOCAL_CFG="$DESKTOP_DIR/electron-builder.prompt-opt.local.cjs"
cat > "$LOCAL_CFG" <<'EOF'
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const base = require('./electron-builder.config.cjs');

const extraResources = (base.extraResources || []).filter((entry) => {
  if (!entry || typeof entry.from !== 'string') return true;
  const abs = path.resolve(__dirname, entry.from);
  if (!fs.existsSync(abs)) return false;
  if (entry.from === 'native/screenshot-window-list/dist') {
    return fs.existsSync(path.join(abs, 'screenshot-window-list.exe'));
  }
  return true;
});

module.exports = {
  ...base,
  npmRebuild: false,
  extraResources,
};
EOF
trap 'rm -f "$LOCAL_CFG"' EXIT

cd "$DESKTOP_DIR"
echo "[构建] vite 渲染层产物 (desktop-dist/)..."
"$NODE_DIR_MSYS/node.exe" "$VITE_CLI" build --config vite.renderer.config.ts

echo "[构建] tsdown 主进程/preload 产物 (out/)..."
"$NODE_DIR_MSYS/node.exe" "$TSDOWN_CLI" --config tsdown.config.ts

echo "[打包] electron-builder --win --x64 目标：$WIN_TARGETS ..."
TARGET_ARGS=()
for t in $WIN_TARGETS; do
  TARGET_ARGS+=("$t")
done
"$NODE_DIR_MSYS/node.exe" "$EB_CLI" --projectDir "$KIMI_SRC_WIN" --config electron-builder.prompt-opt.local.cjs --win "${TARGET_ARGS[@]}" --x64

echo ""
echo "=============================================="
echo "构建完成！产物目录：$KIMI_SRC_WIN\\apps\\desktop\\dist-app"
ls -lh "$DESKTOP_DIR/dist-app" 2>/dev/null || true
echo "免安装版目录：$KIMI_SRC_WIN\\apps\\desktop\\dist-app\\win-unpacked"
echo "=============================================="
