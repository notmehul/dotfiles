{
  config,
  lib,
  dotfiles,
  ...
}:
let
  # A symlink to the live checkout (not the Nix store), so editing a file in
  # ~/.config takes effect immediately, with no rebuild.
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/${path}";
  cursor = "Library/Application Support/Cursor/User";
in
{
  # Files that live OUTSIDE ~/.config. Anything an app reads from
  # ~/.config/<app> needs no link: ~/.config is the repo.
  home.file = {
    ".zshrc".source = link "zsh/zshrc";
    ".zshenv".source = link "zsh/zshenv";
    ".zprofile".source = link "zsh/zprofile";
    ".bash_profile".source = link "bash/bash_profile";
    ".gitconfig".source = link "git/config";

    ".claude/AGENTS.md".source = link "claude/AGENTS.md";
    ".claude/CLAUDE.md".source = link "claude/CLAUDE.md";
    ".claude/settings.json".source = link "claude/settings.json";

    # codex reads the same shared AGENTS.md as claude
    ".codex/AGENTS.md".source = link "claude/AGENTS.md";
    ".codex/config.toml".source = link "codex/config.toml";

    "${cursor}/settings.json".source = link "cursor/settings.json";
    "${cursor}/keybindings.json".source = link "cursor/keybindings.json";
    ".cursor/mcp.json".source = link "cursor/mcp.json";
  };

  # codex/config.toml is filtered of machine-local state on commit
  # (.gitattributes names the filter; its command lives in .git/config, which
  # git does not version, so it is registered here).
  home.activation.codexGitFilter = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run /usr/bin/git -C ${lib.escapeShellArg dotfiles} config filter.codexcfg.clean "python3 codex/clean-config.py"
  '';

  # ~/.agents/skills is its own repo (not in this flake). Claude only reads
  # ~/.claude/skills, so link each skill across, and drop links whose skill
  # was deleted.
  home.activation.agentSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    skills="$HOME/.agents/skills"
    if [ -d "$skills" ]; then
      run mkdir -p "$HOME/.claude/skills"
      for s in "$skills"/*/; do
        [ -d "$s" ] || continue
        name="$(basename "$s")"
        dest="$HOME/.claude/skills/$name"
        if [ -L "$dest" ] && [ "$(readlink "$dest")" = "../../.agents/skills/$name" ]; then
          continue
        fi
        if [ -e "$dest" ] && [ ! -L "$dest" ]; then
          warnEcho "skill $name: a real directory is in ~/.claude/skills, leaving it alone"
          continue
        fi
        run ln -sfn "../../.agents/skills/$name" "$dest"
      done
      for d in "$HOME"/.claude/skills/*; do
        if [ -L "$d" ] && [ ! -e "$d" ]; then
          run rm "$d"
        fi
      done
    fi
  '';

  # macOS 27 gotchas that defaults.write alone does not finish:
  #   1. menu bar "Always" hide needs both prefs + a MenuBarAgent nudge, else
  #      sketchybar sits under the still-visible system bar;
  #   2. font-sketchybar-app-font lands in ~/Library/Fonts but CoreText often
  #      does not register it, so space labels show as ":safari:" text.
  home.activation.macosBarAndSketchyFont = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run /usr/bin/defaults write -g _HIHideMenuBar -bool true
    run /usr/bin/defaults write -g AppleMenuBarVisibleInFullscreen -bool false
    # Nudge without killing Dock/SystemUIServer every switch (that flickers).
    if ! /usr/bin/osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to true' >/dev/null 2>&1; then
      run /usr/bin/killall -KILL MenuBarAgent 2>/dev/null || true
    fi

    font="$HOME/Library/Fonts/sketchybar-app-font.ttf"
    reg="${lib.escapeShellArg dotfiles}/sketchybar/bin/register-app-font"
    if [ -f "$font" ]; then
      if [ ! -x "$reg" ] && [ -f "$reg.swift" ]; then
        run /usr/bin/xcrun swiftc -O -o "$reg" "$reg.swift" 2>/dev/null || true
      fi
      if [ -x "$reg" ]; then
        run "$reg" >/dev/null 2>&1 || true
      fi
    fi
  '';
}
