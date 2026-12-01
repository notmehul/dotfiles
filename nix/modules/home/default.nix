{ user, ... }:
{
  home.username = user;
  home.homeDirectory = "/Users/${user}";

  # Set once, to the release this home was first created on. Never bump it.
  home.stateVersion = "26.05";

  # Deliberately empty for now. Phase 5 turns each line of install.sh's MANIFEST
  # into a home.file entry (config.lib.file.mkOutOfStoreSymlink "${dotfiles}/...").
  # Do NOT enable programs.zsh / programs.git here: they generate ~/.zshrc and
  # ~/.gitconfig, which this repo already owns.
}
