#!/bin/bash
# install.sh
# 一键安装 claude-code-upgrader 到 ~/.local/bin 并配置 alias
#
#   curl -fsSL https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.sh | bash

set -e

REPO="tsingke/claude-code-upgrader"
INSTALL_DIR="$HOME/.local/bin"
SCRIPT_NAME="upgrade-claude.sh"
ALIAS_NAME="upclaude"

OS="$(uname -s)"
case "$OS" in
  Darwin) RAW_FILE="upgrade-macos.sh" ;;
  Linux)  RAW_FILE="upgrade-linux.sh" ;;
  *)
    echo "❌ install.sh 只支持 macOS / Linux"
    echo "   Windows 用户请运行: irm https://raw.githubusercontent.com/$REPO/main/install.ps1 | iex"
    exit 1
    ;;
esac

RAW_URL="https://raw.githubusercontent.com/$REPO/main/scripts/$RAW_FILE"

echo "📦 安装 claude-code-upgrader..."
mkdir -p "$INSTALL_DIR"
curl -fsSL "$RAW_URL" -o "$INSTALL_DIR/$SCRIPT_NAME"
chmod +x "$INSTALL_DIR/$SCRIPT_NAME"
echo "  ✅ 已下载到 $INSTALL_DIR/$SCRIPT_NAME"

# 选 shell 配置
if [ -n "${ZSH_VERSION:-}" ] || [ "${SHELL:-}" = "/bin/zsh" ] || [ "${SHELL:-}" = "/usr/bin/zsh" ]; then
  RC_FILE="$HOME/.zshrc"
elif [ -n "${BASH_VERSION:-}" ] || [ -f "$HOME/.bashrc" ]; then
  RC_FILE="$HOME/.bashrc"
else
  RC_FILE="$HOME/.profile"
fi

ALIAS_LINE="alias $ALIAS_NAME='bash $INSTALL_DIR/$SCRIPT_NAME'"
if ! grep -qF "$ALIAS_LINE" "$RC_FILE" 2>/dev/null; then
  {
    echo ""
    echo "# claude-code-upgrader"
    echo "$ALIAS_LINE"
  } >> "$RC_FILE"
  echo "  ✅ alias 已添加到 $RC_FILE"
else
  echo "  alias 已存在"
fi

echo ""
echo "🎉 安装完成！请运行："
echo "   source $RC_FILE"
echo ""
echo "之后用以下命令升级 Claude Code："
echo "   $ALIAS_NAME"
