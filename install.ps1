# install.ps1
# 一键安装 claude-code-upgrader 并设置 PowerShell function
#
#   irm https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.ps1 | iex

$ErrorActionPreference = "Stop"

$Repo = "tsingke/claude-code-upgrader"
$InstallDir = "$env:USERPROFILE\.local\bin"
$ScriptName = "upgrade-claude.ps1"
$RawUrl = "https://raw.githubusercontent.com/$Repo/main/scripts/upgrade-windows.ps1"

Write-Host "📦 安装 claude-code-upgrader..."

if (-not (Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
}

Invoke-WebRequest -Uri $RawUrl -OutFile "$InstallDir\$ScriptName" -UseBasicParsing
Write-Host "  ✅ 已下载到 $InstallDir\$ScriptName"

# 添加到 PowerShell profile
if (-not (Test-Path $PROFILE)) {
    New-Item -ItemType File -Path $PROFILE -Force | Out-Null
}

$functionDef = @"

# claude-code-upgrader
function upclaude {
    & "$InstallDir\$ScriptName"
}
"@

$existing = Get-Content $PROFILE -Raw -ErrorAction SilentlyContinue
if ($existing -notmatch "claude-code-upgrader") {
    Add-Content -Path $PROFILE -Value $functionDef
    Write-Host "  ✅ 已添加 upclaude 函数到 PowerShell profile: $PROFILE"
} else {
    Write-Host "  upclaude 函数已存在"
}

Write-Host ""
Write-Host "🎉 安装完成！请运行以下命令使其生效："
Write-Host "   . `$PROFILE"
Write-Host ""
Write-Host "之后用以下命令升级 Claude Code："
Write-Host "   upclaude"
