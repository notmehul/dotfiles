#!/usr/bin/env bash
# install.sh — link this repo's configs into the places tools look for them.
#
# ~/.config IS the repo, so anything an app reads from ~/.config/<app> needs no
# link at all. This script only handles the files that live OUTSIDE ~/.config
# (~/.zshrc, ~/.claude/..., Library paths). The MANIFEST below is the single
# source of truth for those links; nix-darwin/home-manager will replace it 1:1
# (home.file."<live>".source = mkOutOfStoreSymlink "<repo>").
#
#   ./install.sh            link everything; never overwrites a differing file
#   ./install.sh --check    report-only health check (exit 1 on any problem)
#   ./install.sh --dry-run  show what would change
#   ./install.sh --adopt    on conflict, LIVE wins: copy it into the repo, then link
#   ./install.sh --force    on conflict, REPO wins: back up the live file, then link
#   ./install.sh --unlink   remove the manifest links (only symlinks that point into this repo);
#                           run before the first home-manager switch so it can take them over
set -euo pipefail

CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP="$CFG/.install-backups/$(date +%Y%m%d-%H%M%S)"
CURSOR="$HOME/Library/Application Support/Cursor/User"

MODE=link
for a in "$@"; do case "$a" in
  --check) MODE=check ;; --dry-run) MODE=dry ;; --adopt) MODE=adopt ;; --force) MODE=force ;; --unlink) MODE=unlink ;;
  -h|--help) sed -n '2,17p' "$0"; exit 0 ;; *) echo "unknown flag: $a" >&2; exit 2 ;;
esac; done

# ── MANIFEST: <path inside repo> <live path> ────────────────────────────────
# Order matters: a link may point at another link's target (codex reads the
# same shared AGENTS.md as claude).
manifest() { cat <<EOF
zsh/zshrc               $HOME/.zshrc
zsh/zprofile            $HOME/.zprofile
bash/bash_profile       $HOME/.bash_profile
git/config              $HOME/.gitconfig
claude/AGENTS.md        $HOME/.claude/AGENTS.md
claude/CLAUDE.md        $HOME/.claude/CLAUDE.md
claude/settings.json    $HOME/.claude/settings.json
claude/AGENTS.md        $HOME/.codex/AGENTS.md
codex/config.toml       $HOME/.codex/config.toml
cursor/settings.json    $CURSOR/settings.json
cursor/keybindings.json $CURSOR/keybindings.json
cursor/mcp.json         $HOME/.cursor/mcp.json
EOF
}

BAD=0
say()  { printf '%s\n' "$*"; }
act()  { [ "$MODE" = dry ] && say "  [dry] $*" || eval "$*"; }
real() { python3 -c 'import os,sys;print(os.path.realpath(sys.argv[1]))' "$1"; }

# link <repo_rel> <live>
link() {
  local repo="$CFG/$1" live="$2" state
  if   [ -L "$live" ] && [ "$(readlink "$live")" = "$repo" ];                  then state=ok
  elif [ -L "$live" ] && [ -e "$live" ] && [ "$(real "$live")" = "$(real "$repo" 2>/dev/null)" ]; then state=equivalent
  elif [ -L "$live" ] && [ ! -e "$live" ];                                     then state=dangling
  elif [ -L "$live" ];                                                         then state=elsewhere
  elif [ ! -e "$live" ] && [ -e "$repo" ];                                     then state=missing
  elif [ ! -e "$live" ] && [ ! -e "$repo" ];                                   then state=absent
  elif [ -e "$live" ] && [ ! -e "$repo" ];                                     then state=adoptable
  elif cmp -s "$live" "$repo";                                                 then state=identical
  else state=conflict; fi

  if [ "$MODE" = unlink ]; then
    case "$state" in
      ok) rm "$live"; say "✗ removed $live" ;;   # only direct links; never home-manager's (state: equivalent)
      *)             say "· kept $live  [$state]" ;;
    esac; return
  fi
  case "$state" in
    ok)         say "✓ $live"; return ;;
    absent)     say "✗ $live  (neither repo nor live exists: $1)"; BAD=1; return ;;
  esac
  if [ "$MODE" = check ]; then
    case "$state" in
      equivalent) say "~ $live  (points to the same file, via another path)" ;;
      conflict)   say "✗ $live  DIFFERS from repo $1  → run --adopt (live wins) or --force (repo wins)"; BAD=1 ;;
      *)          say "✗ $live  [$state]"; BAD=1 ;;
    esac; return
  fi

  act "mkdir -p \"$(dirname "$repo")\" \"$(dirname "$live")\""
  case "$state" in
    missing|dangling|equivalent) ;;
    identical)  act "rm \"$live\"" ;;
    adoptable)  act "mv \"$live\" \"$repo\"" ;;
    elsewhere)  if [ "$MODE" = force ] || [ "$MODE" = adopt ]; then act "rm \"$live\""
                else say "✗ $live  is a symlink to $(readlink "$live"), not the repo → use --force"; BAD=1; return; fi ;;
    conflict)
      if   [ "$MODE" = adopt ]; then act "cp \"$live\" \"$repo\"" ; act "rm \"$live\""; say "  (adopted live version into repo — review with git diff)"
      elif [ "$MODE" = force ]; then act "mkdir -p \"$BACKUP$(dirname "$live")\""; act "mv \"$live\" \"$BACKUP$live\""; say "  (live backed up to $BACKUP)"
      else say "✗ $live  DIFFERS from repo $1 — not touching it. Use --adopt (live wins) or --force (repo wins)"; BAD=1; return; fi ;;
  esac
  act "ln -sfn \"$repo\" \"$live\""
  say "→ $live -> $repo"
}

say "Linking from $CFG  (mode: $MODE)"
while read -r r l; do [ -n "$r" ] && link "$r" "$l"; done < <(manifest | sed -E 's/[[:space:]]+/ /;s/^([^ ]+) (.*)$/\1 \2/')

[ "$MODE" = unlink ] && { say ""; say "Done. Now: sudo darwin-rebuild switch --flake $CFG/nix#<host>"; exit 0; }

# ── git filter: keeps machine-local state out of codex/config.toml when committing
#    (.gitattributes names the filter; its command lives in .git/config, which isn't versioned)
if git -C "$CFG" rev-parse >/dev/null 2>&1; then
  want='python3 codex/clean-config.py'
  have="$(git -C "$CFG" config --get filter.codexcfg.clean || true)"
  if   [ "$have" = "$want" ]; then say "✓ git filter codexcfg"
  elif [ "$MODE" = check ];   then say "✗ git filter codexcfg not registered → run ./install.sh"; BAD=1
  else act "git -C \"$CFG\" config filter.codexcfg.clean \"$want\""; say "→ registered git filter codexcfg"; fi
fi

# ── Agent skills: ~/.agents/skills is its own repo; Claude only reads ~/.claude/skills
AGENTS_SKILLS="$HOME/.agents/skills"
if [ -d "$AGENTS_SKILLS" ]; then
  [ "$MODE" = check ] || say "Linking agent skills into ~/.claude/skills ..."
  [ "$MODE" = check ] || act "mkdir -p \"$HOME/.claude/skills\""
  miss=0
  for s in "$AGENTS_SKILLS"/*/; do
    name="$(basename "$s")"; dest="$HOME/.claude/skills/$name"
    if [ -L "$dest" ] && [ "$(readlink "$dest")" = "../../.agents/skills/$name" ]; then continue; fi
    if [ -d "$dest" ] && [ ! -L "$dest" ]; then            # a real directory: a copy, not a link
      if diff -rq "$dest" "$s" >/dev/null 2>&1; then
        if [ "$MODE" = check ]; then say "✗ skill $name is a copy (identical) — run install.sh to link it"; miss=1; BAD=1; continue; fi
        act "rm -rf \"$dest\""                              # identical copy: safe to replace
      else say "✗ skill $name is a real dir that DIFFERS from ~/.agents — resolve by hand"; miss=1; BAD=1; continue; fi
    fi
    if [ "$MODE" = check ]; then say "✗ skill $name not linked"; miss=1; BAD=1; continue; fi
    act "ln -sfn \"../../.agents/skills/$name\" \"$dest\""; say "→ skill $name"
  done
  # dangling skill links (skill deleted from ~/.agents)
  for d in "$HOME"/.claude/skills/*; do
    [ -L "$d" ] && [ ! -e "$d" ] && { say "✗ dangling skill link $d"; BAD=1; [ "$MODE" = check ] || act "rm \"$d\""; }
  done
  [ "$MODE" = check ] && [ "$miss" = 0 ] && say "✓ agent skills"
else
  say "(skip skills: ~/.agents not cloned)"
fi

# ── Coverage: what lives in ~/.config but is neither tracked nor known state?
if [ "$MODE" = check ] && git -C "$CFG" rev-parse >/dev/null 2>&1; then
  say ""; say "Ignored by the allowlist (app state — fine unless you meant to track it):"
  git -C "$CFG" status --short --ignored | sed -n 's/^!! /  /p'
  say ""; say "Real config files outside the repo that no link manages:"
  for f in "$HOME/.codex/config.toml" "$HOME/.npmrc" "$HOME/.ssh/config" "$HOME/.aws/config"; do
    [ -f "$f" ] && [ ! -L "$f" ] && say "  $f"
  done
fi

say ""
if [ "$MODE" = check ]; then [ "$BAD" = 0 ] && say "All good." || { say "Problems found."; exit 1; }
else say "Done. Next: darwin-rebuild switch --flake $CFG/nix#<host>   (secrets are not managed here — see README.md)"; [ "$BAD" = 0 ] || exit 1; fi
