# nix-darwin migration plan

Flake lives in `nix/`. One flake, one entry per Mac (`nix/hosts/<LocalHostName>.nix`).
Safety net taken 2026-12-01: git tag `pre-nix`, an APFS local snapshot, and
`.install-backups/pre-nix-*/` (stock /etc files, `defaults` exports, Brewfile, launchctl list).

## Decisions

| Topic | Choice | Why |
|---|---|---|
| Installer | Lix installer | what the nix-darwin README recommends; real uninstaller. Never Determinate Nix (its daemon owns `/etc/nix/nix.conf`). |
| Branches | nixpkgs-unstable + nix-darwin master + home-manager master | 26.05 is out of support at the end of 2026; 26.11 has no darwin channel or nix-darwin branch yet. Move all three together later. |
| Homebrew | nix-darwin `homebrew` module on the existing install; `cleanup = "check"`, never `"zap"` | zap can delete App Store apps managed by `mas` |
| Services (yabai, skhd, borders, sketchybar) | stay on Homebrew + current plists | avoids a second yabai; revisit in phase 6 |
| Dotfile links | home-manager `mkOutOfStoreSymlink` to `~/.config` | live edits, same as install.sh today |
| Secrets | `~/.config/.env`, untracked | the Nix store is world-readable; flakes only see tracked files |
| `mac-app-util` | not used | caused macOS 27 activation failures; home-manager/nix-darwin copy apps natively |

## Phases

0. Safety net. DONE.
1. Install Lix: `curl -sSf -L https://install.lix.systems/lix | sh -s -- install`, then check `nix --version` and flakes.
2. Skeleton flake in `nix/`. `darwin-rebuild build`, then `check`. `git add` first: flakes ignore untracked files.
3. First switch:
   `sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake ~/.config/nix#radiobread`
   If it aborts with "Unexpected files in /etc": `sudo mv /etc/{zshrc,zprofile,bashrc} {...}.before-nix-darwin`
   (add the suffix to each file) and re-run. Then verify a fresh login shell.
4. Homebrew into Nix: taps (all 6, incl. git-URL ones), brews, casks, masApps. Remove the Brewfile dump from the
   `brew()` wrapper in `zsh/zshrc` and from `maintenance.sh`, so Nix is the only list.
5. home-manager owns the 12 symlinks from `install.sh`. One at a time, `install.sh --check` between. Then retire it.
6. `system.defaults` (audit first, declare only checked keys); services to launchd one at a time.
7. CLI tools from Homebrew to Nix in small batches (brew entry out, nix entry in, same commit). Casks, fonts, mas
   and tap-only formulae stay on Homebrew. uv / rustup / bun / npm globals stay as they are.
8. Second Mac: clone, Lix installer, `darwin-rebuild switch`, plus one new `hosts/<name>.nix`.

## Rollback

- Bad switch: `darwin-rebuild --rollback`, or `switch --switch-generation N`.
- Out entirely: `sudo nix run nix-darwin#darwin-uninstaller`, then `/nix/nix-installer uninstall`.
- macOS update overwrote `/etc/zshrc`: rename to `.before-nix-darwin`, re-run switch.

## Known risks

- brew dump warns about a libtiff/webp dependency cycle (stale keg tabs); fix before the Brewfile moves into Nix.
- Gatekeeper may need a manual allow for GUI apps installed from nixpkgs (Settings > Privacy & Security).
