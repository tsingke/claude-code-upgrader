# upgrade-windows.ps1
# 智能检测 + 三层代理检测
# 支持: native installer, WinGet, npm
#
# 使用方式:
#   irm https://raw.githubusercontent.com/<user>/claude-code-upgrader/main/scripts/upgrade-windows.ps1 | iex
#   或下载后: powershell -ExecutionPolicy Bypass -File upgrade-windows.ps1

$ErrorActionPreference = "Stop"

$script:ProxyHost = $null
$script:ProxyPort = $null
$script:InstallMethod = $null

# ========== 检测安装方式 ==========
function Detect-InstallMethod {
    Write-Host "🔎 检测 Claude Code 安装方式..."

    $cmd = Get-Command claude -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host "❌ 未找到 claude 命令，请先安装："
        Write-Host "   irm https://claude.ai/install.ps1 | iex"
        exit 1
    }

    $claudePath = $cmd.Source

    # 原生安装器
    if ($claudePath -match "\.local\\bin\\claude" -or
        $claudePath -match "AppData\\Local\\Programs\\claude") {
        $script:InstallMethod = "native"
        Write-Host "  → 原生安装器 (native)"
        return
    }

    # WinGet 安装位置
    if ($claudePath -match "WinGet\\Packages\\Anthropic") {
        $script:InstallMethod = "winget"
        Write-Host "  → WinGet"
        return
    }

    # npm
    if ($claudePath -match "npm" -or $claudePath -match "node_modules") {
        $script:InstallMethod = "npm"
        Write-Host "  → npm (deprecated)"
        return
    }

    # 兜底：检查 winget 是否管理着这个包
    try {
        $wingetCheck = winget list --id Anthropic.ClaudeCode 2>$null
        if ($wingetCheck -match "Anthropic.ClaudeCode") {
            $script:InstallMethod = "winget"
            Write-Host "  → WinGet (兜底检测)"
            return
        }
    } catch {}

    $script:InstallMethod = "native"
    Write-Host "  → 默认按 native 处理 (路径: $claudePath)"
}

# ========== 策略 1: 读 Windows 系统代理 ==========
function Detect-SystemProxy {
    Write-Host "🔍 [1/3] 读取 Windows 系统代理设置..."

    try {
        $key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings"
        $proxy = Get-ItemProperty -Path $key -ErrorAction Stop

        if ($proxy.ProxyEnable -eq 1 -and $proxy.ProxyServer) {
            # ProxyServer 可能是 "host:port" 或 "http=host:port;https=host:port"
            $server = $proxy.ProxyServer

            if ($server -match "https=([^;]+)") {
                $parts = $matches[1] -split ":"
            } elseif ($server -match "http=([^;]+)") {
                $parts = $matches[1] -split ":"
            } else {
                $parts = $server -split ":"
            }

            if ($parts.Count -eq 2) {
                $script:ProxyHost = $parts[0]
                $script:ProxyPort = $parts[1]
                Write-Host "✅ 系统代理: $($script:ProxyHost):$($script:ProxyPort)"
                return $true
            }
        }
    } catch {}

    Write-Host "  未发现系统代理"
    return $false
}

# ========== 策略 2: 扫描端口 ==========
function Detect-ByPortScan {
    Write-Host "🔍 [2/3] 扫描本机监听的代理端口..."

    $candidates = @(7897, 7890, 7891, 10809, 10808, 1080, 1086, 1087, 6152, 8080, 8118)

    foreach ($port in $candidates) {
        $listening = $false
        try {
            $conn = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction Stop
            if ($conn) { $listening = $true }
        } catch {}

        if ($listening) {
            Write-Host "  发现端口 $port"
            try {
                $proxyUrl = "http://127.0.0.1:$port"
                $req = Invoke-WebRequest -Uri "https://www.google.com" `
                    -Proxy $proxyUrl -TimeoutSec 4 -UseBasicParsing `
                    -ErrorAction Stop
                if ($req.StatusCode -eq 200) {
                    $script:ProxyHost = "127.0.0.1"
                    $script:ProxyPort = $port
                    Write-Host "✅ 端口 $port 测试通过"
                    return $true
                }
            } catch {
                Write-Host "  ✗ 端口 $port 无法访问外网，跳过"
            }
        }
    }

    return $false
}

# ========== 策略 3: 手动输入 ==========
function Ask-UserProxy {
    Write-Host "🔍 [3/3] 请手动输入代理端口"
    $p = Read-Host "端口（直接回车跳过）"
    if ($p) {
        $script:ProxyHost = "127.0.0.1"
        $script:ProxyPort = $p
        return $true
    }
    return $false
}

# ========== 执行升级 ==========
function Do-Upgrade {
    switch ($script:InstallMethod) {
        "native" {
            Write-Host "⬆️  执行: claude update"
            claude update
        }
        "winget" {
            Write-Host "⬆️  执行: winget upgrade Anthropic.ClaudeCode"
            winget upgrade Anthropic.ClaudeCode
        }
        "npm" {
            Write-Host "⬆️  执行: npm update -g @anthropic-ai/claude-code"
            npm update -g @anthropic-ai/claude-code
            Write-Host ""
            Write-Host "⚠️  npm 安装方式已被官方弃用，建议迁移到原生安装器："
            Write-Host "   irm https://claude.ai/install.ps1 | iex"
        }
    }
}

# ========== 主流程 ==========
Write-Host "============================================"
Write-Host "  Claude Code 升级助手 (Windows)"
Write-Host "============================================"
Write-Host ""

Detect-InstallMethod
Write-Host ""

if ($env:HTTPS_PROXY -or $env:https_proxy) {
    Write-Host "✅ 沿用已有 HTTPS_PROXY 环境变量"
} else {
    $found = (Detect-SystemProxy) -or (Detect-ByPortScan) -or (Ask-UserProxy)

    if ($script:ProxyPort) {
        $proxyUrl = "http://$($script:ProxyHost):$($script:ProxyPort)"
        $env:HTTPS_PROXY = $proxyUrl
        $env:HTTP_PROXY = $proxyUrl
        Write-Host "🌐 已设置代理: $proxyUrl"
    } else {
        Write-Host "⚠️  未配置代理，将直连尝试"
    }
}

Write-Host ""
Do-Upgrade
Write-Host ""
Write-Host "🎉 升级完成！"
try { claude --version } catch { Write-Host "(请重开终端运行 claude --version 确认)" }
