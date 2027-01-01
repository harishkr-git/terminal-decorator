#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  terminal-decorator — one-shot installer
#
#    ./install.sh                 install everything (font, files, shell hook)
#    ./install.sh --link          use this folder in place (for developing themes)
#    ./install.sh --uninstall     remove the shell hook (and optionally the files)
#    ./install.sh --help
#
#  Written for macOS (bash 3.2 compatible); also works on Linux.
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

SRC_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
INSTALL_DIR="$HOME/.terminal-decorator"
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
FONT_FALLBACK_URL="https://github.com/microsoft/cascadia-code/releases/download/v2407.24/CascadiaCode-2407.24.zip"
MARK_BEGIN="# >>> terminal-decorator >>>"
MARK_END="# <<< terminal-decorator <<<"

LINK=0 SKIP_FONT=0 SKIP_TERMINAL=0 LESS_FIX=1 SWITCH_SHELL=0 UNINSTALL=0 YES=0 FILES_ONLY=0
PROFILE="" FONT_SIZE=12

# ── output helpers ──────────────────────────────────────────────────────────
if [ -t 1 ]; then B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' D=$'\e[2m' N=$'\e[0m'
else B= G= Y= R= D= N=; fi
step() { printf '\n%s▸ %s%s\n' "$B" "$*" "$N"; }
ok()   { printf '  %s✔%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s%s%s\n' "$D" "$*" "$N"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%s✘ %s%s\n' "$R" "$*" "$N" >&2; exit 1; }
ask()  { # ask "question" → 0 for yes
  [ "$YES" = 1 ] && return 0
  [ -t 0 ] || return 1
  local a; printf "  %s?%s %s [y/N] " "$Y" "$N" "$1"; read -r a; [[ $a == [yY]* ]]
}

usage() {
  cat <<EOF
terminal-decorator installer

Usage: ./install.sh [options]

  --link             Use this folder in place instead of copying it to
                     $INSTALL_DIR (edits to themes here apply immediately).
  --dir DIR          Install location (default: $INSTALL_DIR)
  --skip-font        Don't download/install the Cascadia Code NF font
  --skip-terminal    Don't change the Terminal.app profile font
  --profile NAME     Terminal.app profile to set the font on (default: your default profile)
  --font-size N      Font size for that profile (default: $FONT_SIZE)
  --no-less-fix      Don't add LESSUTFCHARDEF (lets 'less' show Nerd Font icons)
  --switch-shell     If your login shell isn't zsh, switch it to zsh (chsh)
  --files-only       Only copy the theme files (used by 'td update')
  --uninstall        Remove the hook from ~/.zshrc (asks before deleting files)
  -y, --yes          Answer yes to every question
  -h, --help         This help
EOF
}

while [ $# -gt 0 ]; do
  case $1 in
    --link)          LINK=1 ;;
    --dir)           INSTALL_DIR=${2:?--dir needs a path}; shift ;;
    --skip-font)     SKIP_FONT=1 ;;
    --skip-terminal) SKIP_TERMINAL=1 ;;
    --profile)       PROFILE=${2:?--profile needs a name}; shift ;;
    --font-size)     FONT_SIZE=${2:?--font-size needs a number}; shift ;;
    --no-less-fix)   LESS_FIX=0 ;;
    --switch-shell)  SWITCH_SHELL=1 ;;
    --files-only)    FILES_ONLY=1 SKIP_FONT=1 SKIP_TERMINAL=1 ;;
    --uninstall)     UNINSTALL=1 ;;
    -y|--yes)        YES=1 ;;
    -h|--help)       usage; exit 0 ;;
    *) die "unknown option: $1 (see --help)" ;;
  esac
  shift
done

OS=$(uname -s)
[ "$LINK" = 1 ] && INSTALL_DIR=$SRC_DIR

# Remove our block (and the older 2-line hook) from ~/.zshrc → stdout
strip_hook() {
  awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
    $0 == b { skip = 1; next }
    $0 == e { skip = 0; next }
    skip    { next }
    $0 == "# Powerline-style prompt (terminal-decorator)" { next }
    /^source .*decorator\.zsh"?$/ { next }
    /^[ \t]*$/ { blank++; next }                       # hold blank lines…
    { while (blank > 0) { print ""; blank-- } print }  # …print them only before text
  ' "$1"
}

backup_zshrc() {
  [ -f "$ZSHRC" ] || return 0
  local bak="$ZSHRC.bak-terminal-decorator-$(date +%Y%m%d-%H%M%S)"
  cp -p "$ZSHRC" "$bak"
  info "backup: $bak"
}

# ═════════════════════════════════════════════════════════════════════════════
#  Uninstall
# ═════════════════════════════════════════════════════════════════════════════
if [ "$UNINSTALL" = 1 ]; then
  step "Removing the hook from $ZSHRC"
  if [ -f "$ZSHRC" ] && grep -q "terminal-decorator\|decorator\.zsh" "$ZSHRC"; then
    backup_zshrc
    tmp=$(mktemp); strip_hook "$ZSHRC" > "$tmp"; cat "$tmp" > "$ZSHRC"; rm -f "$tmp"
    ok "hook removed"
  else
    info "no hook found"
  fi
  # only ever delete a copy made by this installer (it carries a marker file)
  if [ -f "$INSTALL_DIR/.installed-by-terminal-decorator" ]; then
    if ask "Delete the installed files in $INSTALL_DIR?"; then
      rm -rf "${INSTALL_DIR:?}"
      ok "deleted $INSTALL_DIR"
    fi
  fi
  info "Kept: your saved themes (~/.config/terminal-decorator) and the font."
  info "Open a new terminal to get your old prompt back."
  exit 0
fi

printf '%sterminal-decorator installer%s\n' "$B" "$N"

# ═════════════════════════════════════════════════════════════════════════════
#  1. Preflight
# ═════════════════════════════════════════════════════════════════════════════
step "Checking requirements"
[ -f "$SRC_DIR/decorator.zsh" ] || die "decorator.zsh not found next to install.sh"
command -v zsh >/dev/null || die "zsh is not installed (macOS ships it; on Linux: apt/dnf install zsh)"
zv=$(zsh -c 'echo $ZSH_VERSION')
zsh -c 'autoload is-at-least; is-at-least 5.3' || die "zsh $zv is too old; 5.3 or newer is needed"
ok "zsh $zv"
if [ "$SKIP_FONT" = 0 ]; then
  command -v curl  >/dev/null || die "curl is needed to download the font (or use --skip-font)"
  command -v unzip >/dev/null || die "unzip is needed to unpack the font (or use --skip-font)"
fi
login_shell=$(basename "${SHELL:-}")
if [ "$login_shell" = zsh ]; then ok "login shell is zsh"
else warn "your login shell is '${login_shell:-unknown}'. The prompt is zsh-only (see README)"; fi

# ═════════════════════════════════════════════════════════════════════════════
#  2. Font: Cascadia Code NF
# ═════════════════════════════════════════════════════════════════════════════
step "Font: Cascadia Code NF"
if [ "$OS" = Darwin ]; then FONT_DIR="$HOME/Library/Fonts"; else FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"; fi

font_installed() {
  if [ "$OS" = Darwin ]; then
    ls "$HOME/Library/Fonts"/CascadiaCodeNF-Regular.ttf /Library/Fonts/CascadiaCodeNF-Regular.ttf >/dev/null 2>&1 \
      || ls "$HOME/Library/Fonts"/CascadiaCodeNF.ttf /Library/Fonts/CascadiaCodeNF.ttf >/dev/null 2>&1
  else
    command -v fc-list >/dev/null && fc-list | grep -qi "Cascadia Code NF"
  fi
}

if [ "$SKIP_FONT" = 1 ]; then
  info "skipped (--skip-font)"
elif font_installed; then
  ok "already installed"
else
  tmp=$(mktemp -d)
  trap 'rm -rf "${tmp:?}"' EXIT
  url=$(curl -fsSL https://api.github.com/repos/microsoft/cascadia-code/releases/latest 2>/dev/null \
        | grep -o '"browser_download_url": *"[^"]*CascadiaCode-[^"]*\.zip"' | head -1 \
        | sed 's/.*"\(http[^"]*\)"/\1/' || true)
  url=${url:-$FONT_FALLBACK_URL}
  info "downloading $url"
  curl -fsSL -o "$tmp/cascadia.zip" "$url" || die "font download failed"
  unzip -q "$tmp/cascadia.zip" -d "$tmp/x"
  mkdir -p "$FONT_DIR"
  n=0
  for f in "$tmp"/x/ttf/static/CascadiaCodeNF-*.ttf; do
    [ -f "$f" ] || continue
    cp "$f" "$FONT_DIR/"; n=$((n + 1))
  done
  [ "$n" -gt 0 ] || die "no CascadiaCodeNF-*.ttf files found in the download"
  [ "$OS" != Darwin ] && command -v fc-cache >/dev/null && fc-cache -f "$FONT_DIR" >/dev/null
  ok "installed $n font files into $FONT_DIR"
fi

# ═════════════════════════════════════════════════════════════════════════════
#  3. Point the terminal at the font
# ═════════════════════════════════════════════════════════════════════════════
step "Terminal font"
if [ "$OS" = Darwin ] && [ "$SKIP_TERMINAL" = 0 ] && [ -d /System/Applications/Utilities/Terminal.app ]; then
  if [ -z "$PROFILE" ]; then
    PROFILE=$(defaults read com.apple.Terminal "Default Window Settings" 2>/dev/null || echo "Basic")
  fi
  if osascript >/dev/null 2>&1 <<OSA
tell application "Terminal"
  set font name of settings set "$PROFILE" to "CascadiaCodeNF-Regular"
  set font size of settings set "$PROFILE" to $FONT_SIZE
  repeat with w in windows
    repeat with t in tabs of w
      if name of current settings of t is "$PROFILE" then
        set font name of current settings of t to "CascadiaCodeNF-Regular"
        set font size of current settings of t to $FONT_SIZE
      end if
    end repeat
  end repeat
end tell
OSA
  then ok "Terminal.app profile \"$PROFILE\" → Cascadia Code NF $FONT_SIZE"
  else warn "couldn't set the Terminal.app font automatically; set it by hand (see below)"; fi
else
  info "skipped"
fi
info "Other terminals: choose \"Cascadia Code NF\" as the font yourself"
info "  iTerm2:  Settings → Profiles → Text → Font"
info "  VS Code: \"terminal.integrated.fontFamily\": \"Cascadia Code NF\" in settings.json"

# ═════════════════════════════════════════════════════════════════════════════
#  4. Files
# ═════════════════════════════════════════════════════════════════════════════
step "Files"
if [ "$LINK" = 1 ]; then
  ok "using this folder in place: $INSTALL_DIR"
elif [ "$SRC_DIR" -ef "$INSTALL_DIR" ]; then   # re-run from the installed copy
  ok "already in $INSTALL_DIR"
else
  mkdir -p "$INSTALL_DIR"
  for item in decorator.zsh shapes palettes flavours install.sh README.md CONTRIBUTING.md; do
    if [ -e "$SRC_DIR/$item" ]; then cp -R "$SRC_DIR/$item" "$INSTALL_DIR/"; fi
  done
  echo "Installed copy, safe for install.sh --uninstall to delete." > "$INSTALL_DIR/.installed-by-terminal-decorator"
  ok "copied to $INSTALL_DIR"
  info "your own themes & saved choices live in ~/.config/terminal-decorator (never overwritten)"
fi
[ "$FILES_ONLY" = 1 ] && exit 0

# ═════════════════════════════════════════════════════════════════════════════
#  5. Hook into zsh (~/.zshrc)
# ═════════════════════════════════════════════════════════════════════════════
step "Shell hook ($ZSHRC)"
touch "$ZSHRC"
backup_zshrc
tmp_rc=$(mktemp)
strip_hook "$ZSHRC" > "$tmp_rc"
{
  cat "$tmp_rc"
  echo ""
  echo "$MARK_BEGIN"
  echo "# Managed by install.sh. Remove with: \"$INSTALL_DIR/install.sh\" --uninstall"
  [ "$LESS_FIX" = 1 ] && echo "export LESSUTFCHARDEF=E000-F8FF:p,F0000-FFFFD:p   # let less show Nerd Font icons"
  echo "source \"$INSTALL_DIR/decorator.zsh\""
  echo "$MARK_END"
} > "$ZSHRC"
rm -f "$tmp_rc"
ok "added the hook block"

# warn about things that also set the prompt
if grep -qE '^[^#]*(oh-my-zsh\.sh|ZSH_THEME=|powerlevel10k|starship init|prompt_[a-z]+_setup|promptinit)' "$ZSHRC"; then
  warn "$ZSHRC also loads another prompt/theme (oh-my-zsh, p10k, starship…)."
  warn "Whichever runs LAST wins. Comment the other one out if the prompt looks wrong."
fi

if zsh -i -c 'whence -w td >/dev/null' </dev/null >/dev/null 2>&1; then
  ok "verified: a new zsh loads the prompt and the 'td' command"
else
  warn "couldn't verify the hook in a fresh zsh; open a new terminal and check"
fi

# ═════════════════════════════════════════════════════════════════════════════
#  6. Login shell
# ═════════════════════════════════════════════════════════════════════════════
if [ "$login_shell" != zsh ]; then
  step "Login shell"
  zpath=$(command -v zsh)
  if [ "$SWITCH_SHELL" = 1 ] || ask "Switch your login shell from '${login_shell:-?}' to zsh ($zpath)?"; then
    grep -qx "$zpath" /etc/shells || warn "$zpath is not in /etc/shells; chsh may refuse it"
    chsh -s "$zpath" && ok "login shell is now zsh (takes effect in new terminals)"
  else
    info "kept '${login_shell:-?}'. Run 'zsh' to try the prompt, or re-run with --switch-shell."
  fi
fi

# ═════════════════════════════════════════════════════════════════════════════
step "Done"
echo "  Open a new terminal window (or run: exec zsh), then try:"
echo "    td            pick a theme with live preview"
echo "    td gallery    see every flavour, shape and colour scheme"
echo "    td help       all commands"
