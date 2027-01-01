# Changelog

All notable changes to TermuxKDE are documented here. This project follows [Semantic Versioning](https://semver.org/).

## [2.0.0] - 2027-01-01

### Fixed
- Removed the call to the deleted `check_terminal_size` function that printed `command not found` on every run.
- `DEBIAN_FRONTEND=noninteractive` is now exported instead of being set only on the `yes` side of a pipeline.
- `curl ... | bash` no longer breaks the `[Y/n]` confirmation (`read` falls back to `/dev/tty`).
- `startplasma` now sets `DISPLAY`, `XDG_RUNTIME_DIR`, XDG dirs and starts Plasma via `dbus-launch`; errors go to `start.log` instead of `/dev/null`.
- `stoplasma` uses exact process names (`pkill -x`) and removes stale X11 lock/socket files.
- MOTD box alignment fixed; MOTD is interactive-shell only and disableable via `TERMUXKDE_NO_MOTD=1`.
- Uninstaller stops the session first, removes `x11-repo`, cleans both `.bashrc` and `.zshrc` via markers (including v1 legacy blocks), and deletes itself last.
- Session "data used" replaced with an approximate installed disk footprint computed without `bc`.
- Unified author name (`MRX7014`) in `LICENSE`, banner and README; removed "All Rights Reserved" contradiction with MIT.

### Added
- Preflight checks (Termux prefix, free space, root warning, Termux:X11 app detection).
- CLI options: `--yes`, `--no-motd`, `--debug`, `--version`, `--help`.
- Timestamped logs, install state file, and `trap` for clean interruption handling.
- Proper Termux shebang (`$PREFIX/bin/bash` path) in all generated scripts.
- Clean vector banner (`assets/banner.svg`), CI with `shellcheck` + `bash -n`, issue templates, `CONTRIBUTING.md`, `SECURITY.md`, `.gitignore`, `.editorconfig`.

### Removed
- Obsolete `ncurses-utils` / `88x35` terminal-size requirements from README.
- Garbled 965 KB `assets/banner.png` (replaced by `assets/banner.svg`).

## [1.0.0] - 2026

- Initial release: automated `x11-repo`, `termux-x11-nightly`, `plasma`, `kde-applications` installer with `startplasma`, `stoplasma`, `TermuxKDE-Remove` and MOTD.
