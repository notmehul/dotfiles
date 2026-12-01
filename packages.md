# Global packages

`nix/modules/darwin/homebrew.nix` is the list: Homebrew taps, formulae, casks,
App Store apps (`mas`), uv tools and npm globals. nix-darwin turns it into a
Brewfile and runs `brew bundle` on every `darwin-rebuild switch`, so the
list is declarative: edit the file, then switch.

```sh
sudo darwin-rebuild switch --flake ~/.config/nix#radiobread
```

Installing something by hand (`brew install x`) is fine for a trial, but the next
switch aborts (nothing is removed) until it is either added to `homebrew.nix` or
uninstalled. `cleanup = "check"` is deliberate: it keeps this file and the
machine identical. Upgrades are explicit (`brew upgrade`), never part of a switch.

CLI tools that don't need a tap or a Homebrew-only build are moving to Nix itself
(`nix/modules/home`). See `docs/nix.md`.

## Python — uv-managed (see docs/python.md)
The default interpreter isn't a Homebrew entry. Reinstall it with:
```sh
uv python install 3.12 --default --preview
```
Project dependencies live in each project's own `uv` venv — not here.

## Node — Homebrew-provided
Node comes from Homebrew (`brew "node"`); nvm was removed. Its globals are the
`npm` lines in `extraConfig` in `homebrew.nix`.
