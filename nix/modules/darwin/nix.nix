{ ... }:
{
  # nix-darwin manages the Nix installation (upstream Nix, whatever installer
  # was used). Do not use Determinate Nix: its daemon fights nix-darwin for
  # /etc/nix/nix.conf.
  nix.enable = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  nix.gc = {
    automatic = true;
    interval = {
      Weekday = 0;
      Hour = 3;
      Minute = 15;
    };
    options = "--delete-older-than 30d";
  };
  nix.optimise.automatic = true;
}
