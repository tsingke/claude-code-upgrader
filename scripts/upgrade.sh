#!/bin/bash
# upgrade.sh
# Unix 平台入口（自动判断 macOS / Linux 后调用对应脚本）
# 也是远程一行命令安装时的目标脚本
#
#   curl -fsSL https://raw.githubusercontent.com/<user>/claude-code-upgrader/main/scripts/upgrade.sh | bash

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
OS="$(uname -s)"

case "$OS" in
  Darwin)
    if [ -f "$SCRIPT_DIR/upgrade-macos.sh" ]; then
      bash "$SCRIPT_DIR/upgrade-macos.sh"
    else
      # 远程一行命令场景：从 GitHub 拉取
      curl -fsSL "https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/scripts/upgrade-macos.sh" | bash
    fi
    ;;
  Linux)
    if [ -f "$SCRIPT_DIR/upgrade-linux.sh" ]; then
      bash "$SCRIPT_DIR/upgrade-linux.sh"
    else
      curl -fsSL "https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/scripts/upgrade-linux.sh" | bash
    fi
    ;;
  *)
    echo "❌ 不支持的操作系统: $OS"
    echo "   Windows 用户请运行 PowerShell 脚本:"
    echo "   irm https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/scripts/upgrade-windows.ps1 | iex"
    exit 1
    ;;
esac
