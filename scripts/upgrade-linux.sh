#!/bin/bash
# upgrade-linux.sh
# 智能检测 + 三层代理检测
# 支持: native installer, Homebrew (Linuxbrew), apt/dnf/apk, npm

set -e

PROXY_HOST=""
PROXY_PORT=""
INSTALL_METHOD=""

# ========== 检测安装方式 ==========
detect_install_method() {
  echo "🔎 检测 Claude Code 安装方式..."

  if ! command -v claude &>/dev/null; then
    echo "❌ 未找到 claude 命令，请先安装："
    echo "   curl -fsSL https://claude.ai/install.sh | bash"
    exit 1
  fi

  local claude_path
  claude_path=$(readlink -f "$(command -v claude)" 2>/dev/null || command -v claude)

  case "$claude_path" in
    *"/.local/share/claude/"* | *"/.local/bin/claude")
      INSTALL_METHOD="native"
      echo "  → 原生安装器 (native)"
      ;;
    /home/linuxbrew/* | *"/Cellar/"*)
      INSTALL_METHOD="brew"
      echo "  → Homebrew (Linuxbrew)"
      ;;
    /usr/bin/claude | /usr/local/bin/claude)
      # 可能是 apt/dnf/apk 安装的
      if command -v dpkg &>/dev/null && dpkg -l claude-code 2>/dev/null | grep -q '^ii'; then
        INSTALL_METHOD="apt"; echo "  → apt"
      elif command -v rpm &>/dev/null && rpm -q claude-code &>/dev/null; then
        INSTALL_METHOD="dnf"; echo "  → dnf/yum"
      elif command -v apk &>/dev/null && apk info -e claude-code &>/dev/null; then
        INSTALL_METHOD="apk"; echo "  → apk"
      else
        INSTALL_METHOD="native"; echo "  → 默认按 native 处理"
      fi
      ;;
    */node_modules/* | */npm/* | */nvm/*)
      INSTALL_METHOD="npm"; echo "  → npm (deprecated)"
      ;;
    *)
      INSTALL_METHOD="native"; echo "  → 默认按 native 处理 (路径: $claude_path)"
      ;;
  esac
}

# ========== 策略 1: 读取系统代理 ==========
detect_system_proxy() {
  echo "🔍 [1/3] 读取系统代理..."

  # 1a. 环境变量（已在主流程检查过，这里跳过）

  # 1b. GNOME 桌面
  if command -v gsettings &>/dev/null; then
    local mode host port
    mode=$(gsettings get org.gnome.system.proxy mode 2>/dev/null | tr -d "'")
    if [ "$mode" = "manual" ]; then
      host=$(gsettings get org.gnome.system.proxy.https host 2>/dev/null | tr -d "'")
      port=$(gsettings get org.gnome.system.proxy.https port 2>/dev/null)
      if [ -n "$host" ] && [ "$port" != "0" ] && [ -n "$port" ]; then
        PROXY_HOST=$host; PROXY_PORT=$port
        echo "✅ GNOME HTTPS 代理: $PROXY_HOST:$PROXY_PORT"; return 0
      fi
      host=$(gsettings get org.gnome.system.proxy.http host 2>/dev/null | tr -d "'")
      port=$(gsettings get org.gnome.system.proxy.http port 2>/dev/null)
      if [ -n "$host" ] && [ "$port" != "0" ] && [ -n "$port" ]; then
        PROXY_HOST=$host; PROXY_PORT=$port
        echo "✅ GNOME HTTP 代理: $PROXY_HOST:$PROXY_PORT"; return 0
      fi
    fi
  fi

  # 1c. KDE
  if [ -f "$HOME/.config/kioslaverc" ]; then
    local kde_proxy
    kde_proxy=$(grep -E "^httpsProxy=" "$HOME/.config/kioslaverc" 2>/dev/null | cut -d= -f2-)
    if [ -n "$kde_proxy" ]; then
      PROXY_HOST=$(echo "$kde_proxy" | sed 's|http[s]*://||' | cut -d: -f1)
      PROXY_PORT=$(echo "$kde_proxy" | sed 's|http[s]*://||' | cut -d: -f2 | tr -d ' ')
      if [ -n "$PROXY_HOST" ] && [ -n "$PROXY_PORT" ]; then
        echo "✅ KDE 代理: $PROXY_HOST:$PROXY_PORT"; return 0
      fi
    fi
  fi

  echo "  未发现桌面环境代理设置"
  return 1
}

# ========== 策略 2: 扫描端口 ==========
detect_by_port_scan() {
  echo "🔍 [2/3] 扫描本机监听的代理端口..."
  local candidates=(7897 7890 7891 1080 1086 1087 10808 10809 6152 8080 8118)

  # Linux 优先用 ss，回退到 lsof / netstat
  local check_listening
  if command -v ss &>/dev/null; then
    check_listening() { ss -tlnp 2>/dev/null | grep -q ":$1 "; }
  elif command -v lsof &>/dev/null; then
    check_listening() { lsof -i ":$1" -sTCP:LISTEN -P &>/dev/null; }
  else
    check_listening() { netstat -tlnp 2>/dev/null | grep -q ":$1 "; }
  fi

  for port in "${candidates[@]}"; do
    if check_listening "$port"; then
      echo "  发现端口 $port"
      if curl -s --max-time 4 --proxy "http://127.0.0.1:$port" \
           https://www.google.com -o /dev/null; then
        PROXY_HOST="127.0.0.1"; PROXY_PORT=$port
        echo "✅ 端口 $port 测试通过"; return 0
      fi
    fi
  done
  return 1
}

ask_user_proxy() {
  echo "🔍 [3/3] 请手动输入代理端口"
  read -rp "端口（直接回车跳过）: " p
  [ -n "$p" ] && PROXY_HOST="127.0.0.1" && PROXY_PORT=$p && return 0
  return 1
}

# ========== 执行升级 ==========
do_upgrade() {
  case "$INSTALL_METHOD" in
    native)
      echo "⬆️  执行: claude update"; claude update ;;
    brew)
      echo "🧹 清理 Homebrew 残留..."
      rm -f "$(brew --cache)"/downloads/*claude* 2>/dev/null && echo "  ✅" || echo "  (无残留)"
      echo "⬆️  执行: brew upgrade claude-code"; brew upgrade claude-code ;;
    apt)
      echo "⬆️  执行: sudo apt update && sudo apt install --only-upgrade claude-code"
      sudo apt update && sudo apt install --only-upgrade claude-code ;;
    dnf)
      echo "⬆️  执行: sudo dnf upgrade claude-code"; sudo dnf upgrade claude-code ;;
    apk)
      echo "⬆️  执行: sudo apk upgrade claude-code"; sudo apk upgrade claude-code ;;
    npm)
      echo "⬆️  执行: npm update -g @anthropic-ai/claude-code"
      npm update -g @anthropic-ai/claude-code
      echo ""
      echo "⚠️  npm 安装方式已被官方弃用，建议迁移到原生安装器："
      echo "   curl -fsSL https://claude.ai/install.sh | bash" ;;
  esac
}

# ========== 主流程 ==========
echo "============================================"
echo "  Claude Code 升级助手 (Linux)"
echo "============================================"
echo ""

detect_install_method
echo ""

if [ -n "$https_proxy" ] || [ -n "$HTTPS_PROXY" ]; then
  echo "✅ 沿用已有 https_proxy 环境变量"
else
  detect_system_proxy || detect_by_port_scan || ask_user_proxy || true

  if [ -n "$PROXY_PORT" ]; then
    export https_proxy="http://$PROXY_HOST:$PROXY_PORT"
    export http_proxy="http://$PROXY_HOST:$PROXY_PORT"
    export all_proxy="http://$PROXY_HOST:$PROXY_PORT"
    echo "🌐 已设置代理: $https_proxy"
  else
    echo "⚠️  未配置代理，将直连尝试"
  fi
fi

echo ""
do_upgrade
echo ""
echo "🎉 升级完成！"
claude --version 2>/dev/null || echo "(请重开终端运行 claude --version 确认)"
