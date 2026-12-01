# dotfiles (`~/.config`)

Single source of truth for my macOS setup. The repo lives at `~/.config`, so anything an
app reads from `~/.config/<app>` needs no link at all. Configs tools expect **elsewhere**
(`~/.zshrc`, `~/.gitconfig`, `~/.claude/…`, `~/.codex/…`, Cursor) are symlinked back from
here by home-manager ([`nix/modules/home/files.nix`](nix/modules/home/files.nix) is the one
list of every such link). Edit the file in this repo → the live config updates, no rebuild.
The whole system (packages, macOS settings, links) is declared in [`nix/`](nix/); see
[`docs/nix.md`](docs/nix.md).

**Allowlist, not blocklist.** [`.gitignore`](.gitignore) ignores everything in `~/.config`
(`/*`) and opts tracked things back in, so app state (Raycast, fish, locks, caches) can
never leak into git. Track a new app by adding it to the allowlist, then `git add` it.

Apply any change to the system with:

```sh
sudo darwin-rebuild switch --flake ~/.config/nix#$(scutil --get LocalHostName)   # git add new files first
```

> **Branches:** `macos` (current) · `bspwm` (old Linux setup, archived).

## Set up a new machine

```sh
curl -fsSL https://raw.githubusercontent.com/notmehul/dotfiles/macos/bootstrap.sh | bash
```

One script: Command Line Tools, this repo into `~/.config`, `~/.agents`, Nix (Lix installer), a host
file for the new Mac, and the first `darwin-rebuild switch`, which installs Homebrew, every package,
cask and App Store app, applies the macOS settings and links the dotfiles. Details, the short list
of things that stay manual, and troubleshooting: [`docs/new-mac.md`](docs/new-mac.md).

Then recreate the **secrets** (intentionally NOT in the repo — see below).

## Maintenance

```sh
./maintenance.sh            # reclaim disk from regenerable caches (npm, uv, bun, brew, pods)
./maintenance.sh --deep     # also clears re-downloadable caches (HuggingFace, Playwright, …)
./maintenance.sh --dry-run  # preview, change nothing
```

See [`docs/2026-12-nix-darwin-migration.md`](docs/2026-12-nix-darwin-migration.md) for the full record of the
nix-darwin migration (every decision, what was and was not done, and why),
[`docs/changelog.md`](docs/changelog.md) for the earlier overhaul of this repo, and
[`docs/python.md`](docs/python.md) for the Python/uv workflow.

## What's tracked

| Area | Path | Linked to |
| --- | --- | --- |
| Shell | `zsh/{zshrc,zprofile,zshenv}`, `bash/bash_profile` | `~/.zshrc`, `~/.zprofile`, `~/.zshenv`, `~/.bash_profile` |
| Git | `git/config`, `git/ignore` | `~/.gitconfig` (also read via XDG) |
| Packages | `nix/modules/home/packages.nix` (CLI tools), `nix/modules/darwin/homebrew.nix` (casks, fonts, App Store apps, WM stack), `packages.md` | `darwin-rebuild switch` |
| Python | `uv/uv.toml` (uv manages Python — see `docs/python.md`) | in-place |
| Nix | `nix/` (flake: nix-darwin + home-manager) | `/etc`, `/run/current-system`, links below |
| Scripts/docs | `bootstrap.sh` (new Mac), `maintenance.sh`, `docs/` | — |
| Shell tooling | fzf, atuin, bat, duf, zoxide + zsh-autosuggestions/fast-syntax-highlighting/completions, from Nix, wired in `zsh/zshrc` | — |
| Window mgmt | `yabai/`, `skhd/`, `sketchybar/` | in-place (already under `~/.config`) |
| Terminal/prompt | `ghostty/`, `starship.toml` | in-place |
| Editors | `cursor/{settings,keybindings}.json` | Cursor → `~/Library/Application Support/Cursor/User/` |
| AI tools | `claude/{CLAUDE.md,AGENTS.md,settings.json}`, `codex/config.toml`, `cursor/mcp.json` | `~/.claude/`, `~/.codex/AGENTS.md` (same shared `AGENTS.md`), `~/.codex/config.toml`, `~/.cursor/mcp.json` |
| Zed | `zed/{settings,keymap}.json` | in-place (embeddings/prompts stay local, ignored) |
| Agent skills | `~/.agents/skills/` (separate repo — see `~/.agents/README.md`) | Codex reads natively; home-manager symlinks them into `~/.claude/skills` |
| Misc | `gh/config.yml`, `htop/`, `cmux/` | in-place |

## Secrets — recreate per device (never committed)

API keys live in a single gitignored **`.env`** (sourced by `zsh/zshrc`); configs
reference them via env vars (e.g. Codex `bearer_token_env_var`, context7 `CONTEXT7_API_KEY`,
Gemini `${NOTION_API_KEY}`). Copy the template and fill it in:

```sh
cp .env.example .env   # then paste your keys
```

Other per-device secrets (recreate via each tool, not stored here):

| Secret | Regenerate with |
| --- | --- |
| `gh/hosts.yml` | `gh auth login` |
| `rclone/rclone.conf` | `rclone config` |
| `~/.codex/auth.json` | sign in to Codex |
| `~/.claude/settings.local.json` | recreated by Claude Code |
| `gemini/settings.json` | local-only (holds a Notion token); use `${NOTION_API_KEY}` if you re-add it |

Zed has no env-var support in its settings, so its Context7 server is launched as
`zsh -lc '. ~/.config/.env; exec npx @upstash/context7-mcp'` — the key stays in `.env`,
and `zed/settings.json` is safe to track.

## ⚠️ Not portable / kept local-only

These exist on disk but are **gitignored** because they mix in live secrets or
machine-specific state — recreate or hand-edit them per machine:

- **`~/.codex/config.toml`** — secrets now externalized to `.env` (`TYPMO_API_KEY`,
  `CONTEXT7_API_KEY`); file stays local-only because it also has a per-machine
  `[projects.*]` trust list and tool-managed plugin/marketplace state.
- **`zed/settings.json`** — context7 key still inline (Zed lacks reliable env-var
  expansion for extension settings); kept local-only. Rotate if ever exposed.

**Things that simply can't live here (reinstall, don't symlink):**
- Global packages: tools that used to be npm globals / uv tools are in `nix/modules/home/packages.nix`; see `packages.md`.
- Runtime/version managers: uv-managed Pythons (`uv python install`). Node is Nix-provided; rustup keeps its own installer.
- App state/caches: `~/.claude/{projects,sessions,plugins,…}`, `~/.codex/{sessions,sqlite,…}`,
  `zed/embeddings`. All ignored (the allowlist `.gitignore` never tracks app state).

## Notes / cleanup backlog

- **Cursor atomic-save caveat:** Cursor may replace the symlinked `settings.json` with a
  real file on save. If your changes stop syncing to the repo, copy the live file into the repo, delete
  the live one, and switch again (a leftover `*.pre-nix` backup also blocks a switch: remove it first).
- **Agent skills:** consolidated to a single canonical pool at **`~/.agents/skills`** (its
  own git repo), read natively by Codex and symlinked into `~/.claude/skills`
  by home-manager (`files.nix`). The old drifted per-tool copies (`opencode/skill/`, `~/.codex/skills/`)
  are gone. See `~/.agents/README.md` for the layout and how to reproduce third-party skills.
- **Python:** consolidated onto uv (3.12 default) — see `docs/python.md`. One step left:
  uninstall the python.org Framework once its old tools are fully migrated (needs `sudo`).
- **Node:** consolidated onto Nix node (nvm removed, ~2.1 GB freed); pnpm and typescript from Nix too.
- **Git identity:** `git/config` uses `mehulsrivastava090801@gmail.com`. Use a per-dir
  `includeIf` if you want a separate work identity (`hello@biome.in`).

## Roadmap: Nix

**nix-darwin + home-manager** is live (see `docs/nix.md` for the phase list and what is left).
It replaced `install.sh` with declarative `home.file` entries pointing at these same files.
Goal: one repo that keeps several Macs in sync.

Decisions so far (2026-12-01):
- **nix-darwin + home-manager**, flake in `~/.config/nix/` (already allowlisted in `.gitignore`).
- Casks and App Store apps are declared in `homebrew.casks` / `homebrew.masApps` in
  `nix/modules/darwin/homebrew.nix`; CLI tools are in `nix/modules/home/packages.nix`.
- Firewall stays off. FileVault stays on (not managed by nix, no interaction).
- No SSH key for now (GitHub access is HTTPS via `gh`); set one up per machine if needed.
- yabai's scripting addition is not used (SIP stays on).
- Per-device secrets stay in `.env` and each tool's own login. Not in the flake.
- Raycast and Zen/Arc/Brave are gone; browsers sync via their own accounts, not this repo.
