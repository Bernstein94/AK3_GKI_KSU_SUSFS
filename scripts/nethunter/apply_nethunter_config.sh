#!/usr/bin/env bash
# apply_nethunter_config.sh
#
# 将 NetHunter 所需的内核配置写入 gki_defconfig。
# 按内核版本分片：5.x (5.10/5.15) 与 6.x (6.6/6.12/6.18) 使用不同的 Kconfig 符号集，
# 避免在旧内核上引用不存在的符号导致 bazel defconfig 校验失败。
#
# 用法：
#   ./scripts/nethunter/apply_nethunter_config.sh <defconfig> [kernel_version]
#
# kernel_version 如 "5.15"、"6.12"；脚本自动映射为 "5.x" 或 "6.x" 分片。
set -euo pipefail

if [ "$#" -lt 1 ]; then
  echo "用法: $0 <defconfig> [kernel_version]" >&2
  exit 2
fi

DEFCONFIG="$1"
KERNEL_VER_INPUT="${2:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NET_HUNTER_CONFIG_DIR="${NET_HUNTER_CONFIG_DIR:-$(cd "${SCRIPT_DIR}/../../config/nethunter" && pwd)}"

if [ ! -f "$DEFCONFIG" ]; then
  echo "错误: defconfig 不存在: $DEFCONFIG" >&2
  exit 1
fi

# 将内核版本映射为分片名：5.x 或 6.x
map_kernel_ver() {
  local ver="$1"
  case "$ver" in
    5.10|5.15) echo "5.x" ;;
    6.1|6.6|6.12|6.18) echo "6.x" ;;
    *) echo "unknown" ;;
  esac
}

KERNEL_SLICE=""
if [ -n "$KERNEL_VER_INPUT" ]; then
  KERNEL_SLICE="$(map_kernel_ver "$KERNEL_VER_INPUT")"
fi

# 将单行配置追加到 defconfig（幂等，不重复）
append_unique() {
  local target="$1" line="$2"
  if ! grep -q "^${line%%=*}=$" "$target" 2>/dev/null; then
    echo "$line" >> "$target"
  fi
}

# 应用一个分片配置文件到 defconfig
apply_fragment() {
  local fragment="$1"
  if [ -f "$fragment" ]; then
    echo "应用 NetHunter 分片: $fragment"
    while IFS= read -r line || [ -n "$line" ]; do
      [[ -z "$line" || "$line" == \#* ]] && continue
      append_unique "$DEFCONFIG" "$line"
    done < "$fragment"
  else
    echo "警告: 分片不存在，跳过: $fragment" >&2
  fi
}

# 应用内置 (=y) 和模块 (=m) 配置到 defconfig
if [ "$KERNEL_SLICE" = "5.x" ] || [ "$KERNEL_SLICE" = "6.x" ]; then
  apply_fragment "${NET_HUNTER_CONFIG_DIR}/kernel-${KERNEL_SLICE}.config"
  apply_fragment "${NET_HUNTER_CONFIG_DIR}/modules-${KERNEL_SLICE}.config"
else
  echo "警告: 无法识别内核版本 '${KERNEL_VER_INPUT:-<空>}'，跳过配置分片" >&2
fi

echo "NetHunter 配置已应用 ✅ (内核分片: ${KERNEL_SLICE:-未知})"
