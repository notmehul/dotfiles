{ ... }:
{
  # Homebrew itself stays where it is (/opt/homebrew). nix-darwin only generates
  # a Brewfile from this file and runs `brew bundle` on every switch.
  #
  # THIS FILE IS THE LIST. Don't `brew install` things by hand and expect them to
  # last: with cleanup = "check", a switch aborts (removing nothing) while anything
  # is installed that isn't declared here. Declare it, or `brew uninstall` it.
  # Never use cleanup = "zap": it can uninstall mas (App Store) apps.
  homebrew = {
    enable = true;

    # ~/.zprofile already runs `brew shellenv`.
    enableZshIntegration = false;
    enableBashIntegration = false;

    onActivation = {
      autoUpdate = false; # a switch must be repeatable; update with `brew update`
      upgrade = false; # upgrades are explicit: `brew upgrade` / maintenance.sh
      cleanup = "check";
    };

    # Third-party taps must be trusted (Homebrew >= 6).
    taps = [
      {
        name = "antoniorodr/memo";
        trusted = true;
      }
      {
        name = "asmvik/formulae";
        clone_target = "https://github.com/asmvik/homebrew-formulae.git";
        trusted = true;
      }
      {
        name = "bestk1ngarthur/nothingbar";
        clone_target = "https://github.com/bestK1ngArthur/nothing-bar";
        trusted = true;
      }
      {
        name = "felixkratz/formulae";
        clone_target = "https://github.com/FelixKratz/homebrew-formulae";
        trusted = true;
      }
      {
        name = "openclaw/tap";
        trusted = true;
      }
      {
        name = "supabase/tap";
        trusted = true;
      }
    ];

    brews = [
      # shell
      "atuin"
      "bat"
      "eza"
      "fzf"
      "ripgrep"
      "starship"
      "zoxide"
      "zsh-autosuggestions"
      "zsh-completions"
      "zsh-fast-syntax-highlighting"

      # system monitoring / files
      "duf"
      "gotop"
      "htop"
      "loc"
      "p7zip"
      "ranger"
      "rclone"
      "wget"

      # dev
      "cmake"
      "gh"
      "hugo"
      "libpq"
      "netlify-cli"
      "node"
      "railway"
      "uv"
      {
        name = "postgresql@17";
        link = true;
      }

      # docs / media
      "ffmpeg"
      "graphviz"
      "tectonic"

      # macOS
      "duti"
      "mas"
      "switchaudio-osx"

      # window manager stack (plists in ~/Library/LaunchAgents, not managed here yet)
      "asmvik/formulae/skhd"
      "asmvik/formulae/yabai"
      "felixkratz/formulae/borders"
      {
        name = "felixkratz/formulae/sketchybar";
        args = [ "HEAD" ];
      }

      # from third-party taps
      "antoniorodr/memo/memo"
      "openclaw/tap/wacli"
      "supabase/tap/supabase"
    ];

    casks = [
      "bestk1ngarthur/nothingbar/nothingbar"
      "codex"
      "finetune"
      "ngrok"
      "notion-cli"
      "sf-symbols"

      # fonts
      "font-caskaydia-cove-nerd-font"
      "font-commit-mono-nerd-font"
      "font-geist-mono-nerd-font"
      "font-hack-nerd-font"
    ];

    # Needs a signed-in App Store. Apps removed here are NOT uninstalled.
    masApps = {
      "CivilizationVII" = 6744373452;
      "Developer" = 640199958;
      "Keynote" = 409183694;
      "Numbers" = 409203825;
      "Pages" = 409201541;
      "Telegram" = 747648890;
      "uBlock Origin Lite" = 6745342698;
      "WhatsApp" = 310633997;
    };

    # Entry types nix-darwin has no option for.
    extraConfig = ''
      uv "git-filter-repo"
      uv "huggingface-hub[cli]"
      uv "jupyterlab"
      uv "pyright"
      npm "pnpm"
      npm "typescript"
    '';
  };
}
