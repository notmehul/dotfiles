# Setting up a new Mac

```sh
curl -fsSL https://raw.githubusercontent.com/notmehul/dotfiles/macos/bootstrap.sh | bash
```

`bootstrap.sh` installs the Command Line Tools, checks this repo out into `~/.config`, clones
`~/.agents`, installs Nix (Lix installer), writes `nix/hosts/<LocalHostName>.nix` for the new Mac,
and runs the first `darwin-rebuild switch`. That switch installs Homebrew, every package, cask and
App Store app, applies the macOS settings, and links the dotfiles. Re-running it is safe.
`--dry-run` prints what it would do.

Set the Mac's name first (System Settings > General > About), because the host file is named after
`scutil --get LocalHostName`. If the account name differs from `radiohead` that is fine: the host
file carries the user.

## What is NOT in the flake (do these by hand)

| What | Why | How |
|---|---|---|
| App Store sign-in | `mas` needs a signed-in store, then re-run the switch | App Store app, then `sudo darwin-rebuild switch --flake ~/.config/nix#<host>` |
| Secrets | never committed | `cp ~/.config/.env.example ~/.config/.env` and fill in |
| `gh`, `rclone`, Codex, Claude Code, Cursor logins | tokens live in each tool | `gh auth login`, `rclone config`, sign in |
| rustup | its installer owns `~/.cargo`, `~/.rustup` | `curl https://sh.rustup.rs -sSf \| sh` (`zsh/zshenv` already sources `~/.cargo/env`) |
| grok, cursor-agent, claude (native installs) | self-updating tools with their own installers | their install one-liners |
| yabai, skhd permissions | the switch installs the binaries and declares their launchd services (`nix/modules/darwin/services.nix`; they wait for the binary, then start), but macOS permissions can never be declared | Grant Accessibility to yabai and skhd (and Screen Recording where asked) in System Settings > Privacy & Security. Do not run `--install-service` or `brew services` for these four. Untested on a fresh Mac. |
| Login items (NothingBar, BetterDisplay) | not declared | System Settings > General > Login Items |
| Python | uv manages it | `uv python install 3.12 --default --preview` |
| FileVault, firewall | deliberately not managed | FileVault on, firewall off |
| SIP / yabai scripting addition | needs Recovery mode | only if you want window opacity and Space moves |
| Touch ID | enrol a fingerprint | System Settings; `sudo` then uses it (declared in nix) |

## If the first switch stops

- "Unexpected files in /etc": rename each listed file to `<name>.before-nix-darwin` and re-run.
- A dotfile such as `~/.zshrc` already exists as a real file: home-manager renames it to
  `<name>.pre-nix`. If a `.pre-nix` already exists, delete or move it first.
- `brew bundle` fails on App Store apps: sign in to the App Store, re-run.
- Anything else: `sudo darwin-rebuild --rollback`, then see `docs/nix.md`.
