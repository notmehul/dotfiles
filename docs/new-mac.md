# Setting up a new Mac

```sh
# Run in Terminal.app / iTerm / Ghostty — not a GUI "admin privileges" helper.
curl -fsSL https://raw.githubusercontent.com/notmehul/dotfiles/macos/bootstrap.sh | bash
```

`bootstrap.sh` installs the Command Line Tools, checks this repo out into `~/.config`, clones
`~/.agents`, installs Nix (Lix installer with `--no-confirm`), writes
`nix/hosts/<LocalHostName>.nix` for the new Mac, and runs the first `darwin-rebuild switch`.
That switch installs Homebrew, every package and cask, applies the macOS settings, and links the
dotfiles. Re-running it is safe. `--dry-run` prints what it would do.

Set the Mac's name first (System Settings > General > About), because the host file is named after
`scutil --get LocalHostName`. If the account name differs from `radiohead` that is fine: the host
file carries the user.

## What is NOT in the flake (do these by hand)

| What | Why | How |
|---|---|---|
| App Store apps | intentionally not declared (`masApps` left empty) | Install from the App Store by hand if you want them |
| Secrets | never committed | `cp ~/.config/.env.example ~/.config/.env` and fill in |
| `gh`, `rclone`, Codex, Claude Code, Cursor logins | tokens live in each tool | `gh auth login`, `rclone config`, sign in |
| rustup | its installer owns `~/.cargo`, `~/.rustup` | `curl https://sh.rustup.rs -sSf \| sh` (`zsh/zshenv` already sources `~/.cargo/env`) |
| grok, cursor-agent, claude (native installs) | self-updating tools with their own installers | their install one-liners |
| yabai, skhd permissions | the switch installs the binaries and declares their launchd services (`nix/modules/darwin/services.nix`; they wait for the binary, then start), but macOS permissions can never be declared | Grant Accessibility to yabai and skhd (and Screen Recording where asked) in System Settings > Privacy & Security. Do not run `--install-service` or `brew services` for these four. |
| Login items (NothingBar, BetterDisplay) | not declared | System Settings > General > Login Items |
| Python | uv manages it | `uv python install 3.12 --default --preview` (bootstrap also tries this) |
| FileVault, firewall | deliberately not managed | FileVault on, firewall off |
| SIP / yabai scripting addition | needs Recovery mode | only if you want window opacity and Space moves |
| Touch ID | enrol a fingerprint | System Settings; `sudo` then uses it (declared in nix) |

## Pitfalls this bootstrap already guards against

These bit a real first-boot on macOS 27; the scripts/modules now absorb them:

| Symptom | Cause | Guard |
|---|---|---|
| Lix dies on `/etc/fstab` "Operation not permitted" | GUI-elevated `osascript` sudo cannot write fstab | Run bootstrap in a real Terminal; documented above |
| First switch fails, then `nix` cannot use flakes | `/etc/nix/nix.conf` was moved aside before a successful switch | bootstrap restores it on failure; always passes `--extra-experimental-features` |
| `brew bundle` aborts the whole switch | App Store / `mas` apps not signed in | `masApps` removed from `homebrew.nix` |
| System menu bar stays visible; sketchybar sits below it | `_HIHideMenuBar` alone is incomplete on macOS 15+/27 | Both prefs + MenuBarAgent/System Events nudge in bootstrap and `home.activation` |
| Space labels show `:safari:` instead of icons | `sketchybar-app-font` file present but not registered with CoreText | cask in Homebrew + `register-app-font` at sketchybar start and on every switch |

## If the first switch stops

- "Unexpected files in /etc": rename each listed file to `<name>.before-nix-darwin` and re-run.
- A dotfile such as `~/.zshrc` already exists as a real file: home-manager renames it to
  `<name>.pre-nix`. If a `.pre-nix` already exists, delete or move it first.
- Menu bar still visible after switch: System Settings → Menu Bar → Automatically hide → **Always**,
  or re-run the switch (activation nudges MenuBarAgent).
- Icons still text ligatures: `brew reinstall --cask font-sketchybar-app-font` then
  `xcrun swiftc -O -o ~/.config/sketchybar/bin/register-app-font ~/.config/sketchybar/bin/register-app-font.swift && ~/.config/sketchybar/bin/register-app-font` and restart sketchybar.
- Anything else: `sudo darwin-rebuild --rollback`, then see `docs/nix.md`.
