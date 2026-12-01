# Inventory — everything installed, grouped by purpose

Snapshot of 2026-12-01, for deciding what to keep before the move to nix-darwin.
Mark your decision in the **Keep?** column (`y` / `n` / `?`), then we turn the `y`s into the flake.

**Signal column — evidence, not a verdict:**

| Signal | Meaning |
| --- | --- |
| `core` | configured in this repo, or part of the daily setup |
| `used` | appears in shell history (atuin, since 2026-05-20, 2,750 commands). Number = times run. |
| `via-alias` | invoked through an alias or shell integration, so history can't see it |
| `dep-only` | another installed package already pulls it in. It's redundant in the Brewfile. |
| `idle` | no evidence of use. This is **not** proof, because tools run by other tools or by agents never reach shell history. |

Apps use the Spotlight "last opened" date instead.

---

## 1. Homebrew formulae (53 explicit installs, 199 including dependencies)

### Window manager and desktop (all configured in this repo)
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `yabai` | Tiling window manager | core, used 30 |
| | `skhd` | Global hotkey daemon (drives yabai) | core, used 4 |
| | `sketchybar` | Custom menu bar | core, used 25 |
| | `borders` | Coloured window borders | core |
| | `duti` | Set default apps per file type from the CLI | idle |
| | `switchaudio-osx` | Switch audio input/output from the CLI | idle |

### Shell and terminal experience
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `starship` | Prompt | core, via-alias |
| | `atuin` | Shell history database and search | core |
| | `fzf` | Fuzzy finder (Ctrl-R, file picker) | via-alias |
| | `zoxide` | Smarter `cd` (`z`) | via-alias, used 6 |
| | `eza` | `ls` replacement (`alias ls='eza -lah'`) | core, via-alias |
| | `bat` | `cat` with syntax highlighting | via-alias |
| | `ripgrep` | Fast grep (`rg`), used heavily by editors and agents | via-alias |
| | `zsh-autosuggestions`, `zsh-completions`, `zsh-fast-syntax-highlighting` | zsh plugins, sourced in `zshrc` | core |
| | `htop` | Process viewer | used 6 |
| | `gotop` | Another process viewer (overlaps `htop`) | idle |
| | `duf` | Nicer `df` | idle |
| | `ranger` | Terminal file manager | used 2 |
| | `wget` | Downloader | idle |
| | `p7zip` | 7-Zip archives | idle |
| | `loc` | Lines-of-code counter | used 3 |

### Cloud, deploy and service CLIs
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `gh` | GitHub CLI (also your git credential helper) | core, used 3 |
| | `railway` | Railway deploys | used 91 |
| | `netlify-cli` | Netlify deploys. Drags in node, vips, librsvg, poppler. | used 10 |
| | `supabase/tap/supabase` | Supabase CLI | idle |
| | `rclone` | Cloud storage sync | used 4 |
| | `postgresql@17` | Postgres server and tools | used (`psql` 2) |
| | `libpq` | Postgres client library, just `psql`. Overlaps `postgresql@17`. | idle |

### Runtimes and build tools
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `uv` | Python toolchain (manages Python 3.12, installs tools) | core, used 6 |
| | `node` | Node.js. Also needed by `netlify-cli` and `summarize`. | used, dep-only |
| | `lua` | Lua interpreter. Nothing in this repo uses it (probably left over from the old sketchybar-lua experiment). | idle |
| | `cmake` | Build system | idle |

### Media, documents and AI processing
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `ffmpeg` | Audio/video conversion. Also needed by `summarize` and `openai-whisper`. | used 2 |
| | `openai-whisper` | Local speech-to-text. **Heavy**: pulls in PyTorch and numpy. | idle |
| | `summarize` | Summarise URLs, PDFs and videos. Pulls in ffmpeg, tesseract, node. | idle |
| | `tesseract` | OCR engine (needed by `summarize`) | dep-only |
| | `tectonic` | LaTeX engine | idle |
| | `graphviz` | Graph drawing (`dot`) | idle |
| | `hugo` | Static site generator | idle |

### Personal-data CLIs (third-party taps)
| Keep? | Package | What it is | Signal |
| --- | --- | --- | --- |
| | `antoniorodr/memo/memo` | Apple Notes and Reminders from the CLI | idle |
| | `openclaw/tap/wacli` | WhatsApp CLI. `~/.wacli` holds its login. | idle |

### Libraries you listed explicitly (installed anyway as dependencies, so safe to drop from the Brewfile)
`harfbuzz`, `pango`, `librsvg`, `poppler`, `webp`, `libass`, `libgit2`, `openssl@3`, `xz`, `zlib`
→ `harfbuzz`, `pango`, `librsvg`, `poppler`, `webp`, `libgit2`, `openssl@3` and `xz` are needed by other packages. `libass` and `zlib` are needed by nothing you can see.

### Taps (6)
`asmvik/formulae` (yabai, skhd), `felixkratz/formulae` (sketchybar, borders), `bestk1ngarthur/nothingbar`, `antoniorodr/memo`, `openclaw/tap` (wacli), `supabase/tap`.

---

## 2. Homebrew casks (11)
| Keep? | Cask | What it is | Signal |
| --- | --- | --- | --- |
| | `raycast` | Launcher. Settings and 11 extensions live in `~/.config/raycast` (ignored). | core, login item |
| | `nothingbar` | Nothing earbuds in the menu bar | login item, opened 2026-11-20 |
| | `finetune` | Per-app volume and EQ | opened 2026-04-12 |
| | `sf-symbols` | Apple's icon browser | never opened |
| | `codex` | Codex **CLI**. A second Codex also ships inside ChatGPT.app. | used 19 |
| | `ngrok` | Localhost tunnels | used 6 |
| | `notion-cli` | Notion from the CLI | idle |
| | `font-geist-mono-nerd-font`, `font-caskaydia-cove-nerd-font`, `font-commit-mono-nerd-font`, `font-hack-nerd-font` | Terminal and editor fonts. Zed uses GeistMono. | core / ? |

## 3. Language-ecosystem tools already tracked in the Brewfile
| Keep? | Tool | What it is | Signal |
| --- | --- | --- | --- |
| | `uv`: `pyright` | Python type checker (editors) | via editor |
| | `uv`: `huggingface-hub[cli]` | `hf` CLI for model downloads | used 4 |
| | `uv`: `jupyterlab` | Notebooks | idle |
| | `uv`: `git-filter-repo` | History rewriting | idle |
| | `npm`: `pnpm` | Package manager | used 5 |
| | `npm`: `typescript` | `tsc` | idle |

## 4. Installed outside Homebrew and **not in the Brewfile**
These are what a fresh Mac would be missing today.
| Keep? | Tool | How it got here | Size | Signal |
| --- | --- | --- | --- | --- |
| | `claude` (Claude Code) | native installer → `~/.local/share/claude` | 1.4 GB | used 458 |
| | `cursor-agent` | native installer → `~/.local/share/cursor-agent` | 1.7 GB | used 4 |
| | `grok` | native installer → `~/.grok` | 1.5 GB | used 1 |
| | `rustup`, `cargo`, `rustc` | rustup script → `~/.rustup`, `~/.cargo` (also wrote `~/.zshenv`, `~/.profile`, `~/.tcshrc`) | 1.4 GB | cargo used 24 |
| | `bun` | bun installer → `~/.bun` | 57 MB | used 38 |
| | `CuaDriver` | app + `~/.local/bin/cua-driver` | | opened 2026-11-21 |
| | `marshmallow` | git clone of `~/Documents/marshmallow`, MCP server in `~/.local/share/marshmallow`, data in `~/.marshmallow` | | core |
| | `rea` MCP | `npx rea-agents` plus Hopper (demo) | | opened 2026-11-14 |
| | Python 3.12 | uv-managed | | core |
| | Xcode Command Line Tools | `xcode-select --install` (no full Xcode) | | needed for builds |

## 5. GUI apps (not Homebrew casks). `cask?` means a Homebrew cask exists, so nix-darwin can install it declaratively.

### Browsers (7. You use Dia, Zen and Brave most recently)
| Keep? | App | Last opened | Source / cask? |
| --- | --- | --- | --- |
| | Dia | 2026-12-01 | manual, **no cask** |
| | Zen | 2026-10-09 | manual, cask |
| | Brave | 2026-11-01 | manual, cask |
| | Helium | 2026-11-02 | manual, cask |
| | Google Chrome | 2026-11-10 | manual, cask |
| | Arc | 2026-10-17 | manual, cask |
| | Safari | 2026-11-23 | system |

### Coding, AI and terminals
| Keep? | App | Last opened | Source / cask? |
| --- | --- | --- | --- |
| | Cursor | 2026-12-01 | manual, cask |
| | Zed | 2026-12-01 | manual, cask |
| | cmux (Ghostty-based terminal) | 2026-11-30 | manual, cask |
| | Ghostty | **not installed.** cmux is Ghostty-based and reads `~/.config/ghostty/config`, so that config is for cmux. | n/a |
| | ChatGPT (includes the Codex app) | 2026-11-22 | manual, cask |
| | Claude (desktop) | never | manual, cask |
| | Grok Bot | 2026-11-30 | manual, no cask |
| | Wispr Flow (dictation) | 2026-12-01 | manual, cask |
| | CuaDriver | 2026-11-21 | manual, no cask |
| | Hopper Disassembler (demo) | 2026-11-14 | manual, cask |

### Productivity and system
| Keep? | App | Last opened | Source / cask? |
| --- | --- | --- | --- |
| | Notion | 2026-11-30 | manual, cask |
| | Obsidian | 2026-10-08 | manual, cask |
| | BetterDisplay | 2026-11-20 | manual, cask (login item) |
| | Raycast, NothingBar, FineTune | see section 2 | casks |

### Communication
| Keep? | App | Last opened | Source / cask? |
| --- | --- | --- | --- |
| | WhatsApp | 2026-11-30 | App Store (cask exists) |
| | Telegram | 2026-08-23 | App Store (cask exists) |
| | Discord | 2026-10-30 | manual, cask |

### Media, office, games
| Keep? | App | Last opened | Source / cask? |
| --- | --- | --- | --- |
| | VLC | 2026-05-21 | manual, cask |
| | Blackmagic RAW Player, Speed Test, Proxy Generator Lite | never | manual, no cask |
| | Keynote, Numbers, Pages | Numbers 2026-09-23; others never | App Store (Apple-bundled) |
| | Civilization VII | 2026-10-17 | App Store |
| | Polytopia | 2026-04-16 | manual |
| | Solche | 2026-09-02 | App Store |
| | uBlock Origin Lite | never (Safari extension) | App Store |
| | Developer (WWDC) | never | App Store |

### Leftovers worth deleting regardless
`~/Applications/DB.app` and `ew.app` (Shortcuts droplets), the empty `Chrome Apps`, `Brave Browser Apps` and `Comet Apps` folders, `Claude Code URL Handler.app`.
