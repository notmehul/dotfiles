{ user, ... }:
{
  # Homebrew only holds what nixpkgs can't give us: casks/fonts, App Store apps,
  # the window-manager stack and a few third-party-tap formulae. Every CLI tool
  # lives in modules/home/packages.nix.
  #
  # nix-homebrew installs and pins Homebrew itself (so a fresh Mac needs no
  # installer script), and nix-darwin generates a Brewfile from this file and
  # runs `brew bundle` on every switch.
  #
  # THIS FILE IS THE LIST. Don't `brew install` things by hand and expect them to
  # last: with cleanup = "check", a switch aborts (removing nothing) while anything
  # is installed that isn't declared here. Declare it, or `brew uninstall` it.
  # Never use cleanup = "zap": it can uninstall mas (App Store) apps.
  nix-homebrew = {
    enable = true;
    inherit user;
    # Adopt the existing install (keeps Cellar, Caskroom and taps, replaces only
    # the Homebrew code with the pinned one). Harmless on a fresh Mac.
    autoMigrate = true;
    # Taps stay declared in `homebrew.taps` below; `brew tap` keeps working.
    mutableTaps = true;
  };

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
      "loc"

      # window manager stack (plists in ~/Library/LaunchAgents, not managed here yet)
      "asmvik/formulae/skhd"
      "asmvik/formulae/yabai"
      "felixkratz/formulae/borders"
      {
        name = "felixkratz/formulae/sketchybar";
        args = [ "HEAD" ];
      }

      # from third-party taps (memo pulls in fzf as a Homebrew dependency)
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
  };
}
