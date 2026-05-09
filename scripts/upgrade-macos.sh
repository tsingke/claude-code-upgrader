#!/bin/bash
# upgrade-macos.sh
# 智能检测安装方式 + 三层代理检测
# 支持: native installer, Homebrew, npm

set -e

PROXY_HOST=""
PROXY_PORT=""
INSTALL_METHOD=""

# ========== 检测 Claude Code 安装方式 ==========
detect_install_method() {
  echo "🔎 检测 Claude Code 安装方式..."

  if ! command -v claude &>/dev/null; then
    echo "❌ 未找到 claude 命令，请先安装 Claude Code"
    echo "   官方安装: curl -fsSL https://claude.ai/install.sh | bash"
    exit 1
  fi

  local claude_path
  claude_path=$(readlink -f "$(command -v claude)" 2>/dev/null || command -v claude)

  case "$claude_path" in
    *"/.local/share/claude/"* | *"/.local/bin/claude")
      INSTALL_METHOD="native"
      echo "  → 原生安装器 (native)"
      ;;
    */Caskroom/claude-code/* | /opt/homebrew/* | /usr/local/Cellar/*)
      INSTALL_METHOD="brew"
      echo "  → Homebrew (brew)"
      ;;
    */node_modules/* | */npm/* | */nvm/*)
      INSTALL_METHOD="npm"
      echo "  → npm (deprecated)"
      ;;
    *)
      # 兜底判断
      if brew list --cask claude-code &>/dev/null 2>&1; then
        INSTALL_METHOD="brew"
        echo "  → Homebrew (brew)"
      elif npm list -g @anthropic-ai/claude-code &>/dev/null 2>&1; then
        INSTALL_METHOD="npm"
        echo "  → npm (deprecated)"
      else
        INSTALL_METHOD="native"
        echo "  → 默认按 native 处理 (路径: $claude_path)"
      fi
      ;;
  esac
}

# ========== 策略 1: 读 macOS 系统代理 ==========
detect_system_proxy() {
  echo "🔍 [1/3] 读取 macOS 系统代理设置..."
  local output
  output=$(scutil --proxy 2>/dev/null)

  local enabled host port
  enabled=$(echo "$output" | awk '/HTTPSEnable/ {print $3}')
  host=$(echo "$output" | awk '/HTTPSProxy/ {print $3}')
  port=$(echo "$output" | awk '/HTTPSPort/ {print $3}')

  if [ "$enabled" = "1" ] && [ -n "$host" ] && [ -n "$port" ]; then
    PROXY_HOST=$host; PROXY_PORT=$port
    echo "✅ 系统 HTTPS 代理: $PROXY_HOST:$PROXY_PORT"; return 0
  fi

  enabled=$(echo "$output" | awk '/HTTPEnable/ {print $3}')
  host=$(echo "$output" | awk '/HTTPProxy/ {print $3}')
  port=$(echo "$output" | awk '/HTTPPort/ {print $3}')
  if [ "$enabled" = "1" ] && [ -n "$host" ] && [ -n "$port" ]; then
    PROXY_HOST=$host; PROXY_PORT=$port
    echo "✅ 系统 HTTP 代理: $PROXY_HOST:$PROXY_PORT"; return 0
  fi

  echo "  未发现系统代理"
  return 1
}

# ========== 策略 2: 扫描端口 ==========
detect_by_port_scan() {
  echo "🔍 [2/3] 扫描本机监听的代理端口..."
  local candidates=(7897 7890 7891 1080 1086 1087 10808 10809 6152 6153 8080)

  for port in "${candidates[@]}"; do
    if lsof -i ":$port" -sTCP:LISTEN -P &>/dev/null; then
      local proc
      proc=$(lsof -i ":$port" -sTCP:LISTEN -P 2>/dev/null | awk 'NR==2 {print $1}')
      echo "  发现端口 $port (进程: ${proc:-未知})"
      if curl -s --max-time 4 --proxy "http://127.0.0.1:$port" \
           https://www.google.com -o /dev/null; then
        PROXY_HOST="127.0.0.1"; PROXY_PORT=$port
        echo "✅ 端口 $port 测试通过"; return 0
      fi
    fi
  done
  return 1
}

# ========== 策略 3: 手动输入 ==========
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
      echo "⬆️  执行: claude update"
      claude update
      ;;
    brew)
      echo "🧹 清理 Homebrew 残留锁文件..."
      rm -f "$(brew --cache)"/downloads/*claude* 2>/dev/null && echo "  ✅" || echo "  (无残留)"
      echo "⬆️  执行: brew upgrade claude-code"
      brew upgrade claude-code
      ;;
    npm)
      echo "⬆️  执行: npm update -g @anthropic-ai/claude-code"
      npm update -g @anthropic-ai/claude-code
      echo ""
      echo "⚠️  npm 安装方式已被官方弃用，建议迁移到原生安装器："
      echo "   curl -fsSL https://claude.ai/install.sh | bash"
      ;;
  esac
}

# ========== 主流程 ==========
echo "============================================"
echo "  Claude Code 升级助手 (macOS)"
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
