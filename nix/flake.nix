{
  description = "radiohead's Macs: nix-darwin + home-manager";

  inputs = {
    # unstable on all three: nix-darwin only has a 26.05 branch, and 26.05 goes
    # out of support at the end of 2026. Move to 26.11 once nix-darwin-26.11 exists
    # (nixpkgs, nix-darwin and home-manager must always move together).
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ self, nixpkgs, nix-darwin, home-manager, ... }:
    let
      # One call per Mac. The host name must equal `scutil --get LocalHostName`.
      mkDarwin =
        {
          hostname,
          user ? "radiohead",
          system ? "aarch64-darwin",
        }:
        nix-darwin.lib.darwinSystem {
          inherit system;
          specialArgs = {
            inherit inputs self user hostname;
            # The live git checkout. Home Manager links config files to here
            # (mkOutOfStoreSymlink) so edits apply without a rebuild.
            dotfiles = "/Users/${user}/.config";
          };
          modules = [
            home-manager.darwinModules.home-manager
            ./modules/darwin
            ./hosts/${hostname}.nix
          ];
        };
    in
    {
      darwinConfigurations = {
        radiobread = mkDarwin { hostname = "radiobread"; };
      };

      formatter.aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-rfc-style;
    };
}
