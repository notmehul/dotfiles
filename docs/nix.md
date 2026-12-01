# nix-darwin migration plan

The full story (timeline, decisions with alternatives, what was not done, problems and fixes, open items) is in
[`2026-12-nix-darwin-migration.md`](2026-12-nix-darwin-migration.md). This file is the short reference.

Flake lives in `nix/`. One flake, one entry per Mac (`nix/hosts/<LocalHostName>.nix`).
Safety net taken 2026-12-01: git tag `pre-nix`, an APFS local snapshot, and
`.install-backups/pre-nix-*/` (stock /etc files, `defaults` exports, Brewfile, launchctl list).

## Decisions

| Topic | Choice | Why |
|---|---|---|
| Installer | Lix installer | what the nix-darwin README recommends; real uninstaller. Never Determinate Nix (its daemon owns `/etc/nix/nix.conf`). |
| Branches | nixpkgs-unstable + nix-darwin master + home-manager master | 26.05 is out of support at the end of 2026; 26.11 has no darwin channel or nix-darwin branch yet. Move all three together later. |
| Homebrew | `nix-homebrew` installs and pins it (`autoMigrate` adopted the existing install); nix-darwin `homebrew` module declares what is in it; `cleanup = "check"`, never `"zap"` | zap can delete App Store apps managed by `mas`; a fresh Mac needs no Homebrew installer |
| CLI tools | nixpkgs via home-manager (`modules/home/packages.nix`) | one list, same on every Mac |
| Services (yabai, skhd, borders, sketchybar) | binaries on Homebrew; launchd jobs declared in `modules/darwin/services.nix` (`launchd.user.agents`, same labels as the old plists) | a new Mac needs no hand-made plists; nix-darwin's `services.yabai` would start a second copy. Do not use `brew services` for them |
| Dotfile links | home-manager `mkOutOfStoreSymlink` to `~/.config` | live edits, same as install.sh did |
| Secrets | `~/.config/.env`, untracked | the Nix store is world-readable; flakes only see tracked files |
| `mac-app-util` | not used | caused macOS 27 activation failures; home-manager/nix-darwin copy apps natively |

## Phases

0. Safety net. DONE.
1. DONE (2026-12-01, Lix 2.95.2). Install Lix: `curl -sSf -L https://install.lix.systems/lix | sh -s -- install`, then check `nix --version` and flakes.
2. DONE. Skeleton flake in `nix/`. `darwin-rebuild build`, then `check`. `git add` first: flakes ignore untracked files.
3. DONE (generation 1, 2026-12-01). First switch:
   `sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/.config/nix#radiobread`
   If it aborts with "Unexpected files in /etc": `sudo mv /etc/{zshrc,zprofile,bashrc} {...}.before-nix-darwin`
   (add the suffix to each file) and re-run. Then verify a fresh login shell.
   What actually happened: the Lix installer had edited /etc/{nix/nix.conf,bashrc,zshrc,zshenv}; those four (plus
   /etc/zprofile, which nix-darwin also replaces) were renamed to `*.before-nix-darwin`. `sudo` has no Nix on its
   PATH, so the first switch used `/nix/var/nix/profiles/default/bin/nix`. From now on:
   `sudo darwin-rebuild switch --flake ~/.config/nix#radiobread` (git add new files first).
4. DONE. Homebrew into Nix (`nix/modules/darwin/homebrew.nix`; the old Brewfile is gone, see git history): taps (all 6, incl. git-URL ones), brews, casks, masApps. Remove the Brewfile dump from the
   `brew()` wrapper in `zsh/zshrc` and from `maintenance.sh`, so Nix is the only list.
5. DONE. home-manager owns the 13 symlinks, the codex git filter and the agent-skills links (`nix/modules/home/files.nix`). `install.sh` is retired (git history).
6. `system.defaults` (audit first, declare only checked keys); services to launchd one at a time.
7. DONE. CLI tools moved from Homebrew/uv/npm/bun to Nix (two switches: Nix copies added first, Homebrew copies
   uninstalled, then `homebrew.nix` trimmed, because `cleanup = "check"` aborts on undeclared packages). Casks, fonts,
   mas, the WM stack and tap-only formulae stay on Homebrew. rustup stays on its own installer.
8. DONE. `bootstrap.sh` recreates a Mac end to end (see `docs/new-mac.md`). Hosts are auto-discovered from
   `nix/hosts/*.nix`; Homebrew itself comes from `nix-homebrew`.

## Things nix-darwin's /etc files replace (already compensated for in `modules/darwin/default.nix`)

- Apple's `/etc/zshrc` key bindings (Delete/Home/End/Up/Down), `disable log`, COMBINING_CHARS.
- Apple's `/etc/zprofile` `path_helper`: dropped on purpose; only the Cryptex bin dir is re-added.
- `/etc/zshrc` no longer runs `compinit` (`enableGlobalCompInit = false`): `zsh/zshrc` does it once.

## Rollback

- Bad switch: `darwin-rebuild --rollback`, or `switch --switch-generation N`.
- Out entirely: `sudo nix run nix-darwin#darwin-uninstaller`, then `/nix/nix-installer uninstall`.
- macOS update overwrote `/etc/zshrc`: rename to `.before-nix-darwin`, re-run switch.

## Known risks

- `bootstrap.sh` has been dry-run only; a real fresh Mac is the first true test.
- nix-homebrew pins Homebrew to the version it ships (7.0.15 at adoption); `brew update` does not upgrade it. Update with `cd ~/.config/nix && nix flake update nix-homebrew`, which moves only when upstream bumps the pin.
- nixpkgs `ffmpeg` is not `ffmpeg-full`; `postgresql_17` data still lives in `/opt/homebrew/var/postgresql@17`.
- Gatekeeper may need a manual allow for GUI apps installed from nixpkgs (Settings > Privacy & Security).
