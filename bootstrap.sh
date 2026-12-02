#!/usr/bin/env bash
# bootstrap.sh: turn a fresh Mac into this setup (packages, apps, settings, links).
#
#   curl -fsSL https://raw.githubusercontent.com/notmehul/dotfiles/macos/bootstrap.sh | bash
#   ~/.config/bootstrap.sh            # same, from a checkout
#   ~/.config/bootstrap.sh --dry-run  # print what it would do, change nothing
#
# Safe to re-run: every step checks first. Needs an admin account and sudo.
# Run this in Terminal.app (or iTerm/Ghostty) — GUI-elevated helpers (osascript
# "with administrator privileges") cannot write /etc/fstab on macOS 27, so the
# Lix installer fails there.
#
# What it does, in order:
#   1. Xcode Command Line Tools (git)      4. Nix (Lix installer, not Determinate)
#   2. this repo into ~/.config            5. nix/hosts/<LocalHostName>.nix for this Mac
#   3. ~/.agents (agent skills repo)       6. first darwin-rebuild switch
# Everything else (Homebrew itself, packages, casks, macOS settings, dotfile
# links) is declared in nix/ and applied by that switch. App Store apps are
# intentionally not managed.
set -euo pipefail

REPO="https://github.com/notmehul/dotfiles.git"
BRANCH="macos"
SKILLS="https://github.com/notmehul/skills.git"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
NIX_BIN="/nix/var/nix/profiles/default/bin/nix"
NIX_EXTRA=(--extra-experimental-features "nix-command flakes")

DRY=0
for a in "$@"; do case "$a" in
  --dry-run|-n) DRY=1 ;;
  -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
  *) echo "unknown flag: $a" >&2; exit 2 ;;
esac; done

say()  { printf '\n\033[1m==> %s\033[0m\n' "$*"; }
note() { printf '    %s\n' "$*"; }
run()  { if [ "$DRY" = 1 ]; then printf '    [dry] %s\n' "$*"; else "$@"; fi; }

[ "$(uname -s)" = Darwin ] || { echo "macOS only" >&2; exit 1; }
[ "$(id -u)" -ne 0 ]      || { echo "run as your normal user, not root (it uses sudo where needed)" >&2; exit 1; }
id -Gn | tr ' ' '\n' | grep -qx admin || { echo "this account is not an administrator" >&2; exit 1; }

# 1. Command Line Tools ------------------------------------------------------
say "Xcode Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then note "present"
else
  run xcode-select --install || true
  if [ "$DRY" = 0 ]; then
    note "finish the installer dialog; waiting..."
    until xcode-select -p >/dev/null 2>&1; do sleep 5; done
  fi
fi

# 2. repo --------------------------------------------------------------------
say "dotfiles repo at $CFG"
if git -C "$CFG" rev-parse --git-dir >/dev/null 2>&1; then
  note "already a git checkout: $(git -C "$CFG" remote get-url origin 2>/dev/null || echo 'no origin')"
else
  # ~/.config usually already exists on a fresh Mac, so check the repo out around it.
  # Shallow fetch: full history is huge and not needed to switch.
  run mkdir -p "$CFG"
  run git -C "$CFG" init -q -b "$BRANCH"
  run git -C "$CFG" remote add origin "$REPO"
  run git -C "$CFG" fetch -q --depth 1 origin "$BRANCH"
  run git -C "$CFG" reset -q --hard "origin/$BRANCH"
  run git -C "$CFG" branch -q -u "origin/$BRANCH"
fi

# 3. agent skills ------------------------------------------------------------
say "agent skills at ~/.agents"
if [ -d "$HOME/.agents/.git" ]; then note "present"
else run git clone -q --depth 1 "$SKILLS" "$HOME/.agents" || note "could not clone $SKILLS; clone it by hand later"; fi

# 4. Nix ---------------------------------------------------------------------
say "Nix"
if [ -x "$NIX_BIN" ]; then note "present: $("$NIX_BIN" --version)"
else
  note "installing with the Lix installer (--no-confirm)"
  note "do NOT use the Determinate installer: its daemon fights nix-darwin for /etc/nix/nix.conf"
  note "must run in a real Terminal — GUI sudo cannot write /etc/fstab on macOS 27"
  if [ "$DRY" = 1 ]; then note "[dry] curl -sSf -L https://install.lix.systems/lix | sh -s -- install --no-confirm"
  else curl -sSf -L https://install.lix.systems/lix | sh -s -- install --no-confirm; fi
fi

# 5. this Mac's host file ----------------------------------------------------
say "host file for this Mac"
HOST="$(scutil --get LocalHostName)"
HOSTFILE="$CFG/nix/hosts/$HOST.nix"
case "$(uname -m)" in arm64) SYSTEM=aarch64-darwin ;; *) SYSTEM=x86_64-darwin ;; esac
if [ -f "$HOSTFILE" ]; then note "present: nix/hosts/$HOST.nix"
else
  note "creating nix/hosts/$HOST.nix (user=$(id -un), system=$SYSTEM)"
  if [ "$DRY" = 0 ]; then
    cat > "$HOSTFILE" <<EOF
{
  # One file per Mac; the file name is \`scutil --get LocalHostName\`.
  user = "$(id -un)";
  system = "$SYSTEM";

  # Per-machine settings only. Everything shared lives in ../modules.
  module =
    { ... }:
    {
    };
}
EOF
    git -C "$CFG" add "nix/hosts/$HOST.nix"
  fi
fi

# 6. first switch ------------------------------------------------------------
say "first switch"
# nix-darwin refuses to overwrite /etc files it did not create. The Lix installer
# (and macOS) wrote these; keep them as *.before-nix-darwin and let nix-darwin own them.
#
# Exception: do NOT remove /etc/nix/nix.conf before the switch succeeds. Moving it
# first disables flakes mid-bootstrap; a failed switch then leaves the machine
# unable to retry without restoring the file by hand.
for f in /etc/bashrc /etc/zshrc /etc/zshenv /etc/zprofile; do
  if [ -e "$f" ] && { [ ! -L "$f" ] || [ "$(readlink "$f")" != "/etc/static/${f#/etc/}" ]; } && [ ! -e "$f.before-nix-darwin" ]; then
    note "keeping $f as $f.before-nix-darwin"
    run sudo mv "$f" "$f.before-nix-darwin"
  fi
done

restore_nix_conf() {
  if [ -f /etc/nix/nix.conf.before-nix-darwin ] && [ ! -e /etc/nix/nix.conf ]; then
    note "restoring /etc/nix/nix.conf after failed switch"
    sudo mv /etc/nix/nix.conf.before-nix-darwin /etc/nix/nix.conf || true
  fi
}

if [ -e /etc/nix/nix.conf ] && { [ ! -L /etc/nix/nix.conf ] || [ "$(readlink /etc/nix/nix.conf)" != "/etc/static/nix/nix.conf" ]; } && [ ! -e /etc/nix/nix.conf.before-nix-darwin ]; then
  note "moving /etc/nix/nix.conf aside for nix-darwin (restored automatically if the switch fails)"
  if [ "$DRY" = 0 ]; then
    sudo mv /etc/nix/nix.conf /etc/nix/nix.conf.before-nix-darwin
    trap restore_nix_conf EXIT
  else
    note "[dry] sudo mv /etc/nix/nix.conf /etc/nix/nix.conf.before-nix-darwin"
  fi
fi

switch_ok=0
if command -v darwin-rebuild >/dev/null 2>&1; then
  if [ "$DRY" = 1 ]; then note "[dry] sudo darwin-rebuild switch --flake $CFG/nix#$HOST"
  elif sudo darwin-rebuild switch --flake "$CFG/nix#$HOST"; then switch_ok=1
  fi
else
  if [ "$DRY" = 1 ]; then
    note "[dry] sudo $NIX_BIN ${NIX_EXTRA[*]} run nix-darwin/master#darwin-rebuild -- switch --flake $CFG/nix#$HOST"
  elif sudo "$NIX_BIN" "${NIX_EXTRA[@]}" \
      run nix-darwin/master#darwin-rebuild -- switch --flake "$CFG/nix#$HOST"; then
    switch_ok=1
  fi
fi

if [ "$DRY" = 0 ] && [ "$switch_ok" = 1 ]; then
  trap - EXIT
else
  if [ "$DRY" = 0 ]; then
    restore_nix_conf
    trap - EXIT
    echo "darwin-rebuild switch failed — see docs/new-mac.md" >&2
    exit 1
  fi
fi

# 7. post-switch nudges (macOS 27 gotchas) -----------------------------------
say "post-switch nudges"
if [ "$DRY" = 1 ]; then
  note "[dry] menu-bar Always-hide + sketchybar font register + .env template"
else
  # Menu bar: both keys = Always. Prefs alone often do not move the bar on 27.
  defaults write -g _HIHideMenuBar -bool true
  defaults write -g AppleMenuBarVisibleInFullscreen -bool false
  killall -KILL MenuBarAgent 2>/dev/null || true
  osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to true' 2>/dev/null \
    || note "could not nudge menu bar via System Events (grant Automation to Terminal if it stays visible)"

  # sketchybar-app-font: file from brew is not always registered with CoreText.
  REG="$CFG/sketchybar/bin/register-app-font"
  if [ ! -x "$REG" ] && [ -f "$REG.swift" ]; then
    xcrun swiftc -O -o "$REG" "$REG.swift" >/dev/null 2>&1 || true
  fi
  if [ -x "$REG" ]; then "$REG" >/dev/null 2>&1 || true; fi
  launchctl kickstart -k "gui/$(id -u)/sh.brew.sketchybar" 2>/dev/null || true

  if [ ! -f "$CFG/.env" ] && [ -f "$CFG/.env.example" ]; then
    cp "$CFG/.env.example" "$CFG/.env"
    note "created ~/.config/.env from .env.example — fill in the keys"
  fi

  if command -v uv >/dev/null 2>&1; then
    uv python install 3.12 --default --preview >/dev/null 2>&1 || note "uv python install 3.12 failed; run it by hand later"
  fi
fi

say "done. Still by hand (they hold secrets or need you):"
note "- cp ~/.config/.env.example ~/.config/.env   and fill in the keys (if not already created)"
note "- gh auth login;  rclone config;  sign in to Codex / Claude Code / Cursor"
note "- grant Accessibility to yabai and skhd (and Screen Recording where asked) in System Settings > Privacy & Security; the services themselves start by themselves"
note "- App Store apps are not managed — install any you want by hand"
note "- tools with their own installers: rustup, grok, cursor-agent, claude (see docs/new-mac.md)"
note "- open a new terminal tab"
