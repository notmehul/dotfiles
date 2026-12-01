# Global packages

The `Brewfile` is the list: Homebrew formulae and casks, uv tools, and npm
globals. `brew bundle --file=Brewfile` reinstalls all of it. It is regenerated
from what's installed, never edited by hand: the `brew` wrapper in `zsh/zshrc`
re-dumps it after any install/uninstall/tap, and `maintenance.sh` re-dumps it as a
backstop for installs made outside an interactive shell. Commit it like any config.

## Python — uv-managed (see docs/python.md)
The default interpreter isn't a Brewfile entry. Reinstall it with:
```sh
uv python install 3.12 --default --preview
```
Project dependencies live in each project's own `uv` venv — not here.

## Node — Homebrew-provided
Node comes from Homebrew (`brew "node"`); nvm was removed. Its globals are `npm`
lines in the Brewfile.
