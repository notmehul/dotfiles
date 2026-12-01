#!/usr/bin/env bash
# bootstrap.sh: turn a fresh Mac into this setup (packages, apps, settings, links).
#
#   curl -fsSL https://raw.githubusercontent.com/notmehul/dotfiles/macos/bootstrap.sh | bash
#   ~/.config/bootstrap.sh            # same, from a checkout
#   ~/.config/bootstrap.sh --dry-run  # print what it would do, change nothing
#
# Safe to re-run: every step checks first. Needs an admin account and sudo.
# What it does, in order:
#   1. Xcode Command Line Tools (git)      4. Nix (Lix installer, not Determinate)
#   2. this repo into ~/.config            5. nix/hosts/<LocalHostName>.nix for this Mac
#   3. ~/.agents (agent skills repo)       6. first darwin-rebuild switch
# Everything else (Homebrew itself, packages, casks, App Store apps, macOS
# settings, dotfile links) is declared in nix/ and applied by that switch.
set -euo pipefail

REPO="https://github.com/notmehul/dotfiles.git"
BRANCH="macos"
SKILLS="https://github.com/notmehul/skills.git"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
NIX_BIN="/nix/var/nix/profiles/default/bin/nix"

DRY=0
for a in "$@"; do case "$a" in
  --dry-run|-n) DRY=1 ;;
  -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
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
  run mkdir -p "$CFG"
  run git -C "$CFG" init -q -b "$BRANCH"
  run git -C "$CFG" remote add origin "$REPO"
  run git -C "$CFG" fetch -q origin "$BRANCH"
  run git -C "$CFG" reset -q --hard "origin/$BRANCH"
  run git -C "$CFG" branch -q -u "origin/$BRANCH"
fi

# 3. agent skills ------------------------------------------------------------
say "agent skills at ~/.agents"
if [ -d "$HOME/.agents/.git" ]; then note "present"
else run git clone -q "$SKILLS" "$HOME/.agents" || note "could not clone $SKILLS; clone it by hand later"; fi

# 4. Nix ---------------------------------------------------------------------
say "Nix"
if [ -x "$NIX_BIN" ]; then note "present: $("$NIX_BIN" --version)"
else
  note "installing with the Lix installer (it asks before changing anything)"
  note "do NOT use the Determinate installer: its daemon fights nix-darwin for /etc/nix/nix.conf"
  if [ "$DRY" = 1 ]; then note "[dry] curl -sSf -L https://install.lix.systems/lix | sh -s -- install"
  else curl -sSf -L https://install.lix.systems/lix | sh -s -- install; fi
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
for f in /etc/nix/nix.conf /etc/bashrc /etc/zshrc /etc/zshenv /etc/zprofile; do
  if [ -e "$f" ] && { [ ! -L "$f" ] || [ "$(readlink "$f")" != "/etc/static/${f#/etc/}" ]; } && [ ! -e "$f.before-nix-darwin" ]; then
    note "keeping $f as $f.before-nix-darwin"
    run sudo mv "$f" "$f.before-nix-darwin"
  fi
done

if command -v darwin-rebuild >/dev/null 2>&1; then
  run sudo darwin-rebuild switch --flake "$CFG/nix#$HOST"
else
  run sudo "$NIX_BIN" --extra-experimental-features 'nix-command flakes' \
    run nix-darwin/master#darwin-rebuild -- switch --flake "$CFG/nix#$HOST"
fi

say "done. Still by hand (they hold secrets or need you):"
note "- sign in to the App Store, then re-run:  sudo darwin-rebuild switch --flake ~/.config/nix#$HOST"
note "- cp ~/.config/.env.example ~/.config/.env   and fill in the keys"
note "- gh auth login;  rclone config;  sign in to Codex / Claude Code / Cursor"
note "- start the window-manager services (no plists are declared): yabai/skhd --install-service then --start-service; brew services start borders sketchybar; grant Accessibility"
note "- tools with their own installers: rustup, grok, cursor-agent, claude (see docs/new-mac.md)"
note "- open a new terminal tab"
