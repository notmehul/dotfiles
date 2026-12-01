{ user, dotfiles, ... }:
{
  imports = [
    ./nix.nix
    ./homebrew.nix
    ./defaults.nix
    ./services.nix
  ];

  system.primaryUser = user;
  # nix-darwin's own state version. Never bump it without reading the changelog.
  system.stateVersion = 6;

  users.users.${user} = {
    name = user;
    home = "/Users/${user}";
  };

  # ── shell ────────────────────────────────────────────────────────────────
  # ~/.zshrc (zsh/zshrc in this repo) runs compinit itself, once. Don't let
  # /etc/zshrc run it a second time.
  programs.zsh = {
    enable = true;
    enableGlobalCompInit = false;
    promptInit = ""; # starship is initialised in ~/.zshrc

    # nix-darwin's /etc/zshrc replaces Apple's. Put back what Apple's did that
    # ~/.zshrc relies on: UTF-8 combining chars, `log` not shadowing
    # /usr/bin/log, and Delete/Home/End/Up/Down keys (read from terminfo).
    interactiveShellInit = ''
      if [[ ! -x /usr/bin/locale ]] || [[ "$(locale LC_CTYPE)" == "UTF-8" ]]; then
        setopt COMBINING_CHARS
      fi
      disable log
      typeset -g -A key
      [[ -n "$terminfo[kdch1]" ]] && key[Delete]=$terminfo[kdch1]
      [[ -n "$terminfo[khome]" ]] && key[Home]=$terminfo[khome]
      [[ -n "$terminfo[kend]"  ]] && key[End]=$terminfo[kend]
      [[ -n "$terminfo[kcuu1]" ]] && key[Up]=$terminfo[kcuu1]
      [[ -n "$terminfo[kcud1]" ]] && key[Down]=$terminfo[kcud1]
      [[ -n ''${key[Delete]} ]] && bindkey "''${key[Delete]}" delete-char
      [[ -n ''${key[Home]}   ]] && bindkey "''${key[Home]}" beginning-of-line
      [[ -n ''${key[End]}    ]] && bindkey "''${key[End]}" end-of-line
      [[ -n ''${key[Up]}     ]] && bindkey "''${key[Up]}" up-line-or-search
      [[ -n ''${key[Down]}   ]] && bindkey "''${key[Down]}" down-line-or-search
    '';

    loginShellInit = ''
      [ -z "$LANG" ] && export LANG=C.UTF-8
    '';
  };

  # Apple's /etc/zprofile ran path_helper; nix-darwin's doesn't (running it
  # would put /usr/bin ahead of the Nix paths). The only useful entry it added
  # was the Cryptex bin dir.
  environment.systemPath = [ "/System/Cryptexes/App/usr/bin" ];

  # ── sudo ─────────────────────────────────────────────────────────────────
  # nix-darwin owns /etc/pam.d/sudo_local. Don't create it by hand.
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true; # Touch ID inside tmux / screen
  };

  # ── home-manager (as a nix-darwin module) ────────────────────────────────
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # A file that already exists where home-manager wants a link is renamed to
    # <name>.pre-nix instead of aborting the switch.
    backupFileExtension = "pre-nix";
    extraSpecialArgs = { inherit user dotfiles; };
    users.${user} = import ../home;
  };
}
