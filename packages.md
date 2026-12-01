# Global packages

Two lists, one rule: **CLI tools go in Nix, everything Nix can't give us goes in Homebrew.**

| What | Where | Examples |
|---|---|---|
| CLI tools, runtimes, language tooling | `nix/modules/home/packages.nix` | git-filter-repo, pyright, jupyterlab, hf, uv, node, pnpm, typescript, bun, gh, ffmpeg, postgres, shell tools and zsh plugins |
| Casks, fonts, App Store apps, window-manager stack, third-party-tap formulae | `nix/modules/darwin/homebrew.nix` | nothingbar, codex, fonts, Keynote, yabai, skhd, sketchybar, borders, memo, wacli, supabase, `loc` |

Edit the file, then switch:

```sh
sudo darwin-rebuild switch --flake ~/.config/nix#radiobread
```

Homebrew itself is installed and pinned by `nix-homebrew` (a fresh Mac needs no Homebrew installer).
The pin is the Homebrew version that `nix-homebrew` ships (7.0.15 at adoption). `brew update` does not
upgrade it. To move Homebrew, run `cd ~/.config/nix && nix flake update nix-homebrew`, then switch.
That only moves Homebrew when nix-homebrew bumps its pin upstream.

Installing something by hand (`brew install x`) is fine for a trial, but the next switch aborts
(nothing is removed) until it is either added to `homebrew.nix` or uninstalled.
`cleanup = "check"` is deliberate: it keeps the file and the machine identical. Upgrades are
explicit (`brew upgrade`, `nix flake update`), never a side effect of a switch.
`fzf` is also a Homebrew dependency of `memo`, so Homebrew keeps its own copy.

## Python: uv-managed (see docs/python.md)
The default interpreter isn't a package entry. Reinstall it with:
```sh
uv python install 3.12 --default --preview
```
Project dependencies live in each project's own `uv` venv, not here. Standalone Python tools
(pyright, jupyterlab, hf, git-filter-repo) come from nixpkgs, so don't `uv tool install` them.

## Node: Nix-provided
`nodejs` and the global tools (pnpm, typescript) are in `packages.nix`; nvm is gone. Don't
`npm i -g` things you want to keep: add them to the Nix list.
