<div align="center">

![TermuxKDE Banner](assets/banner.svg)

**KDE Plasma Desktop — right inside your Termux.**

[![Shell](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/Platform-Termux-000000?style=flat-square&logo=android&logoColor=white)](https://termux.dev/)
[![Desktop](https://img.shields.io/badge/Desktop-KDE%20Plasma-1d99f3?style=flat-square&logo=kde&logoColor=white)](https://kde.org/plasma-desktop/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)
[![Version](https://img.shields.io/badge/Version-2.0.0-2ea043?style=flat-square)](CHANGELOG.md)
[![Author](https://img.shields.io/badge/by-MRX7014-ff6b6b?style=flat-square)](https://github.com/mrx7014)

</div>

---

## ✦ What is TermuxKDE?

**TermuxKDE** is a fully automated installer that sets up **KDE Plasma 6** on your Android device using [Termux](https://termux.dev/) and [Termux:X11](https://github.com/termux/termux-x11) — **no root required**.

> Run a real Linux desktop on your phone. No VM. No emulator. Just Termux.

---

## ✦ Table of Contents

- [Features](#-features)
- [Requirements](#-requirements)
- [Before You Start](#-before-you-start)
- [Installation](#-installation)
- [Usage](#-usage)
- [What the Installer Does](#-what-the-installer-does)
- [MOTD Preview](#-motd-preview)
- [Troubleshooting](#-troubleshooting)
- [Uninstalling](#-uninstalling)
- [Project Structure](#-project-structure)
- [Contributing & License](#-contributing--license)

---

## ✦ Features

- **Silent package installation** — one confirmation at the start, then no prompts (`DEBIAN_FRONTEND=noninteractive`, `-y`, and dpkg conffile protection)
- **Terminal-friendly output** — works even on narrow phone screens or non-TTY streams
- **Preflight checks** — verifies Termux prefix, free disk space, root warning, and the Termux:X11 companion app
- **Shell detection** — auto-detects `zsh` or `bash` and writes to the right config file
- **Duplicate-safe & upgrade-safe** — marker-delimited RC block, cleans up v1 legacy blocks too
- **Working Plasma session** — sets `DISPLAY`, `XDG_RUNTIME_DIR`, XDG dirs and starts Plasma through `dbus-launch`
- **Interactive-only MOTD** — shown in interactive shells only; disable with `TERMUXKDE_NO_MOTD=1`
- **One-command uninstall** — `TermuxKDE-Remove` stops the session, cleans configs, packages and generated files
- **Timestamped logging** — `~/.local/state/termuxkde/install.log` and `start.log`
- **Session stats** — elapsed time and approximate disk space used
- **CLI options** — `--yes`, `--no-motd`, `--debug`, `--version`, `--help`

---

## ✦ Requirements

| Requirement | Details |
|---|---|
| 📱 **Android** | 7.0 or higher |
| 📦 **Termux** | Latest version from [F-Droid](https://f-droid.org/packages/com.termux/) or [GitHub](https://github.com/termux/termux-app/releases) |
| 🖥️ **Termux:X11 app** | Android APK from [termux-x11 releases](https://github.com/termux/termux-x11/releases) |
| 💾 **Storage** | **~6–8 GB free** in `$PREFIX` (check with `df -h "$PREFIX"`) |
| 🧠 **RAM** | 4 GB minimum, 6 GB+ recommended for `kde-applications` |
| 🌐 **Internet** | Required during installation |
| ⚙️ **Architecture** | `aarch64` (most phones); KDE packages are not available for `arm`/`i686` |

> ⚠️ **Do NOT install Termux from the Play Store** — that build is outdated and broken on modern Android. Use F-Droid or the official GitHub builds.

---

## ✦ Before You Start

1. Install the **Termux:X11 Android app** from [termux/termux-x11 releases](https://github.com/termux/termux-x11/releases).
   - Prefer `termux-x11-sharedUid-release.apk` if you want Termux:X11 to stay fast when it is in the background.
   - Open the app once and grant the notification / overlay permissions it asks for.
2. Check your free space:

```bash
df -h "$PREFIX"
```

3. On Android 12+, consider disabling the **Phantom Process Killer** so Android does not kill Plasma in the background.

---

## ✦ Installation

Download, **review**, then run — avoid piping remote code straight into `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/mrx7014/TermuxKDE/master/install_termuxkde.sh -o ~/install_termuxkde.sh
nano ~/install_termuxkde.sh       # or: less ~/install_termuxkde.sh
bash ~/install_termuxkde.sh
```

Options:

```bash
bash ~/install_termuxkde.sh --yes        # skip the confirmation prompt
bash ~/install_termuxkde.sh --no-motd    # do not add the startup banner
bash ~/install_termuxkde.sh --debug      # verbose tracing
bash ~/install_termuxkde.sh --help
```

> Once signed [releases](https://github.com/mrx7014/TermuxKDE/releases) are published, verify the downloaded script with the published SHA256 checksum before running it.

---

## ✦ Usage

After installation (open a new Termux session, or run `export PATH="$HOME/bin:$PATH"`):

```bash
startplasma       # Open the Termux:X11 app first, then launch KDE Plasma
stoplasma         # Stop the desktop and clean up X11 locks
TermuxKDE-Remove  # Uninstall everything
```

Useful commands:

```bash
tail -f ~/.local/state/termuxkde/start.log    # debug a failed launch
tail -f ~/.local/state/termuxkde/install.log  # debug installation
TERMUXKDE_NO_MOTD=1 bash                      # one session without the MOTD
```

---

## ✦ What the Installer Does

```
[1]  Preflight: Termux prefix, disk space, root & Termux:X11 app checks
[2]  Detect shell (zsh / bash)
[3]  Ask for confirmation (safe even over a pipe, or --yes)
[4]  Update & upgrade Termux packages          ── silent
[5]  Install x11-repo                          ── silent
[6]  Install termux-x11-nightly + dbus         ── silent
[7]  Install KDE Plasma                        ── silent
[8]  Install KDE Applications                  ── silent
[9]  Write startplasma / stoplasma / TermuxKDE-Remove to ~/bin/
[10] Write interactive-only MOTD to shell config (marker-delimited, upgrade-safe)
[11] Save install state, clean package cache, show session stats
```

`startplasma` exports `DISPLAY=:0`, `XDG_RUNTIME_DIR`, `XDG_DATA_DIRS`, `XDG_CONFIG_DIRS`, `XDG_SESSION_TYPE=x11`, `XDG_CURRENT_DESKTOP=KDE`, `KDE_FULL_SESSION=true`, cleans stale `.X0-lock`, rebuilds the KDE cache (`kbuildsycoca6`), then launches:

```bash
termux-x11 :0 -xstartup "dbus-launch --exit-with-session startplasma-x11"
```

---

## ✦ MOTD Preview

Shown only in interactive shells:

```
  ╔═════════════════════════════════╗
  ║          TermuxKDE              ║
  ╠═════════════════════════════════╣
  ║  startplasma    → Start         ║
  ║  stoplasma      → Stop          ║
  ╠═════════════════════════════════╣
  ║  TermuxKDE-Remove → Uninstall   ║
  ╚═════════════════════════════════╝
  ⚠ TermuxKDE-Remove deletes all KDE packages & settings
```

---

## ✦ Troubleshooting

| Problem | Fix |
|---|---|
| "Run this installer inside Termux" | Install Termux from F-Droid/GitHub (not Play Store) and run the script inside the Termux app |
| Less than 4 GB free | Free space with `pkg clean` / remove unused packages; Plasma + KDE apps need ~6–8 GB |
| Black screen on launch | Open the **Termux:X11** app before/after `startplasma`; run `stoplasma`, then `startplasma` again |
| `$DISPLAY is not set` / stale X lock | `stoplasma` cleans `.X0-lock` and `.X11-unix/X0`; force-stop Termux:X11 and retry |
| Missing icons / menu entries | `DISPLAY=:0 kbuildsycoca6 --noincremental` |
| PulseAudio daemon fails | `pactl info`; remove stale `~/.config/pulse` and relaunch |
| Slow rendering / black GL screen | GPU env varies by chipset: `GALLIUM_DRIVER=zink` (Adreno), `virgl` (Mali/MediaTek), or `QT_QUICK_BACKEND=software` as a diagnostic fallback |
| Plasma killed in background (Android 12+) | Disable Phantom Process Killer; use the `sharedUid` Termux:X11 APK; enable Wake Lock |
| Commands not found | Open a new Termux session or run `export PATH="$HOME/bin:$PATH"` |
| MOTD is annoying | `TERMUXKDE_NO_MOTD=1` for one session, or `bash install_termuxkde.sh --no-motd` |
| Installation failed | Check `~/.local/state/termuxkde/install.log` and attach it to a [bug report](https://github.com/mrx7014/TermuxKDE/issues/new/choose) |

---

## ✦ Uninstalling

```bash
TermuxKDE-Remove
```

It asks for confirmation, then stops any running session and removes:
- `startplasma`, `stoplasma`, `TermuxKDE-Remove` from `~/bin/`
- TermuxKDE blocks from both `~/.bashrc` and `~/.zshrc`
- `plasma`, `kde-applications`, `termux-x11-nightly`, `x11-repo`, plus unused dependencies (`pkg autoremove`)
- `~/.config/termuxkde/` and `~/.local/state/termuxkde/`

> ⚠️ Other X11 apps you installed yourself are kept; if you need the X11 repository again, run `pkg install x11-repo`. Restart Termux after removal.

---

## ✦ Project Structure

```
TermuxKDE/
├── .github/
│   ├── ISSUE_TEMPLATE/    # Bug report & config
│   └── workflows/lint.yml # shellcheck + bash -n + integrity checks
├── assets/
│   └── banner.svg         # Vector banner (small, crisp, no garbled text)
├── install_termuxkde.sh   # Main installer v2.0.0
├── README.md              # You are here
├── CHANGELOG.md           # Release history
├── CONTRIBUTING.md        # How to contribute
├── LICENSE                # MIT License
└── SECURITY.md            # Security policy
```

---

## ✦ Contributing & License

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) and run `shellcheck install_termuxkde.sh` before opening a PR.

Released under the [MIT License](LICENSE).  
Copyright (c) 2026 MRX7014.

---

<div align="center">

Made with ❤️ by **MRX7014**

*If this helped you, drop a ⭐ — it means a lot.*

</div>
