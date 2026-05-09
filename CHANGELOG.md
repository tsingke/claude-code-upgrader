# Changelog

## [2.0.0] - 2026-05-10

### Added
- **Cross-platform support**: macOS / Linux / Windows
- **Smart install detection**: auto-detects native installer / Homebrew / WinGet / npm / apt / dnf / apk
- Picks the correct upgrade command based on install method
- Linux script reads GNOME/KDE proxy settings
- Windows PowerShell script reads Internet Settings registry
- Separate `install.sh` and `install.ps1` for one-line setup
- Unix entry script (`upgrade.sh`) auto-routes to macOS or Linux variant

### Changed
- Project restructured into per-platform scripts under `scripts/`
- README rewrites with platform-specific install instructions

## [1.0.0] - 2026-05-10

### Added
- Initial release (macOS only)
- Three-layer proxy detection: system proxy → port scan → manual input
- Compatibility with Clash, Clash Verge, V2Ray, Shadowsocks, Surge, Stash, Quantumult X, Loon
- Automatic Homebrew lock file cleanup
- Real-world proxy connectivity testing via curl
- Bilingual README (Chinese / English)
