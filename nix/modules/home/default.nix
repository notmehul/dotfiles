{ user, ... }:
{
  imports = [
    ./files.nix
    ./packages.nix
  ];

  home.username = user;
  home.homeDirectory = "/Users/${user}";

  # Set once, to the release this home was first created on. Never bump it.
  home.stateVersion = "26.05";

  # Dotfile links are in files.nix. Do NOT enable programs.zsh / programs.git here: they generate ~/.zshrc and
  # ~/.gitconfig, which this repo already owns.
}
