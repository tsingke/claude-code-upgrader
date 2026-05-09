# claude-code-upgrader

> 跨平台 Claude Code 升级助手 · 智能识别安装方式 · 自动适配代理

> Cross-platform Claude Code upgrader with smart install detection and proxy auto-config

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-blue.svg)]()
[![Shell](https://img.shields.io/badge/shell-bash%20%7C%20PowerShell-green.svg)]()

中文 | [English](#english)

---

## 📖 项目简介

在国内升级 Claude Code 经常踩坑：

- `brew upgrade claude-code` 因网络问题下载失败
- `Connection reset by peer` / `process has already locked`
- 不知道当前是用 brew / native / npm / winget 哪种方式安装的
- 不同代理软件端口不同，配置麻烦

本项目提供 **跨平台一键升级脚本**：

- ✅ 自动识别 Claude Code 安装方式（native / brew / npm / winget / apt / dnf / apk）
- ✅ 自动检测系统代理（兼容 Clash、V2Ray、Shadowsocks、Surge、Stash、Quantumult X 等）
- ✅ 自动选择对应升级命令
- ✅ macOS / Linux / Windows 全平台支持

## ✨ 核心特性

### 智能识别安装方式

不同安装方式需要不同升级命令，脚本会自动识别：

| 安装方式 | 升级命令 | 平台 |
|---------|---------|------|
| 原生安装器（推荐） | `claude update` | 全平台 |
| Homebrew | `brew upgrade claude-code` | macOS / Linux |
| WinGet | `winget upgrade Anthropic.ClaudeCode` | Windows |
| apt/dnf/apk | `sudo apt upgrade ...` | Linux |
| npm（已弃用） | `npm update -g @anthropic-ai/claude-code` | 全平台 |

### 三层代理检测策略

```
[1] 系统代理（最可靠）
    ├ macOS:   scutil --proxy
    ├ Linux:   gsettings (GNOME) / ~/.config/kioslaverc (KDE)
    └ Windows: 注册表 HKCU\...\Internet Settings
        ↓ 失败
[2] 端口扫描 + curl 实测连通性
    扫描 7897/7890/1080/10809/6152 等常见端口
        ↓ 失败
[3] 提示用户手动输入
```

## 🚀 快速开始

### macOS / Linux

```bash
# 一行命令安装
curl -fsSL https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.sh | bash

# 让 alias 生效
source ~/.zshrc   # 或 ~/.bashrc

# 之后随时升级
upclaude
```

### Windows

```powershell
# 一行命令安装（PowerShell）
irm https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.ps1 | iex

# 让 function 生效
. $PROFILE

# 之后随时升级
upclaude
```

### 直接运行（不安装到本地）

```bash
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/scripts/upgrade.sh | bash

# Windows
irm https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/scripts/upgrade-windows.ps1 | iex
```

### 克隆仓库使用

```bash
git clone https://github.com/tsingke/claude-code-upgrader.git
cd claude-code-upgrader

# macOS / Linux
bash scripts/upgrade.sh

# Windows
powershell -ExecutionPolicy Bypass -File scripts/upgrade-windows.ps1
```

## 📋 各代理软件端口对照

脚本会自动识别，以下表格仅供参考：

| 软件 | 默认混合端口 | 平台 |
|------|-------------|------|
| Clash / ClashX | 7890 | macOS / Win |
| Clash Verge / Mihomo | 7897 | 全平台 |
| Clash for Windows | 7890 | Windows |
| V2RayN / V2RayU | 1080, 10808, 10809 | 全平台 |
| Shadowsocks-NG | 1086, 1087 | macOS |
| Surge / Stash | 6152, 6153 | macOS / iOS |
| Quantumult X | 6152 | macOS / iOS |
| Loon | 7890 | macOS / iOS |

## 🐛 常见问题

| 现象 | 处理方式 |
|------|---------|
| 三层都失败 | 在代理软件里开启「设为系统代理」或「允许局域网」 |
| `process has already locked` | 脚本会自动清理；若仍报错：`rm -f $(brew --cache)/downloads/*claude*` |
| `Connection reset by peer` | 代理节点不稳，换一个节点 |
| Windows 提示无法运行脚本 | 用 `powershell -ExecutionPolicy Bypass -File ...` 或 `irm \| iex` 方式 |
| Linux 没有 GNOME 也没有 KDE | 直接走端口扫描兜底 |
| 检测到的安装方式不对 | 脚本会按检测结果升级；若有问题，提个 Issue |

## 📦 系统要求

### macOS
- macOS 10.15+
- 已安装 Claude Code（任意方式）

### Linux
- Ubuntu 18.04+ / CentOS 7+ / Debian 10+ / Fedora 等
- bash, curl, lsof 或 ss

### Windows
- Windows 10+
- PowerShell 5.0+
- 已安装 Claude Code（任意方式）

## 🤝 贡献

欢迎提 Issue 和 PR！

特别欢迎以下贡献：
- 新代理软件端口（添加到各脚本的 `candidates` 数组）
- 新 Linux 发行版的安装方式检测
- 翻译 / 文档改进

## 📄 License

MIT © 2026

---

## English

### Overview

A cross-platform script suite that smartly upgrades `claude-code` on macOS, Linux, and Windows. It auto-detects which install method you used (native installer / Homebrew / WinGet / npm / apt-dnf-apk) and runs the matching upgrade command. It also auto-configures proxies — compatible with virtually all popular proxy clients (Clash, V2Ray, Shadowsocks, Surge, Stash, Quantumult X, etc.).

### Why?

Upgrading `claude-code` from regions with restricted internet often fails due to network issues, and prior failed downloads leave Homebrew lock files. Different install methods need different upgrade commands. This project unifies it all behind one `upclaude` command.

### Features

- **Smart install detection**: native, brew, winget, npm, apt/dnf/apk
- **3-layer proxy detection**: system proxy → port scan → manual fallback
- **Universal proxy compatibility**: works with any proxy software
- **Real connectivity testing**: verifies the proxy actually works
- **Auto cleanup** of stale Homebrew lock files

### Usage

```bash
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.sh | bash
source ~/.zshrc
upclaude

# Windows (PowerShell)
irm https://raw.githubusercontent.com/tsingke/claude-code-upgrader/main/install.ps1 | iex
. $PROFILE
upclaude
```

### License

MIT
