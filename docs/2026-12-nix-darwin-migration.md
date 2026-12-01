# The 2026-12-01 migration: from a 5-year-old Mac to a reproducible nix-darwin setup

This is the long-term record of one working session (Tuesday 1 December 2026, about 15:51 to 19:35
IST) in which a five-year-old work and college MacBook (`radiobread`, user `radiohead`,
macOS 27.2.1, Apple silicon) was cleaned to a known state and then put under one git repo that
drives nix-darwin and Home Manager. It records what was found, what was decided and why, what was
done, what was deliberately **not** done, what went wrong, and how to operate the result.

Day-to-day instructions live elsewhere and are shorter: [`../README.md`](../README.md) (how the repo
works), [`nix.md`](nix.md) (decisions table, phase list, rollback), [`new-mac.md`](new-mac.md)
(setting up another Mac), [`../packages.md`](../packages.md) (where packages are declared),
[`python.md`](python.md) (uv). [`changelog.md`](changelog.md) covers the earlier overhaul (before
this session) and [`inventory.md`](inventory.md) is the pre-cleanup package and app inventory (a
snapshot of the Mac as it was, not a description of how it is now).

---

## 1. Goal and what "done" means

**Goal (the user's words, condensed):** keep this Mac and a second Mac that is coming in sync from one
repo, optimise for efficiency and cleanliness over time, and make the second Mac recreatable from
the repo alone. The repo is `github.com/notmehul/dotfiles`, branch `macos`, checked out at
`~/.config`.

**Done means:**

1. Every command-line tool that nixpkgs offers is declared in Nix (`nix/modules/home/packages.nix`). The few that are tap-only or not in nixpkgs (`loc`, `memo`, `wacli`, `supabase`, the window-manager tools) stay in Homebrew.
2. Everything that stays on Homebrew (casks, fonts, App Store apps, window-manager stack,
   third-party-tap formulae) is declared in `nix/modules/darwin/homebrew.nix`, and Homebrew itself is
   installed and pinned by `nix-homebrew`.
3. macOS preferences the user set on purpose are declared (`nix/modules/darwin/defaults.nix`).
4. Every dotfile that has to live outside `~/.config` is a Home Manager link back into the repo.
5. One script (`bootstrap.sh`) takes a fresh Mac through to the first switch.
6. Secrets never enter git or the Nix store.

**Status at the end of the session:** 1 to 4 and 6 are done and verified on this Mac. 5 is written and
dry-run only, because there is no fresh Mac to run it on. Section 9 lists the known gaps honestly.

## 2. Timeline

| Time (IST) | What happened |
|---|---|
| 15:51 | Asked for a deep audit of `~/.config`, `~/.agents` and everything else, with nix-darwin in mind. Read-only audit delivered. |
| 16:03 | "Start from scratch": remove the old nix-darwin remnants, noise, and opencode. |
| 16:10 | Remove Sanity, membench, mem0, cognee, emacs, omo, Omi. Final scan. |
| 16:20 | Screenshot of someone else's dotfiles. Discussion of repo layout. |
| 16:25 | User pushed back on creating a new `~/dotfiles`; decided to keep `~/.config` as the repo. Allowlist `.gitignore`, `install.sh` manifest. |
| 16:45 | Secrets split; Codex and Zed configs linked into the repo. |
| 16:55 | Package, cask and tool inventory (`docs/inventory.md`). |
| 17:11 | Cleanup round 2, `mas`, system decisions, repo backups. |
| 17:28 | Post-reboot verification. |
| 17:39 | Housekeeping fixes (colorbars, plist PATHs, Homebrew upgrade). |
| 17:51 | Asked for a nix-darwin plan from web research matched to this machine. |
| 18:10 | Phase 0 safety net. |
| 18:16 | Lix installed. |
| 18:26 | **First switch (generation 1).** |
| 18:32 | Generation 2: Homebrew declared. |
| 18:35 | Generation 3: Home Manager links. `install.sh` retired. |
| 18:42 | Generation 4: macOS defaults. |
| 18:57 | Generation 5 ("switch A"): CLI tools added to Nix, zsh cleaned. |
| 19:06 | Generation 6 ("switch B"): Homebrew trimmed, `nix-homebrew` added. |
| 19:15 | This document. |
| 19:30 | **Generation 7: WM launchd services declared** (`services.nix`). |
| 19:31 | Verified after the switch; login items reviewed (section 5.9). |

## 3. Where we started (audit findings)

The first audit found a Mac that had accumulated five years of experiments. The findings that shaped
everything after:

**Blockers for nix-darwin**
- A broken January 2025 nix-darwin experiment had left `/etc/static`, a dangling `/etc/zshenv`
  symlink, `/etc/bash.bashrc`, three `*.before-nix-darwin` backups, an `/etc/ssh/ssh_config.d` drop-in,
  a `run` line in `/etc/synthetic.conf` and `~/.local/state/nix`. nix-darwin aborts when a live
  `/etc` file and its `.before-nix-darwin` backup both exist.
- `/nix` did not exist (the earlier install had been deleted), macOS was 27.2.1.
- A dead x86-64 AWS CLI in `/usr/local` (no Rosetta installed).

**Secrets and leaks**
- A live Sanity token in an untracked `sanity/config.json`, an inline Context7 key and Sanity bearer
  header in Zed's settings, and keys in an opencode accounts file. Flakes copy every tracked file into
  the world-readable Nix store, so these would have leaked on a careless `git add`.

**Drift and noise**
- Live `~/.claude/CLAUDE.md` and `~/.claude/AGENTS.md` were newer (September 2026) than the repo copies
  (February 2026), so the old `install.sh` would have overwritten the newer files. `~/.codex/AGENTS.md`
  pointed at `~/.claude/AGENTS.md` rather than the repo. `~/.cursor/mcp.json` and
  `~/.codex/config.toml` were real files outside the repo.
- `~/.codex/config.toml` was about 1 MB, with roughly 9,000 junk `[projects.*]` trust entries (mostly
  temporary probe directories) plus app-managed tables.
- About 15 dead tool dot-directories (`~/.openclaw`, `~/.omo`, `~/.membench`, `~/.pi`, `~/.hermes`,
  `~/.omi`, ...), three dangling skill symlinks in `~/.cursor/skills-cursor`, a leftover kitty config.
- Duplicated PATH entries (no `typeset -U path`), `rustup` lines in `~/.zshenv`/`~/.profile`/`~/.tcshrc`,
  stale `~/.npmrc` line, hand-written launchd plists whose PATH named deleted toolchains (anaconda,
  pyenv, nvm, Python.framework, Go, VMware).
- Seven browsers, about 20 apps not installed through Homebrew, a Brewfile that had drifted from reality.

**What was already good:** SIP on, FileVault on, no MDM, admin account, 190 GB free, Apple-silicon,
one hostname (`radiobread`) that became the flake key.

## 4. Decisions register

Each row: what was chosen, what else was considered, why, and when to revisit.

### 4.1 Repo structure

| Decision | Alternatives | Why | Revisit when |
|---|---|---|---|
| **`~/.config` stays the repo** (not a new `~/dotfiles`) | Move the repo to `~/dotfiles` and link each app folder into `~/.config` (the screenshot approach) | User objected: an existing folder already does the job. The real problem was noise, not location. The allowlist gives the same "only what I link is tracked" property without moving anything. | Never expected |
| **Allowlist `.gitignore`** (`/*` ignored, each tracked path opted in) | Blocklist of 29 rules, which kept leaking `raycast/` (119 MB), `fish/`, lockfiles | Apps can write anything into `~/.config` and git never sees it. New tracked app = one line. | When adding an app: add a line and `git add` |
| **Live files won when they differed from the repo** (`--adopt`) | Repo wins (the old behaviour) | Live files were months newer; repo-wins would have destroyed current instructions. | Done once |
| **One shared `claude/AGENTS.md`** read by Claude and Codex | Separate copies | They had drifted; one file ends that. | |
| **Codex config tracked through a git clean filter** (`codex/clean-config.py`) | Prune the live file; keep it untracked | The desktop app rewrites it constantly. The filter strips `[projects.*]`, `tui` counters, `node_repl`, `computer-use`, marketplaces, shell policy, per-path desktop prefs and `notify` on commit, so the repo holds about 125 lines of real preferences and the live file stays complete. | If it ever dirties the repo again, extend the strip list |

### 4.2 Secrets

| Decision | Why |
|---|---|
| Secrets live in one untracked `~/.config/.env` (template: `.env.example`), sourced by `zsh/zshrc` | The Nix store is world-readable; flakes only see tracked files; `.env` is invisible to both. Keys: `CONTEXT7_API_KEY`, `TYPMO_API_KEY`, `NOTION_API_KEY`. |
| Never put secrets in Nix; no sops-nix/agenix for now | Extra machinery for three keys. Can be added later. |
| Zed's Context7 server is launched as `zsh -lc '. ~/.config/.env; exec npx @upstash/context7-mcp'` | Zed has no env-var support in settings; this keeps the key out of `zed/settings.json`, so the file is tracked. Verified under a bare environment; not verified in Zed's UI. |
| Per-device logins stay manual (`gh`, `rclone`, Codex, Claude Code, Cursor) | Tokens belong to each tool. |
| Safety net in `.gitignore` for `.env`, `gh/hosts.yml`, `rclone/`, `gemini/settings.json`, `.claude/settings.local.json` | Allowed directories could otherwise let a secret slip in. |

### 4.3 Nix itself

| Decision | Alternatives | Why |
|---|---|---|
| **Lix installer** (Lix 2.95.2) | Determinate Nix; official NixOS installer | The nix-darwin README recommends Lix for its real uninstaller. Determinate's daemon takes over `/etc/nix/nix.conf`, which fights nix-darwin. The official installer was still beta. |
| **`nixpkgs-unstable` + nix-darwin `master` + Home Manager `master`**, each with `inputs.nixpkgs.follows` | Stable 26.05 | 26.05 loses support at the end of December 2026; 26.11 had no darwin branch and nix-darwin has no 26.11 branch yet. The three inputs must always move together. Move to 26.11 once nix-darwin has `nix-darwin-26.11`. |
| `system.stateVersion = 6`, `home.stateVersion = "26.05"` | | Set once; never bump without reading the changelog. |
| nix-darwin manages Nix after the first switch (`nix.enable = true`) | | Upstream default with Lix. Weekly GC (Sunday 03:15, keep 30 days), automatic store optimise. |
| **No `mac-app-util`** | | Caused activation failures on macOS 27; GUI apps are casks anyway. |
| Flake lives in `~/.config/nix/` | `~/.config/nix-darwin`, repo root | `!/nix/` was already allowlisted; one repo. |
| Hosts auto-discovered from `nix/hosts/*.nix` | Hand-listed host entries | A new Mac is one new file. The file name must equal `scutil --get LocalHostName`. Each file is an attrset `{ user; system; module }`. |

### 4.4 How files get where

| Decision | Why |
|---|---|
| Home Manager used for **files and packages only**. `programs.zsh` and `programs.git` stay off. | They would generate `~/.zshrc` and `~/.gitconfig`, which this repo already owns. |
| Links use `mkOutOfStoreSymlink "/Users/<user>/.config/<path>"` | Points at the live checkout, so edits apply without a rebuild. A flake-relative path would point into the read-only store. |
| `backupFileExtension = "pre-nix"` | A pre-existing real file is renamed instead of aborting. Caveat: an existing `*.pre-nix` makes the switch fail. |
| Only files that live **outside** `~/.config` are linked (13 of them, `modules/home/files.nix`). Anything an app reads from `~/.config/<app>` needs nothing. | The repo is `~/.config`. |
| Agent skills (`~/.agents/skills`, its own repo) are linked into `~/.claude/skills` by an activation script that also removes dangling links and leaves real directories alone | Claude only reads `~/.claude/skills`; Codex reads `~/.agents/skills` natively. |
| The `codexcfg` git filter is re-registered on every switch | It lives in `.git/config`, which git does not version. |
| `install.sh` (manifest, `--check`, `--adopt`, `--force`, `--unlink`) was written, then **retired** once Home Manager owned the links | Two systems would disagree. It is in git history. |

### 4.5 Homebrew

| Decision | Why |
|---|---|
| nix-darwin `homebrew` module declares taps, brews, casks and `masApps` | One list, generated Brewfile. |
| `onActivation.cleanup = "check"` (**never `"zap"`**) | `check` aborts the whole switch, removing nothing, if anything is installed that is not declared. `zap` can uninstall App Store apps. |
| `autoUpdate = false`, `upgrade = false` | A switch must be repeatable. Upgrades are explicit (`brew upgrade`). |
| All six taps declared with `trusted = true`, three with git clone URLs | Homebrew 7 requires explicit tap trust. Formulae from taps are trusted by default. |
| The old `Brewfile` and its auto-dump (a `brew()` wrapper in `zshrc`, a step in `maintenance.sh`) were deleted | Two sources of truth would fight. The wrapper now only prints a reminder after install/uninstall/tap. |
| **`nix-homebrew`** (`autoMigrate = true`, `mutableTaps = true`) installs and pins Homebrew | A fresh Mac needs Homebrew before `brew bundle` can run. `autoMigrate` adopted the existing install (it deletes only git-tracked Homebrew code, keeping Cellar, Caskroom and taps). `mutableTaps` keeps `brew tap` working for the git-URL taps. |
| Homebrew is therefore pinned to what nix-homebrew ships (7.0.15 at adoption; the Mac had 7.0.18) | The cost of declarative Homebrew. `brew update` does not upgrade Homebrew; `nix flake update nix-homebrew` only moves it when upstream bumps its pin. |
| `fzf` stays installed in Homebrew as well as Nix | `memo` (a tap formula) depends on it. |

### 4.6 What goes in Nix and what does not

| Tool or group | Where | Why |
|---|---|---|
| 38 CLI tools (see section 6.3) | **Nix** | One list, same on every Mac. |
| `node` (26.13.1 from nixpkgs vs 26.14 before), `pnpm`, `typescript`, `bun` | Nix | Replaces Homebrew node, npm globals and the self-installed bun. |
| `git-filter-repo`, `pyright`, `jupyterlab`, `hf` (huggingface-hub) | Nix | Were `uv tool install`; nixpkgs has them. Do not `uv tool install` them again. |
| Python interpreters | **uv** (`uv python install 3.12 --default --preview`) | Project venvs belong to uv. `uv` itself is from Nix. |
| `ffmpeg` | Nix, plain `ffmpeg` (not `ffmpeg-full`) | Full is a much heavier closure. A real encode worked with Homebrew's before the move; the Nix build was only checked for presence. |
| `postgresql_17` | Nix | The data directory stays at `/opt/homebrew/var/postgresql@17`. |
| `mas` | Nix (nix-darwin also supplies its own during activation) | |
| Casks, fonts, App Store apps | Homebrew (declared) | Keeps TCC permissions, auto-update and Spotlight behaviour. GUI apps from nixpkgs were the main macOS pain point. |
| yabai, skhd, borders, sketchybar | Homebrew (taps, sketchybar `HEAD`) | Track new macOS releases faster than nixpkgs. |
| `memo`, `wacli`, `supabase`, `loc` | Homebrew | Tap formulae, or not in nixpkgs. |
| `claude`, `cursor-agent`, `grok` | **Their own installers** | Fast-moving, self-updating (about 1.4 GB of versions each). Not frozen in Nix. |
| `rustup` | **Its own installer** | See section 8: this deviates from an earlier suggestion. |
| `CuaDriver`, Cursor, Zed, Dia, etc. | By hand | The user chose to leave apps not installed through Homebrew as they are. |

### 4.7 macOS settings and system

| Decision | Why |
|---|---|
| `system.defaults` declares **only** keys that were deliberately set (Dock, Finder, keyboard, scrolling, clock, screenshots, Stage Manager off, Fn key, mouse and trackpad speed, menu-bar auto-hide). Every value was read from the Mac first; the switch changed 1 of 54 values (section 7, item 5). | A wrong default silently changes behaviour. Unlisted keys keep whatever the OS or the user decides. |
| Power and sleep **skipped** | nix-darwin sets one value for battery and AC; the Mac has different ones (1 minute on battery, never on AC). |
| Screen saver and lock password, menu-bar icon visibility, highlight colour, Control Center skipped | Per-host or fragile or cosmetic. |
| Touch ID for `sudo` on (`sudo_local`, `touchIdAuth` and `reattach`) | nix-darwin owns `/etc/pam.d/sudo_local`; never write it by hand. |
| Firewall stays off | User's choice. |
| FileVault stays on | Not managed by Nix; no interaction. |
| SIP stays on | The user may disable it later. Until then, yabai window opacity and the `ctrl+shift+N` "move window to space" bindings do nothing. They were left in place. |
| SSH key `~/.ssh/id_ed25519` removed | Stale, GitHub rejected it, every remote is HTTPS through `gh`. Set one up per Mac if ever needed. |
| `nix-darwin` replaces Apple's `/etc/zshrc`, so what it dropped was put back in `modules/darwin/default.nix` | Delete/Home/End/Up/Down bindings (from terminfo), `disable log`, `COMBINING_CHARS`, the Cryptex bin dir. `compinit` is not run globally because `zshrc` runs it once. `path_helper` is deliberately not restored (it would put `/usr/bin` before Nix). |

### 4.8 Cleanup policy

| Decision | Why |
|---|---|
| Everything removed went to `~/.Trash/clean-slate-2026-12-01/` rather than being deleted (credentials included) | Reversible. The user empties it. |
| Sudo-only cleanup was handed to the user as commands | The agent cannot enter a password. |
| Public repos with scratch changes were pushed only to a side branch `backup/radiobread-2026-12-01`, built with git plumbing so working trees and branches were untouched, never force-pushed | Pushing `main` of a public repo would publish work; deploy hooks may trigger. |

## 5. What was done, stage by stage

### 5.1 Clean slate (16:03 to 16:20)

- **opencode:** the Homebrew formula and the `anomalyco/tap` tap, `~/.config/opencode` (which held a
  plaintext `antigravity-accounts.json`), `~/.local/share/opencode`, `~/.local/share/oh-my-opencode`,
  `~/.omo`, and every mention in README, `.gitignore`, `install.sh` and `.env`'s comment.
- **Dead-tool leftovers:** `~/.openclaw` (had credentials), `~/.pi`, `~/.hermes`, `~/.omi`,
  `~/.paxel`, `~/.codeverse`, `~/.marscode`, `~/.ai_completion`, `~/ai_completion`,
  `~/.local/share/sketchybar_lua`, `~/Library/Application Support/Omi`, `~/.config/kitty`, two stray
  `.claude` folders under `~/.config`, three dangling `~/.cursor/skills-cursor` links.
- **Second list from the user:** Sanity (`~/.config/sanity`, the `sanity-best-practices` and
  `sanity-migration` skills and their links, MCP entries in Cursor, Zed and Claude Code), membench,
  mem0, cognee (`~/.membench`, `~/.mem0`, `~/.cognee`), `~/.emacs.d` (empty; Emacs is not installed and
  macOS does not ship it), `~/Documents/marshmallow/.omo`, Omi's four `~/Library` leftovers.
- **Sudo block run by the user:** removed `/etc/static`, `/etc/zshenv`, `/etc/bash.bashrc`, the three
  `*.before-nix-darwin` files, the nix-darwin ssh drop-in, the `run` line in `/etc/synthetic.conf`,
  `/usr/local/aws-cli` and its symlinks, and forgot the pkg receipt. A reboot later cleared the `/run`
  symlink.
- **Corrections to the first audit, noted for honesty:** `Python.framework` was already gone; a regular
  Nix install (not only nix-darwin) had left `/etc/bash.bashrc`.
- **Found along the way:** the `brew()` wrapper's Brewfile auto-dump had been failing silently because
  `brew bundle dump` tries to list VS Code extensions and the `~/.local/bin/cursor` shim cannot find an
  IDE. Fixed with `--no-vscode` (later made moot when the Brewfile was retired).

### 5.2 Repo structure and secrets (16:20 to 16:55)

- The user shared a screenshot of another user's dotfiles. The proposal to move to `~/dotfiles` was
  rejected in favour of keeping `~/.config` (decision 4.1).
- Allowlist `.gitignore`, an `install.sh` manifest of every link that points outside `~/.config`,
  `--check` mode, and conflict policy: never overwrite a differing live file silently.
- Drift fixed: live `CLAUDE.md`, shared `AGENTS.md` and `~/.cursor/mcp.json` adopted into the repo and
  linked; Codex's `AGENTS.md` now links the same file; the stale `codex/AGENTS.md` removed; six
  unlinked agent skills linked.
- Codex config and Zed settings brought into the repo (Codex via the clean filter, Zed via the `.env`
  launcher). Scan of everything tracked found no secret patterns.
- One mistake: a `git add` failed on a removed path and the first commit contained only a deletion; it
  was amended before any push.
- The pending changes were committed first as five commits (`c6fcc0c`, `1ea6a4a`, `48f55c4`, `8fb8aea`,
  `58a7659`): the kitty, neofetch, openspec and opencode removals, the Brewfile trim, shell configs, AI and
  notion configs, and a docs refresh. Nothing was pushed until later.

### 5.3 Inventory and cleanup round 2 (16:55 to 17:28)

- `docs/inventory.md`: every formula, cask, uv/npm tool, non-Homebrew installer and app, with usage
  evidence from shell history (atuin, which only goes back to May 2026) and apps' last-opened dates.
- User's decisions: apps not in Homebrew can stay as they are; seven browsers were too many (three were
  removed by the user); drop redundant Brewfile entries; drop heavy unused installs; Ghostty config is
  for cmux so it stays.
- **Removed:** `openai-whisper`, `summarize`, `tesseract`, `lua`, `libass`, `zlib` and the orphans
  Homebrew then autoremoved (`llvm@22`, `pytorch`, `deno`, `yt-dlp`, `python@3.15`, `icu4c@78`);
  redundant library entries (`harfbuzz`, `pango`, `librsvg`, `poppler`, `webp`, `libgit2`,
  `openssl@3`, `xz` are dependencies anyway); Raycast (cask, login item, settings,
  `~/.config/raycast`); leftover data of Arc, Zen, Brave and Comet (browsers remaining: Chrome, Dia,
  Helium, Safari); `~/.ollama`; the SSH key; dead `sudo yabai --load-sa` lines and the Arc rule in
  `yabairc`.
- **Added:** `mas`, and the eight App Store apps recorded by id (Civilization VII, Developer, Keynote,
  Numbers, Pages, Telegram, uBlock Origin Lite, WhatsApp).
- Idle but left alone: tectonic, graphviz and hugo (not heavy; flagged as open questions); `wacli` (holds a login).
- Google updater agents left alone (they keep Chrome patched).
- Decisions on system basics recorded in the README roadmap.

### 5.4 Pushing work that existed only on this Mac (17:20 or so)

| Repo | Result |
|---|---|
| `~/.config`, `~/.agents` | Pushed normally. The new REA skill in `~/.agents` is third-party; its licence was not checked. |
| Aoura (36 unpushed commits), pathfinder, photobot | Private; pushed to a side branch `backup/radiobread-2026-12-01`. |
| marshmallow, agentic-framework, autolink | Public; backed up on a side branch. For marshmallow the `biome` folder and all videos and zips were excluded (55 files). Verified on GitHub. |
| promptscraper | **Held.** A hardcoded Groq key is in an uncommitted `main.py` and the repo is public. The key was never pushed. Still open (section 10). |
| `notmehul.github.io` | Skipped by choice and also archived on GitHub (read-only). Its 26 uncommitted files exist only on this Mac. |
| `id_scraper` | The GitHub repo no longer resolves. |
| `api-test` (634 uncommitted changes), `video`, `brane-games`, `card_scraper`, `memory-bench` (839 MB) | No remote; left alone by instruction. These exist only on this Mac. |
| `relationship-saver` | Only `.DS_Store` changed. |

### 5.5 Post-reboot verification and housekeeping (17:28 to 17:50)

The user rebooted. Everything checked survived: macOS 27.2.1, no `/nix`, `/run` symlink or nix users,
FileVault and SIP on, firewall off, yabai/skhd/sketchybar/borders running, a fresh login shell in about
0.65 s with no errors, 23 tools resolving, three `.env` keys loading (presence only, never printed), all
12 links resolving, git clean and identical to `origin/macos`, Codex config valid TOML, all skills
resolving, `brew doctor` clean, eight App Store apps present, Trash safety box intact, no crash
reports. Findings and what was done about them:

- **skhd failed once at boot** (`secure keyboard entry is enabled by 'finder'`), launchd restarted it.
  Left alone.
- **`colorbars`** (the shell greeting) lived in `~/colorbars`, outside the repo. Now `zsh/colorbars`.
- **yabai and skhd plists** had a stale PATH naming deleted toolchains. Rewritten to `~/.local/bin`,
  Homebrew and system directories and reloaded. The old plists are in the Trash box.
- **`--no-vscode`** added to the brew wrapper and `maintenance.sh`.
- **All 27 outdated Homebrew packages upgraded** (node 26.14, ffmpeg 9.1, ripgrep 16, codex 0.172, ...);
  `brew doctor` clean; a real ffmpeg encode worked. About 450 MB freed.
- **Not verified, by the user's answer:** skhd works (user confirmed); yabai opacity does not work
  (SIP is on; will be disabled over time); keys will be rotated after all of this; MCP servers left as
  they are.

### 5.6 The nix-darwin plan (17:51)

Research (web) and matching to the machine produced the plan in `docs/nix.md`. Key findings:

- nix-darwin has no installer of its own; the README recommends Lix.
- Do not use Determinate Nix with nix-darwin.
- Channel: the three-way unstable alignment (decision 4.3).
- macOS 27: no nix-darwin-specific problems found (evidence was mostly issue threads, not official).
- `cleanup = "zap"` can delete `mas` apps; use `check`.
- `mkOutOfStoreSymlink` with an absolute path.
- Risks specific to this Mac and the mitigation chosen for each:

| Risk on this Mac | Mitigation |
|---|---|
| Stock `/etc/zshrc`, `zprofile`, `bashrc` make the first switch abort | Backed up in Phase 0; rename to `*.before-nix-darwin` and re-run |
| `zshrc` runs `compinit` once on purpose | `programs.zsh.enableGlobalCompInit = false` |
| Homebrew first on PATH via `brew shellenv` | Kept; safe until tools move |
| The `brew()` wrapper and `maintenance.sh` re-dump the Brewfile | Removed at cutover so Nix is the only list |
| Taps unknown to nix would be untapped | All six declared (git-URL ones included) |
| Hand-made WM plists; `services.yabai` would start a second copy | Resolved in generation 7: `launchd.user.agents` with the old labels, so the switch unloads the old job and loads the new one (section 9.1 item 1) |
| Home Manager refuses to overwrite existing files | `backupFileExtension = "pre-nix"`; `programs.zsh/git` off |
| No `sudo_local` | Declared (`touchIdAuth`, `reattach`), never hand-written |
| Dock and other keys not captured | Audit first; declare only checked keys |
| `.env` secrets | Untracked; never in Nix |

### 5.7 Executing the phases

| Phase | What | Result |
|---|---|---|
| 0 | Safety net | Git tag `pre-nix`; APFS local snapshot `2026-12-01-181030` (purgeable, so short-term only); `~/.config/.install-backups/pre-nix-20261201-181025/` (untracked, ignored) holding the stock `/etc` shell files, 16 `defaults` exports, a Brewfile snapshot and the launchd job list. |
| 1 | Install Lix | User ran the installer (it asks first). Created the encrypted `Nix Store` volume on `disk3` (FileVault-compatible), build users UID 351 to 382, Time Machine exclusions. Lix 2.95.2, flakes enabled. |
| 2 | Skeleton flake | `nix/flake.nix`, `hosts/radiobread.nix`, `modules/darwin/{default,nix}.nix`, `modules/home/default.nix`. Built with `darwin-rebuild build` (no switch). Commit `6c1ffaf`. |
| 3 | First switch | **Generation 1.** The Lix installer had edited four `/etc` files nix-darwin wants to own, so `/etc/{nix/nix.conf,bashrc,zshrc,zshenv}` and `/etc/zprofile` were renamed `*.before-nix-darwin` first. `sudo` has no Nix on its PATH, so the first switch used `/nix/var/nix/profiles/default/bin/nix --extra-experimental-features 'nix-command flakes' run nix-darwin/master#darwin-rebuild -- switch ...`. Verified: PATH order, keys, `compinit` once, services still running, `sudo_local` with Touch ID and `pam_reattach`. |
| 4 | Homebrew declared | **Generation 2.** 6 taps, 40 formulae, 10 casks, 8 App Store apps, 6 uv/npm entries via `extraConfig`. Dry-run proved the cleanup check exited 0. The libtiff/webp dependency cycle (stale keg tabs) was fixed first. `Brewfile` retired. Commit `4ab6c53`. |
| 5 | Home Manager links | **Generation 3.** 12 links (13 after `.zshenv` was added later), the codex git filter, the agent-skill links. `install.sh --unlink` removed the old direct links first so Home Manager would not rename them to `.pre-nix`. `install.sh` retired. Commits `8871ef2`, `36d14da`. |
| 6 | macOS defaults | **Generation 4.** `defaults.nix`. After the switch, 53 of 54 values were identical to the pre-switch snapshot; the one difference was the Finder-specific `AppleShowAllExtensions` key, which is now 1 and matches the global setting. Stage Manager off and the Fn key were added (`63c002c`) at the user's request. Commits `a3dfc7e`, `63c002c`. |
| 7 | CLI tools to Nix | Generations 5 and 6, see 5.8. |
| 8 | Second Mac | `bootstrap.sh`, `docs/new-mac.md`, host auto-discovery (5.8). Written and dry-run only. |

### 5.8 Finishing the port (18:48 to 19:15)

The user asked to finish moving CLI tools, clean the non-package parts of `zshrc`, make what stays on
Homebrew reproducible, and make sure a new Mac is recreated from the repo.

**Why two switches.** `cleanup = "check"` aborts if Homebrew has anything undeclared. Removing a
formula from `homebrew.nix` while it is still installed would abort. So: **switch A** added the Nix
packages and kept `homebrew.nix` unchanged; then the Homebrew copies were uninstalled by hand;
then **switch B** trimmed `homebrew.nix` and added `nix-homebrew`. A single switch with
`cleanup = "uninstall"` was rejected because a failed switch would have left tools missing.

**Switch A (generation 5, commit `ed5fc24`)**
- `modules/home/packages.nix` with 38 packages.
- `zsh/zshrc` rewritten: sections in order (secrets, PATH and environment, aliases, prompt,
  completions, plugins, tool hooks, zoxide last). `typeset -U path` de-duplicates PATH. Plugins are
  found by walking `XDG_DATA_DIRS`, so no `/opt/homebrew` path remains. `ENABLE_LSP_TOOL` is now
  `export`ed (it was a plain shell variable, so Claude Code never saw it). `libpq` PATH line dropped.
- `zsh/zprofile` reduced to Homebrew's `shellenv` (guarded). New `zsh/zshenv` loads rustup's cargo
  environment if present. `bash/bash_profile` cargo line guarded. `.zshenv` added to the Home
  Manager links.
- `bootstrap.sh` and the auto-discovering flake.

**Between switches:** uninstalled 31 Homebrew formulae (everything moved except `fzf`) and then their
orphaned dependencies (`brew autoremove`), the four uv tools, the npm globals (pnpm, typescript), moved `~/.bun/bin/{bun,bunx}` and `~/.zshenv.pre-nix`
into the Trash box. `fzf` could not be removed (`memo` depends on it) and stays on Homebrew too.
After this, Homebrew held 16 formulae.

**Switch B (generation 6, commit `482dd35`)**
- `homebrew.nix` trimmed to `loc`, the four WM formulae, `memo`, `wacli`, `supabase`, 10 casks, 8
  App Store apps.
- `nix-homebrew` input and module added.
- Before the switch the generated Brewfile was checked: the cleanup check exits 0 against it and
  `brew bundle check` is satisfied (once nix-darwin's `mas` is on PATH, which its activation script
  provides).

**After switch B**
- `git/config` hard-coded `!/opt/homebrew/bin/gh auth git-credential`; with Homebrew's `gh` gone
  `git push` failed. Changed to `!gh auth git-credential` (commit `93a4575`).
- Verified in a clean environment: every moved tool resolves to `/etc/profiles/per-user/radiohead/bin`,
  `fzf` to Homebrew, both zsh plugins load, the starship prompt is set. `brew bundle check` passes,
  the four WM services are running.
- Docs updated; the `nix flake update` instructions corrected (commit `48de8a3`).

### 5.9 Declaring the window-manager services (19:15 to 19:35)

Triggered by the question "why are yabai and skhd not reproducible?". The honest answer: configs and
binaries were, but the four launchd plists (`com.asmvik.yabai`, `com.koekeishiya.skhd`,
`homebrew.mxcl.borders`, `sh.brew.sketchybar`) and the macOS permissions were not.

**Design (commit `8fcc055`).** `nix/modules/darwin/services.nix` declares the four jobs with
`launchd.user.agents`, using the **same labels** as the old plists. nix-darwin's activation then
unloads the old job, replaces the file and loads the new one, so there is no second copy. Binaries stay
on Homebrew. `services.yabai` / `services.skhd` were not used (they would run nixpkgs builds).

**Ordering problem and the wrapper.** nix-darwin's `userLaunchd` activation runs *before* `homebrew`
activation, so on a fresh Mac the jobs load before the binaries exist. Each job therefore runs
`/bin/sh -c 'until [ -x BIN ]; do /bin/sleep 2; done; exec BIN'`; `exec` keeps the PID, so launchd and
macOS see the real binary.

- `/bin/wait4path` was tried first and **rejected after a throwaway-job test**: it waits for mounts and
  did not notice a file appearing within 3 seconds. The polling loop was tested the same way
  (waiting, then exec'd, then booted out).
- The generated plists were diffed against the old ones: identical except `ProgramArguments`, and the
  borders and sketchybar log paths (now `/tmp/<name>_<user>.{out,err}.log`, like yabai and skhd).
- A heredoc test file came out empty because `cat` is aliased to `bat` in the agent shell; the file was
  written with Python instead. (Same lesson as in 9.3.)

**Result.** The user ran `sudo darwin-rebuild switch --flake ~/.config/nix#radiobread` (**generation 7**,
19:30). Verified afterwards: the four processes run once each (all started at 19:30:33), all four
labels are loaded in `launchctl list`, `~/Library/LaunchAgents` holds the four declared plists plus the
Google updater files, the borders and sketchybar logs are empty, and skhd's error log is the old
17:27 Finder race message. The user reported that it "ran properly"; no Accessibility re-grant was needed (the `exec`'d process
is still the real binary). Hotkeys were not separately re-tested by the agent.

**Login items review.** After the switch, System Settings > General > Login Items showed ten rows
named `sh`. macOS names a background item after its executable, so any job started through `/bin/sh`
shows as `sh`. They are:

| Rows | What they are | Verdict |
|---|---|---|
| 4 | The WM jobs above (wrapper) | Kept. User chose to keep the wrapper over running binaries directly, which would give readable names but needs a post-Homebrew start step and is untested on a fresh Mac. |
| `org.nixos.nix-daemon` | Nix daemon | Needed. |
| `org.nixos.darwin-store` | Unlocks and mounts the encrypted `/nix` volume at boot (FileVault: Yes, mounted) | Needed; without it `/nix` is missing after a reboot. |
| `org.nixos.activate-system` | Re-activates the current system at boot | Needed (runs once, then exits). |
| `org.nixos.nix-gc`, `org.nixos.nix-optimise` | Weekly GC (Sun 03:15, older than 30 days) and store dedupe (Sun 04:15), declared in `nix.nix` | Intended; "Not running" is normal between runs. |
| `systems.lix.nix-installer.nix-hook` | Runs `lix-installer repair` after macOS updates | Needed. |

Nothing was removed. The user asked that the rows **not be collapsed** and that unused ones not flood
the list; all ten are in use. Rows that look idle ("Not running in background") are scheduled or
run-once jobs. App login items (Grok Build, Notion (already off), Shortcuts, Wispr Flow, NothingBar,
Passwords and so on) were not changed.

## 6. Final architecture

### 6.1 Repo layout (what is tracked)

```
~/.config                      the repo (branch macos); allowlist .gitignore
  bootstrap.sh                 fresh-Mac script
  maintenance.sh               cache cleanup (brew cleanup, linkage check, ...)
  README.md  packages.md  docs/
  nix/
    flake.nix  flake.lock      inputs: nixpkgs, nix-darwin, home-manager, nix-homebrew
    hosts/radiobread.nix       { user; system; module }  (file name = LocalHostName)
    modules/darwin/default.nix   primaryUser, stateVersion, zsh compensation, Touch ID sudo, HM wiring
    modules/darwin/nix.nix       Nix settings, GC, optimise
    modules/darwin/homebrew.nix  nix-homebrew + taps/brews/casks/masApps
    modules/darwin/defaults.nix  system.defaults
    modules/home/default.nix     imports, stateVersion
    modules/home/files.nix       13 links, codex git filter, agent-skill links
    modules/home/packages.nix    38 CLI packages
  zsh/ bash/ git/ claude/ codex/ cursor/ zed/ muse/ gh/config.yml
  yabai/ skhd/ sketchybar/ ghostty/ cmux/ atuin/ htop/ notion/ uv/ starship.toml
```

### 6.2 How things flow

- **Edit a dotfile:** edit the file in `~/.config` (or through its link). Takes effect immediately.
- **Change packages, defaults or links:** edit under `nix/`, `git add` if the file is new (flakes ignore
  untracked files), then `sudo darwin-rebuild switch --flake ~/.config/nix#radiobread`.
- **Files that live outside `~/.config`** (13): `~/.zshrc`, `~/.zshenv`, `~/.zprofile`, `~/.bash_profile`,
  `~/.gitconfig`, `~/.claude/{AGENTS,CLAUDE}.md`, `~/.claude/settings.json`, `~/.codex/AGENTS.md`
  (same shared file), `~/.codex/config.toml`, Cursor's `User/{settings,keybindings}.json`,
  `~/.cursor/mcp.json`. Each is a symlink through the Nix store's `home-manager-files` to the repo file.
- **Shell startup:** `/etc/zshenv` (nix-darwin) sets PATH (`~/.nix-profile`, `/etc/profiles/per-user/$USER`,
  `/run/current-system/sw`, ...), `XDG_DATA_DIRS` and fpath. `~/.zshenv` adds cargo. `~/.zprofile`
  runs `brew shellenv` (Homebrew first on PATH, then Nix). `~/.zshrc` runs interactive setup.

### 6.3 The 38 Nix packages

`atuin bat eza fzf ripgrep starship zoxide zsh-autosuggestions zsh-completions
zsh-fast-syntax-highlighting duf gotop htop p7zip ranger rclone wget bun cmake gh hugo netlify-cli
nodejs_26 pnpm postgresql_17 railway typescript uv git-filter-repo pyright huggingface-hub jupyterlab
ffmpeg graphviz tectonic duti mas switchaudio-osx`

### 6.4 What stays in Homebrew

- **Taps (6):** antoniorodr/memo, asmvik/formulae, bestk1ngarthur/nothingbar,
  felixkratz/formulae, openclaw/tap, supabase/tap.
- **Formulae:** `loc`, `skhd`, `yabai`, `borders`, `sketchybar` (HEAD), `memo`, `wacli`, `supabase`
  (plus dependencies, including `fzf`).
- **Casks (10):** nothingbar, codex, finetune, ngrok, notion-cli, sf-symbols, and four Nerd Fonts
  (CaskaydiaCove, CommitMono, GeistMono, Hack).
- **App Store (8):** see 5.3.

### 6.5 Version pins at the end of the session

nix-darwin `master` at `1722c66` (system string `27.05.1722c66`), nixpkgs-unstable `7687e73`,
home-manager `84b10ba`, nix-homebrew `b279e78` (Homebrew 7.0.15), Lix 2.95.2, macOS 27.2.1. The exact
revisions are in `nix/flake.lock`.

## 7. Verification record

What was actually checked, so a future reader knows how much to trust each claim.

1. **After the reboot (17:28):** see 5.5.
2. **After generation 1:** PATH order, Delete/Home/End/Up, `compinit` once, services running,
   `sudo_local` content. The user was asked to confirm Touch ID at a real prompt (not verifiable from the
   agent shell).
3. **After generation 2:** the generated Brewfile matched the old Brewfile except comments; cleanup
   check exit 0.
4. **After generation 3:** all links resolve to the repo files; filter registered; no `.pre-nix`
   leftovers; no dangling skill links.
5. **After generation 4:** 53 of 54 `defaults` values identical; Dock restarted; services running.
6. **After generation 5:** `~/.zshenv` is a managed link; Nix versions on PATH in a clean login shell.
7. **Before and after generation 6:** `brew cleanup` first cleared Homebrew leftovers (empty directories and
   broken links from the removed `postgresql@17`); then `brew bundle check` exit 0; generated Brewfile
   cleanup exit 0;
   WM services running; clean-environment shell shows every tool, both plugins, prompt set.
8. **After generation 7:** four WM processes running once each, four labels loaded, plists differ from
   the old ones only in `ProgramArguments` and two log paths, logs clean; see 5.9. The wrapper
   mechanism was tested on a throwaway launchd job first.
9. **Not verified:** a fresh-Mac `bootstrap.sh`; the WM services starting on a fresh Mac (binary
   appearing after the jobs load); `nix-homebrew` on a fresh Mac; Touch ID prompt;
   Zed's Context7 server inside Zed's UI; MCP servers connecting inside Cursor and Zed; skhd hotkeys
   (user confirmed they work); yabai opacity and space-move bindings (need SIP off); whether the
   Nix `ffmpeg` matches Homebrew's codecs.

## 8. What we did not do, and why

| Not done | Why |
|---|---|
| Move the repo to `~/dotfiles` | Rejected by the user; see 4.1. |
| Determinate Nix | Daemon fights nix-darwin. |
| Stable (26.05) channel | Out of support at the end of December 2026. |
| `cleanup = "zap"` or `"uninstall"` | Can remove App Store apps or silently remove hand-installed things. |
| `programs.zsh` / `programs.git` in Home Manager | Would generate files this repo owns. |
| `mac-app-util` | Broke on macOS 27. |
| nix-darwin's `services.yabai` / `services.skhd` modules | They install nixpkgs binaries and would start a second copy beside the Homebrew ones. (Declaring the launchd jobs themselves was first skipped, then done in generation 7: see 9.1 item 1.) |
| Power and sleep, screen saver, lock password, menu-bar icons, highlight colour, Control Center, timezone, key mappings, Dock pinned apps, `spans-displays`, `NSUserKeyEquivalents`, default-app handlers (`duti`), hostname | Not deliberately set, per-host, fragile, or no safe declarative form. Their live values stay whatever the OS or user sets. |
| `rustup` in Nix | Earlier suggested, then reversed: it was already installed through its own installer, which owns `~/.cargo` and `~/.rustup` and edits shell startup; mixing would give two toolchain managers. `zsh/zshenv` sources `~/.cargo/env` if present. |
| `claude`, `cursor-agent`, `grok` in Nix | Self-updating; would be frozen and stale. |
| Install apps not in Homebrew through Homebrew casks | User decision: leave them as they are. |
| `ffmpeg-full` | Heavy closure. |
| Rotate leaked keys | User will do it after the work (Context7, Sanity, Groq). |
| Remove the Google updater agents | They keep Chrome patched; Chrome is installed. |
| Fix skhd's boot race with Finder | launchd restarts it each time (KeepAlive on crash is kept in the declared job). |
| Python.framework removal | Already gone. |
| Remove `~/Dev/memory-bench` source | The user only named data directories. |
| `sudo mas upgrade` (Telegram, WhatsApp, uBlock) | Needs a password; user runs it. |
| Empty the Trash safety box | Credentials inside; the user does it when sure. |
| Disable SIP | The user will, later. |
| sops-nix / agenix | Three keys do not justify it yet. |

## 9. Risks, gotchas and lessons

### 9.1 Known gaps and risks

1. **Window-manager services (was a gap, fixed in generation 7).** The four launchd plists
   (`com.asmvik.yabai`, `com.koekeishiya.skhd`, `homebrew.mxcl.borders`, `sh.brew.sketchybar`) were
   hand-made, so they were not in the repo and a new Mac would not have started the tools. They are
   now declared in `nix/modules/darwin/services.nix` (`launchd.user.agents`) with the same labels, so
   the switch unloads the old job and loads the new one. Binaries stay on Homebrew. Each job runs
   `sh -c 'until [ -x BIN ]; do sleep 2; done; exec BIN'` because nix-darwin loads user agents
   *before* Homebrew installs the binary on a fresh Mac. (`/bin/wait4path` was tried first and
   rejected after a test: it waits for mounts and did not notice a file appearing.) Borders and
   sketchybar logs moved from `/opt/homebrew/var/log/...` to `/tmp/<name>_<user>.{out,err}.log`, like
   yabai and skhd. Still manual and impossible to declare: Accessibility / Screen Recording grants
   (macOS TCC). Do not use `brew services` or `yabai --install-service` for these four. Not tested on
   a fresh Mac.
2. **`bootstrap.sh` has been dry-run only.** The first real fresh-Mac run is the true test, including
   `nix-homebrew` installing Homebrew from nothing (this Mac used `autoMigrate`).
3. **App login items** (NothingBar, BetterDisplay) are not declared. The ten `sh` rows in Login Items are expected (see 5.9).
4. **Homebrew is pinned** to nix-homebrew's version (7.0.15); the Mac had 7.0.18.
5. **Node** moved from 26.14 to nixpkgs 26.13.1; **`ffmpeg`** is the plain build.
6. **Postgres data** still lives in `/opt/homebrew/var/postgresql@17`, owned by Homebrew's tree. The
   Nix server was not started against it.
7. **A declared `defaults` key is reverted at the next switch** if changed in System Settings. Change
   it in `defaults.nix`.
8. **Drift aborts the switch.** Any formula or cask installed in Homebrew but not declared in
   `homebrew.nix` (for example a hand `brew install`) makes the switch fail with nothing removed.
   Declare it or uninstall it. (Removing an App Store app from `masApps` does **not** uninstall it.)
9. **Cursor (or any app) may replace a symlinked file with a real one on save.** A leftover `*.pre-nix`
   then blocks the next switch. Copy the live file into the repo, delete the backup, switch again.
10. **A macOS update can overwrite `/etc/zshrc` and friends.** Rename them to `.before-nix-darwin`
    and switch again.
11. **Files tracked by git are copied into the Nix store.** Never track anything with a secret.
12. **Local-only data** exists on this Mac only (repos with no remote, `notmehul.github.io`'s 26 files,
    the Trash box). A Mac loss loses them.
13. **The `pre-nix` APFS snapshot is purgeable.** It is not a backup.

### 9.2 Things that went wrong, and the fixes

| What | Fix |
|---|---|
| First audit said `Python.framework` was still present | It was not; corrected after checking. |
| First commit of the allowlist work contained only a deletion | Amended before pushing. |
| `sudo: nix: command not found` on the first switch | `sudo` PATH lacks Nix; use the full path `/nix/var/nix/profiles/default/bin/nix`. |
| The `mv` "No such file" errors seen by the user | The renames had already happened. |
| Lix installer edited `/etc/{nix/nix.conf,bashrc,zshrc,zshenv}` | Renamed them to `.before-nix-darwin` before the switch. |
| nix-darwin's `/etc/zshrc` replaced Apple's | Missing keys, `disable log`, `COMBINING_CHARS`, Cryptex PATH compensated in `modules/darwin/default.nix`. |
| `brew bundle dump` reported a libtiff/webp cycle | `brew update`, `brew uninstall --ignore-dependencies --force libtiff webp`, `brew install --as-dependency libtiff webp`. |
| Stale `.cellar/vips` temp directory | `brew cleanup`. |
| `install.sh --unlink` initially removed Home Manager links too and then kept going | Restricted to links that point directly into the repo; exits after the manifest loop. |
| Plugin test in a clean env failed before the switch | nix-darwin's `/etc/zshenv` overwrites `XDG_DATA_DIRS` and the per-user profile did not exist yet. Verified against the built profile instead. |
| `brew uninstall` refused: `fzf` required by `memo` | `fzf` stays in Homebrew. |
| `git push` failed after Homebrew's `gh` was removed | Credential helper path in `git/config` made PATH-relative. |
| User ran `nix flake update nix-homebrew` from a Rust project | `nix flake update` looks for `flake.nix` in the current directory. The docs now say `cd ~/.config/nix` first (or `--flake ~/.config/nix`). The docs had omitted this. |
| The agent said `brew update` refreshes taps | Not verified, not the supported path with `nix-homebrew`. Docs corrected. |
| Counts in chat messages were wrong | "36 packages" is 38; "28 formulae uninstalled" is 31. The files and this document have the right numbers. |
| Agent shell reported `command not found: bat`/`eza` | The agent's shell inherits `__NIX_DARWIN_SET_ENVIRONMENT_DONE`, so `/etc/zshenv` skips setting PATH, and `~/.zshrc` aliases `ls=eza`, `cat=bat`. In a clean environment (`env -i ...`) everything resolves. **Open a new terminal window after a switch that changes PATH**; old shells keep the old PATH. |

### 9.3 Lessons worth keeping

- Read live state before declaring it. Every `defaults` value was read first, and the switch was a no-op
  for 53 of 54 keys.
- Anything that can abort a switch (drift, existing `.pre-nix`, `/etc` files) should be fixable by
  rename, not delete.
- Do one risky thing per switch, and verify between switches.
- Keep secrets out of tracked files rather than trusting a flake to hide them.
- An allowlist is cheaper than a blocklist for a directory that other programs write into.
- A tool another tool depends on (`fzf` for `memo`) cannot be moved cleanly; check `brew uses --installed`.

## 10. Open items (all on the user)

1. **Rotate keys:** Context7 (appeared in tool output twice), Sanity token (tool removed), and the Groq
   key hard-coded in `promptscraper/main.py` (move it to an environment variable first; the repo is
   public and the uncommitted file was never pushed). Disconnect the `claude.ai Sanity` connector in
   claude.ai settings.
2. **Run `sudo mas upgrade`** for Telegram, WhatsApp and uBlock Origin Lite.
3. **Empty `~/.Trash/clean-slate-2026-12-01`** when sure. It holds credentials (`keys.env`, accounts
   files, `~/.openclaw`), old plists, `~/colorbars`, `~/.bun/bin/{bun,bunx}` and `.zshenv.pre-nix`.
4. **Local-only work:** decide what to do with repos that have no remote and with the archived
   `notmehul.github.io`.
5. ~~Decide on the services~~ Done: declared in `services.nix` (generation 7).
6. **Run `bootstrap.sh` on the second Mac** and fix whatever it exposes; update `docs/new-mac.md`.
7. **Disable SIP** whenever wanted (yabai window opacity and move-to-space bindings need it).
8. **Later:** move nixpkgs, nix-darwin and Home Manager to 26.11 together once nix-darwin has
   `nix-darwin-26.11`.
9. Delete the `*.before-nix-darwin` files in `/etc` once comfortable (they are harmless).

## 11. Operating manual

| Task | How |
|---|---|
| Rebuild | `sudo darwin-rebuild switch --flake ~/.config/nix#radiobread` (`git add` new files first) |
| Add a CLI tool | add it to `nix/modules/home/packages.nix`, switch |
| Add a cask, font, App Store app, or tap formula | add it to `nix/modules/darwin/homebrew.nix`, switch |
| Remove a Homebrew formula you moved to Nix | switch A: add to Nix; `brew uninstall` the copy (check `brew uses --installed`); switch B: remove from `homebrew.nix` |
| Change a macOS setting | edit `nix/modules/darwin/defaults.nix`, switch |
| Add a config the repo should track | add `!/<app>/` to `.gitignore`, `git add`; if the app reads it from outside `~/.config`, add a link in `modules/home/files.nix` |
| Change or restart a WM service | edit `nix/modules/darwin/services.nix`, switch (never `brew services` or `yabai --install-service` for yabai, skhd, borders, sketchybar). Quick manual restart: `launchctl kickstart -k gui/$(id -u)/com.asmvik.yabai` (labels: `com.koekeishiya.skhd`, `homebrew.mxcl.borders`, `sh.brew.sketchybar`) |
| Add a Mac | `bootstrap.sh`, or add `nix/hosts/<LocalHostName>.nix` by hand |
| Update everything | `cd ~/.config/nix && nix flake update`, switch (updates nixpkgs, nix-darwin, Home Manager, nix-homebrew together) |
| Update just Homebrew | `cd ~/.config/nix && nix flake update nix-homebrew`, switch (moves only if upstream bumped its pin) |
| Roll back | `sudo darwin-rebuild --rollback`, or `switch --switch-generation N` |
| Remove Nix entirely | `sudo nix run nix-darwin#darwin-uninstaller`, then `/nix/nix-installer uninstall`; the `pre-nix` tag and the `.install-backups` folder restore the rest |
| Reclaim disk | `./maintenance.sh` (`--deep` for more) |
| Secrets | `~/.config/.env`, never tracked |

Recovery sources if something is lost: git history (the old `Brewfile`, `install.sh`, the old
flake), tag `pre-nix`, `~/.config/.install-backups/pre-nix-20261201-181025/`, the Trash safety box.

## 12. Commit trail (all on `origin/macos`)

Clean-slate and structure: `c6fcc0c` remove opencode/kitty/neofetch/openspec; `1ea6a4a` Brewfile trim;
`48f55c4` shell configs; `8fb8aea` AI configs; `58a7659` docs refresh; `ee05f76` allowlist and install.sh;
`32cb21c` Codex and Zed linked in; `eda1751` inventory; `299bb60` cleanup round 2 and `mas`;
`ef1b646` drop Arc/Raycast mentions; `1831e5f` colorbars and `--no-vscode`.

Nix: `6c1ffaf` skeleton; `3016119` phases 1 to 3 notes; `4ab6c53` Homebrew; `8871ef2` Home Manager links;
`36d14da` `install.sh` retired; `a3dfc7e` defaults; `63c002c` Stage Manager and Fn; `ed5fc24` switch A
(CLI tools, zsh cleanup, bootstrap, host discovery); `482dd35` switch B (trim Homebrew,
`nix-homebrew`); `93a4575` gh credential helper; `48de8a3` docs fixes. Tag: `pre-nix`.

`54a1bcd` this document; `8fcc055` WM launchd services (generation 7), docs and `bootstrap.sh` notes.

System generations: 1 (18:26), 2 (18:32), 3 (18:35), 4 (18:42), 5 (18:57), 6 (19:06), 7 (19:30).
