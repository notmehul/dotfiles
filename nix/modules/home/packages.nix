{ pkgs, ... }:
{
  # Command-line tools. What stays on Homebrew instead (see ../darwin/homebrew.nix):
  # casks and fonts, App Store apps, third-party-tap formulae (yabai, skhd, borders,
  # sketchybar, ...), and `loc` (not in nixpkgs).
  #
  # Zsh plugins land in the per-user profile; zsh/zshrc finds them through
  # XDG_DATA_DIRS, and completions (zsh-completions, tool completions) are on
  # fpath via /etc/zshenv.
  home.packages = with pkgs; [
    # shell
    atuin
    bat
    eza
    fzf
    ripgrep
    starship
    zoxide
    zsh-autosuggestions
    zsh-completions
    zsh-fast-syntax-highlighting

    # system monitoring / files
    duf
    gotop
    htop
    p7zip
    ranger
    rclone
    wget

    # dev
    bun
    cmake
    gh
    hugo
    netlify-cli
    nodejs_26
    pnpm
    postgresql_17 # client tools + server. libpq is part of it.
    railway
    typescript
    uv

    # python CLIs (were `uv tool install`)
    git-filter-repo
    pyright
    python3Packages.huggingface-hub # hf
    python3Packages.jupyterlab

    # docs / media
    ffmpeg
    graphviz
    tectonic

    # macOS
    duti
    mas
    switchaudio-osx
  ];
}
