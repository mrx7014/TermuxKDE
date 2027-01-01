#!/data/data/com.termux/files/usr/bin/bash
# SPDX-License-Identifier: MIT
# TermuxKDE Installer v2.0.0 — MRX7014
# https://github.com/mrx7014/TermuxKDE
#
# Usage: bash install_termuxkde.sh [OPTIONS]
#   -y, --yes       Skip the confirmation prompt
#       --no-motd   Install launchers without adding the startup MOTD
#       --debug     Enable bash tracing (set -x)
#   -V, --version   Print version and exit
#   -h, --help      Print this help and exit

set -uo pipefail

VERSION="2.0.0"
REPO="https://github.com/mrx7014/TermuxKDE"
X11_REPO="https://github.com/termux/termux-x11/releases"

STATE_DIR="$HOME/.local/state/termuxkde"
LOG="$STATE_DIR/install.log"
STATE_FILE="$STATE_DIR/install.env"
CONFIG_DIR="$HOME/.config/termuxkde"
BIN_DIR="$HOME/bin"
MARKER_START="# >>> TermuxKDE >>>"
MARKER_END="# <<< TermuxKDE <<<"

ASSUME_YES=0
NO_MOTD=0
DEBUG=0

# Non-interactive apt/dpkg: keep user-modified config files, never prompt.
export DEBIAN_FRONTEND=noninteractive
DPKG_OPTS=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

if [[ -n ${NO_COLOR:-} || ! -t 1 ]]; then
  RED='' GREEN='' CYAN='' YELLOW='' BOLD='' DIM='' RESET=''
else
  RED=$'\033[0;31m' GREEN=$'\033[0;32m' CYAN=$'\033[0;36m'
  YELLOW=$'\033[1;33m' BOLD=$'\033[1m' DIM=$'\033[2m' RESET=$'\033[0m'
fi

# ── CLI ─────────────────────────────────────────────
usage() {
  cat <<'USAGE'
TermuxKDE — KDE Plasma desktop inside Termux

Usage: bash install_termuxkde.sh [OPTIONS]

  -y, --yes        Skip confirmation prompt
      --no-motd    Do not add the startup MOTD to your shell config
      --debug      Enable verbose tracing (set -x)
  -V, --version    Show version
  -h, --help       Show this help

Logs:  ~/.local/state/termuxkde/install.log
State: ~/.local/state/termuxkde/install.env
USAGE
}

while (($#)); do
  case "$1" in
    -y|--yes)   ASSUME_YES=1 ;;
    --no-motd)  NO_MOTD=1 ;;
    --debug)    DEBUG=1; set -x ;;
    -V|--version) printf 'TermuxKDE %s\n' "$VERSION"; exit 0 ;;
    -h|--help)  usage; exit 0 ;;
    *) printf 'Unknown option: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

# ── Logging & output ────────────────────────────────
mkdir -p "$STATE_DIR" || { printf 'Cannot create %s\n' "$STATE_DIR" >&2; exit 1; }
: > "$LOG"

log() { printf '[%s] %s\n' "$(date '+%F %T')" "$*" >> "$LOG"; }
info() { printf '%s[*]%s %s\n' "$CYAN" "$RESET" "$1"; }
step() { printf '\n%s── %s ──%s\n' "$BOLD$CYAN" "$1" "$RESET"; log "== $1 =="; }
task() {
  printf '%s[*]%s %s\n' "$CYAN" "$RESET" "$1"
  [[ -n ${2:-} ]] && printf '%s    └─ %s%s\n' "$DIM" "$2" "$RESET"
  log "-> $1: ${2:-}"
}
task_done() { printf '%s[✓]%s %s\n' "$GREEN" "$RESET" "$1"; log "   OK: $1"; }
error() {
  printf '%s[✗]%s %s  %s(see %s)%s\n' "$RED" "$RESET" "$1" "$DIM" "$LOG" "$RESET" >&2
  log "ERROR: $1"
  exit 1
}
trap 'error "Interrupted (SIGINT/SIGTERM)"' INT TERM

# Run a command silently (all output to the log) with a clean status line.
pkg_cmd() { # "Pending" "Description" "Done" "Fail" <cmd> [args...]
  local pending="$1" desc="$2" done_label="$3" fail_label="$4"; shift 4
  task "$pending" "$desc"
  log "\$ $*"
  if "$@" >> "$LOG" 2>&1; then
    task_done "$done_label"
  else
    error "$fail_label"
  fi
}

# ── Banner ──────────────────────────────────────────
show_banner() {
  clear 2>/dev/null || true
  printf '%s%s' "$BOLD$CYAN"
  cat <<'ART'
  ████████╗███████╗██████╗ ███╗   ███╗██╗   ██╗██╗  ██╗██╗  ██╗██████╗ ███████╗
  ╚══██╔══╝██╔════╝██╔══██╗████╗ ████║██║   ██║╚██╗██╔╝██║ ██╔╝██╔══██╗██╔════╝
     ██║   █████╗  ██████╔╝██╔████╔██║██║   ██║ ╚███╔╝ █████╔╝ ██║  ██║█████╗
     ██║   ██╔══╝  ██╔══██╗██║╚██╔╝██║██║   ██║ ██╔██╗ ██╔═██╗ ██║  ██║██╔══╝
     ██║   ███████╗██║  ██║██║ ╚═╝ ██║╚██████╔╝██╔╝ ██╗██║  ██╗██████╔╝███████╗
     ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝ ╚══════╝
ART
  printf '%s' "$RESET"
  printf '%sKDE Plasma for Termux%s %sv%s · by MRX7014%s\n' \
    "$YELLOW" "$RESET" "$DIM" "$VERSION" "$RESET"
}

# ── Preflight checks ────────────────────────────────
preflight() {
  step "Preflight Checks"
  task "Checking environment" "Termux prefix, disk space, companion app..."

  [[ -n ${PREFIX:-} && -x "$PREFIX/bin/pkg" ]] || error "Run this installer inside Termux (F-Droid build)"
  command -v apt-get >/dev/null 2>&1 || error "apt-get not found in $PREFIX/bin"

  if (( EUID == 0 )); then
    info "${YELLOW}Note:${RESET} running as root may break Termux file ownership"
  fi

  local free_kb
  free_kb=$(df -Pk "$PREFIX" 2>/dev/null | awk 'NR==2{print $4}')
  if [[ "$free_kb" =~ ^[0-9]+$ ]]; then
    if (( free_kb < 4194304 )); then
      error "Less than 4 GB free in $PREFIX — Plasma + KDE apps need ~6-8 GB"
    elif (( free_kb < 6291456 )); then
      info "${YELLOW}Note:${RESET} less than 6 GB free; consider freeing space before installing kde-applications"
    fi
  fi

  if [[ -x /system/bin/pm ]] && \
     ! /system/bin/pm list packages com.termux.x11 2>/dev/null | grep -q 'com.termux.x11'; then
    info "${YELLOW}Note:${RESET} Termux:X11 Android app not detected — get it from $X11_REPO"
  fi

  task_done "Environment ready"
}

# ── Shell detection ─────────────────────────────────
detect_shell() {
  if [[ -n ${ZSH_VERSION:-} ]]; then
    SHELL_NAME="zsh"; RC_FILE="$HOME/.zshrc"
  else
    local current_shell="${SHELL##*/}"
    case "$current_shell" in
      zsh)  SHELL_NAME="zsh"; RC_FILE="$HOME/.zshrc" ;;
      *)    SHELL_NAME="bash"; RC_FILE="$HOME/.bashrc"
            if [[ "$current_shell" != "bash" && -n "$current_shell" ]]; then
              info "${YELLOW}Note:${RESET} shell '$current_shell' detected; RC block written to ~/.bashrc"
            fi ;;
    esac
  fi
  touch "$RC_FILE" 2>/dev/null || error "Cannot write to $RC_FILE"
}

# ── Confirmation (safe even when stdin is a pipe) ───
confirm() {
  [[ "$ASSUME_YES" == 1 ]] && { info "Auto-confirmed (--yes)"; return 0; }

  local choice=""
  if [[ -t 0 ]]; then
    read -r -p "${YELLOW}Continue? [Y/n]: ${RESET}" choice || choice=""
  elif [[ -r /dev/tty && -w /dev/tty ]]; then
    read -r -p "${YELLOW}Continue? [Y/n]: ${RESET}" choice < /dev/tty || choice=""
  else
    info "Non-interactive stdin — proceeding (pass --yes to be explicit)"
    return 0
  fi

  case "$choice" in
    Y|y|"") info "Starting..." ;;
    *) info "Cancelled."; exit 0 ;;
  esac
}

# ── Installation steps ──────────────────────────────
update_system() {
  step "Update & Upgrade"
  pkg_cmd "Updating package lists" "Fetching latest package index..." \
          "Package lists updated" "Failed to update package lists" \
          pkg update -y
  pkg_cmd "Upgrading packages" "Upgrading installed packages..." \
          "Packages upgraded" "Failed to upgrade packages" \
          pkg upgrade -y "${DPKG_OPTS[@]}"
}

install_x11() {
  step "X11 Setup"
  pkg_cmd "Installing x11-repo" "Enabling the Termux X11 repository..." \
          "x11-repo installed" "Failed to install x11-repo" \
          pkg install -y "${DPKG_OPTS[@]}" x11-repo
  pkg_cmd "Installing Termux:X11 bridge" "X server and D-Bus session support..." \
          "termux-x11-nightly + dbus installed" "Failed to install termux-x11-nightly" \
          pkg install -y "${DPKG_OPTS[@]}" termux-x11-nightly dbus
}

install_kde() {
  step "KDE Plasma"
  pkg_cmd "Installing Plasma desktop" "KDE shell, window manager, core components..." \
          "Plasma desktop installed" "Failed to install Plasma desktop" \
          pkg install -y "${DPKG_OPTS[@]}" plasma
  pkg_cmd "Installing KDE Applications" "File manager, terminal, text editor..." \
          "KDE Applications installed" "Failed to install KDE Applications" \
          pkg install -y "${DPKG_OPTS[@]}" kde-applications
}

# ── Generated helpers ───────────────────────────────
write_launchers() {
  step "Launcher Scripts"
  mkdir -p "$BIN_DIR" "$CONFIG_DIR" || error "Failed to create $BIN_DIR / $CONFIG_DIR"

  cat > "$BIN_DIR/startplasma" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
# Start KDE Plasma on Termux:X11
set -uo pipefail

STATE_DIR="${HOME}/.local/state/termuxkde"
LOG="${STATE_DIR}/start.log"
RUNTIME_DIR="${TMPDIR:-${PREFIX}/tmp}/runtime-$(id -u)"
mkdir -p "$STATE_DIR" "$RUNTIME_DIR"
chmod 700 "$RUNTIME_DIR"

export DISPLAY=":0"
export XDG_RUNTIME_DIR="$RUNTIME_DIR"
export XDG_DATA_HOME="${HOME}/.local/share"
export XDG_CONFIG_HOME="${HOME}/.config"
export XDG_CACHE_HOME="${HOME}/.cache"
export XDG_STATE_HOME="${HOME}/.local/state"
export XDG_DATA_DIRS="${PREFIX}/share:/usr/share"
export XDG_CONFIG_DIRS="${PREFIX}/etc/xdg"
export XDG_SESSION_TYPE=x11
export XDG_CURRENT_DESKTOP=KDE
export KDE_FULL_SESSION=true
export QT_QPA_PLATFORM=xcb
export XCURSOR_PATH="${HOME}/.icons:${PREFIX}/share/icons:${HOME}/.local/share/icons"

if pgrep -x plasmashell >/dev/null 2>&1; then
  printf '\033[1m\033[33m[!]\033[0m Plasma is already running\n'
  exit 0
fi

command -v termux-x11 >/dev/null 2>&1 || { echo "termux-x11 not found" >&2; exit 1; }
command -v startplasma-x11 >/dev/null 2>&1 || { echo "startplasma-x11 not found" >&2; exit 1; }

rm -f "${PREFIX}/tmp/.X0-lock" "${PREFIX}/tmp/.X11-unix/X0" 2>/dev/null || true

if command -v kbuildsycoca6 >/dev/null 2>&1; then
  kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
fi

{
  printf '[%s] Launching termux-x11 :0 + dbus-launch startplasma-x11\n' "$(date '+%F %T')"
  termux-x11 :0 -xstartup "dbus-launch --exit-with-session startplasma-x11"
} >> "$LOG" 2>&1 &

printf '\033[1m\033[32m[✓]\033[0m Launching KDE Plasma\033[2m — open Termux:X11 · stop: stoplasma · log: %s\033[0m\n' "$LOG"
EOF

  cat > "$BIN_DIR/stoplasma" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
# Stop KDE Plasma and clean up the X11 session
set -uo pipefail

pkill -x plasmashell 2>/dev/null || true
pkill -x kwin_x11 2>/dev/null || true
pkill -x startplasma-x11 2>/dev/null || true
pkill -x dbus-launch 2>/dev/null || true
pkill -x termux-x11 2>/dev/null || true
rm -f "${PREFIX}/tmp/.X0-lock" "${PREFIX}/tmp/.X11-unix/X0" 2>/dev/null || true

printf '\033[1m\033[33m[■]\033[0m KDE Plasma stopped\033[2m — start: startplasma\033[0m\n'
EOF

  cat > "$BIN_DIR/TermuxKDE-Remove" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
# TermuxKDE Uninstaller — removes everything installed by TermuxKDE
set -uo pipefail

export DEBIAN_FRONTEND=noninteractive
DPKG_OPTS=(-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

RED=$'\033[0;31m' GREEN=$'\033[0;32m' YELLOW=$'\033[1m\033[33m'
BOLD=$'\033[1m' DIM=$'\033[2m' RESET=$'\033[0m'
[[ -n ${NO_COLOR:-} || ! -t 1 ]] && RED='' GREEN='' YELLOW='' BOLD='' DIM='' RESET=''

STATE_DIR="$HOME/.local/state/termuxkde"
LOG="$STATE_DIR/uninstall.log"
MARKER_START="# >>> TermuxKDE >>>"
MARKER_END="# <<< TermuxKDE <<<"
LEGACY_MARKER="# ── TermuxKDE ──"
mkdir -p "$STATE_DIR"
: > "$LOG"

task()      { printf '\033[36m[*]\033[0m %s\n' "$1"; }
task_done() { printf '\033[32m[✓]\033[0m %s\n' "$1"; }
error()     { printf '\033[31m[✗]\033[0m %s  \033[2m(see %s)\033[0m\n' "$1" "$LOG" >&2; exit 1; }

printf '%s%s' "$BOLD$RED"
cat <<'ART'
  ╔══════════════════════════════════════════╗
  ║         TermuxKDE — UNINSTALLER          ║
  ╚══════════════════════════════════════════╝
ART
printf '%s' "$RESET"
printf '%s⚠ WARNING:%s This will permanently remove:\n' "$YELLOW" "$RESET"
printf '%s  • startplasma, stoplasma, TermuxKDE-Remove\n' "$DIM"
printf '  • TermuxKDE blocks from ~/.bashrc and ~/.zshrc\n'
printf '  • plasma, kde-applications, termux-x11-nightly, x11-repo\n'
printf '  • unused dependencies via pkg autoremove (other X11 apps are kept)\n'
printf '  • TermuxKDE config, state and log files%s\n\n' "$RESET"

if [[ "${1:-}" != "--yes" ]]; then
  read -r -p "${YELLOW}Are you sure? This cannot be undone. [y/N]: ${RESET}" confirm || confirm=""
  [[ "$confirm" == "y" || "$confirm" == "Y" ]] || { printf '%sUninstall cancelled.%s\n' "$GREEN" "$RESET"; exit 0; }
fi

# 1. Stop any running session before removing packages
task "Stopping Plasma session" "Terminating X11 and KDE processes..."
if [[ -x "$HOME/bin/stoplasma" ]]; then
  bash "$HOME/bin/stoplasma" >> "$LOG" 2>&1 || true
else
  pkill -x plasmashell 2>/dev/null || true
  pkill -x kwin_x11 2>/dev/null || true
  pkill -x startplasma-x11 2>/dev/null || true
  pkill -x dbus-launch 2>/dev/null || true
  pkill -x termux-x11 2>/dev/null || true
fi
task_done "Session stopped"

# 2. Clean RC files using explicit markers (no magic line counts)
task "Cleaning shell configs" "Removing TermuxKDE blocks from ~/.bashrc and ~/.zshrc..."
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  [[ -f "$rc" ]] || continue
  if grep -qF "$MARKER_START" "$rc" || grep -qF "$LEGACY_MARKER" "$rc"; then
    awk -v start="$MARKER_START" -v end="$MARKER_END" -v legacy="$LEGACY_MARKER" '
      $0 == start { skip=1; next }
      $0 == end   { skip=0; next }
      $0 == legacy { skip=1; next }
      skip && /TermuxKDE-Remove will delete everything/ { skip=0; next }
      !skip       { print }
    ' "$rc" > "${rc}.tkde.tmp" && mv "${rc}.tkde.tmp" "$rc" >> "$LOG" 2>&1 || error "Failed to clean $rc"
  fi
done
task_done "Shell configs cleaned"

# 3. Remove packages (including x11-repo added by the installer)
task "Uninstalling KDE packages" "Removing plasma, kde-applications, termux-x11-nightly, x11-repo..."
yes | pkg uninstall -y "${DPKG_OPTS[@]}" \
  kde-applications plasma termux-x11-nightly x11-repo >> "$LOG" 2>&1 || error "Failed to uninstall packages"
task_done "Packages removed"

# 4. Clean unused dependencies
task "Autoremoving dependencies" "Removing leftover unused packages..."
yes | pkg autoremove -y "${DPKG_OPTS[@]}" >> "$LOG" 2>&1 || error "Failed to autoremove"
task_done "Dependencies cleaned up"

# 5. Remove generated files
task "Removing TermuxKDE files" "Cleaning launcher scripts, config and state..."
rm -f "$HOME/bin/startplasma" "$HOME/bin/stoplasma" \
      "$HOME/.config/termuxkde/motd.sh" >> "$LOG" 2>&1 || error "Failed to remove scripts"
rmdir "$HOME/.config/termuxkde" 2>/dev/null || true
rm -rf "$HOME/.local/state/termuxkde" >> "$LOG" 2>&1 || error "Failed to remove state directory"
rmdir "$HOME/bin" 2>/dev/null || true
task_done "Files removed"

printf '\n%s%sTermuxKDE has been fully removed.%s\n' "$GREEN" "$BOLD" "$RESET"
# Delete self last so bash never reads a truncated script.
rm -f "$HOME/bin/TermuxKDE-Remove" 2>/dev/null || true
EOF

  cat > "$CONFIG_DIR/motd.sh" <<'EOF'
# TermuxKDE MOTD — sourced only by interactive shells
if [[ $- == *i* && ${TERMUXKDE_NO_MOTD:-0} != 1 ]]; then
  printf '\033[1m\033[36m'
  printf '  ╔═════════════════════════════════╗\n'
  printf '  ║          TermuxKDE              ║\n'
  printf '  ╠═════════════════════════════════╣\n'
  printf '  ║  startplasma    → Start         ║\n'
  printf '  ║  stoplasma      → Stop          ║\n'
  printf '  ╠═════════════════════════════════╣\n'
  printf '  ║  \033[0m\033[1m\033[31mTermuxKDE-Remove\033[0m\033[1m\033[36m → Uninstall   ║\n'
  printf '  ╚═════════════════════════════════╝\n'
  printf '\033[0m\033[2m  ⚠ TermuxKDE-Remove deletes all KDE packages & settings\033[0m\n'
fi
EOF

  chmod +x "$BIN_DIR/startplasma" "$BIN_DIR/stoplasma" "$BIN_DIR/TermuxKDE-Remove" \
    || error "Failed to set script permissions"
  export PATH="$BIN_DIR:$PATH"
  task_done "Launchers created in $BIN_DIR"
}

write_rc_block() {
  if [[ "$NO_MOTD" == 1 ]]; then
    info "Skipping MOTD (--no-motd)"
    return 0
  fi
  step "Shell Config"
  task "Adding startup entry" "Writing marker-delimited block to ${RC_FILE}..."

  local legacy="# ── TermuxKDE ──"
  if grep -qF "$MARKER_START" "$RC_FILE" 2>/dev/null || grep -qF "$legacy" "$RC_FILE" 2>/dev/null; then
    # Replace v1 legacy block or v2 marker block to keep a single source of truth.
    awk -v start="$MARKER_START" -v end="$MARKER_END" -v legacy="$legacy" '
      $0 == start { skip=1; next }
      $0 == end   { skip=0; next }
      $0 == legacy { skip=1; next }
      skip && /TermuxKDE-Remove will delete everything/ { skip=0; next }
      !skip       { print }
    ' "$RC_FILE" > "${RC_FILE}.tkde.tmp" && mv "${RC_FILE}.tkde.tmp" "$RC_FILE" \
      || error "Failed to update shell config"
  fi

  cat >> "$RC_FILE" <<RCEOF

${MARKER_START}
export PATH="\$HOME/bin:\$PATH"
# shellcheck disable=SC1090
[[ -f "\$HOME/.config/termuxkde/motd.sh" ]] && source "\$HOME/.config/termuxkde/motd.sh"
${MARKER_END}
RCEOF
  info "MOTD installed (disable with TERMUXKDE_NO_MOTD=1)"
  task_done "Shell config updated (${SHELL_NAME})"
  # Do NOT source the entire user's rc inside the installer; just export PATH.
  export PATH="$BIN_DIR:$PATH"
}

save_state() {
  mkdir -p "$STATE_DIR" || error "Failed to save install state"
  {
    printf 'VERSION=%s\n' "$VERSION"
    printf 'RC_FILE=%s\n' "$RC_FILE"
    printf 'SHELL_NAME=%s\n' "$SHELL_NAME"
    printf 'INSTALLED_AT=%s\n' "$(date -Iseconds)"
  } > "$STATE_FILE"
}

cleanup_cache() {
  step "Cleanup"
  pkg_cmd "Cleaning package cache" "Freeing cached .deb archives..." \
          "Package cache cleared" "Failed to clean package cache" \
          apt-get clean
}

show_summary() {
  local end_time elapsed mins secs free_after mb_added
  end_time=$(date +%s)
  elapsed=$(( end_time - START_TIME ))
  mins=$(( elapsed / 60 )); secs=$(( elapsed % 60 ))

  # Measure installed footprint instead of device-wide network counters.
  free_after=$(df -Pk "$PREFIX" 2>/dev/null | awk 'NR==2{print $4}')
  mb_added="?"
  if [[ "$FREE_KB_BEFORE" =~ ^[0-9]+$ && "$free_after" =~ ^[0-9]+$ ]]; then
    mb_added=$(( (FREE_KB_BEFORE - free_after) / 1024 ))
    (( mb_added > 0 )) || mb_added=0
  fi

  clear 2>/dev/null || true
  printf '%s%s' "$BOLD$CYAN"
  cat <<'ART'
  ████████╗███████╗██████╗ ███╗   ███╗██╗   ██╗██╗  ██╗██╗  ██╗██████╗ ███████╗
  ╚══██╔══╝██╔════╝██╔══██╗████╗ ████║██║   ██║╚██╗██╔╝██║ ██╔╝██╔══██╗██╔════╝
     ██║   █████╗  ██████╔╝██╔████╔██║██║   ██║ ╚███╔╝ █████╔╝ ██║  ██║█████╗
     ██║   ██╔══╝  ██╔══██╗██║╚██╔╝██║██║   ██║ ██╔██╗ ██╔═██╗ ██║  ██║██╔══╝
     ██║   ███████╗██║  ██║██║ ╚═╝ ██║╚██████╔╝██╔╝ ██╗██║  ██╗██████╔╝███████╗
     ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝ ╚══════╝
ART
  printf '%s' "$RESET"
  printf '%s✓ Installation Complete!%s\n' "${BOLD}${GREEN}" "$RESET"
  printf '%s────────────────────────────────────────%s\n' "$DIM" "$RESET"
  printf '%s⏱  Time :%s %s%sm %ss%s\n' "$DIM" "$RESET" "$BOLD" "$mins" "$secs" "$RESET"
  printf '%s💾 Disk :%s %s≈ %s MB used%s\n' "$DIM" "$RESET" "$BOLD" "$mb_added" "$RESET"
  printf '%s🐚 Shell:%s %s%s → %s%s\n' "$DIM" "$RESET" "$BOLD" "$SHELL_NAME" "$RC_FILE" "$RESET"
  printf '%s────────────────────────────────────────%s\n' "$DIM" "$RESET"
  printf '%sstartplasma%s       → Launch KDE Plasma (open Termux:X11 first)\n' "$GREEN" "$RESET"
  printf '%sstoplasma%s         → Stop the Desktop\n' "$YELLOW" "$RESET"
  printf '%sTermuxKDE-Remove%s  → Uninstall everything\n' "$RED" "$RESET"
  printf '%sLog: %s%s\n' "$DIM" "$LOG" "$RESET"
  printf '%s────────────────────────────────────────%s\n' "$DIM" "$RESET"
  printf '%sEnjoy your KDE — MRX7014 · %s%s\n' "$BOLD" "$REPO" "$RESET"
}

# ── Main ────────────────────────────────────────────
START_TIME=$(date +%s)
FREE_KB_BEFORE=$(df -Pk "${PREFIX:-$HOME}" 2>/dev/null | awk 'NR==2{print $4}')

main() {
  show_banner
  preflight
  detect_shell
  confirm
  log "TermuxKDE $VERSION | shell=$SHELL_NAME rc=$RC_FILE"
  update_system
  install_x11
  install_kde
  write_launchers
  write_rc_block
  save_state
  cleanup_cache
  show_summary
}

main "$@"
