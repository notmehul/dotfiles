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

    # Installs and pins Homebrew itself; packages stay in modules/darwin/homebrew.nix.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      nix-homebrew,
      ...
    }:
    let
      inherit (nixpkgs) lib;

      # hosts/<LocalHostName>.nix  ->  darwinConfigurations.<LocalHostName>
      # (the name must equal `scutil --get LocalHostName`). A new Mac is one new
      # file there: bootstrap.sh writes it. A host file is { user, system, module }.
      mkDarwin =
        hostname:
        {
          user,
          system ? "aarch64-darwin",
          module ? { },
        }:
        nix-darwin.lib.darwinSystem {
          inherit system;
          specialArgs = {
            inherit
              inputs
              self
              user
              hostname
              ;
            # The live git checkout. Home Manager links config files to here
            # (mkOutOfStoreSymlink) so edits apply without a rebuild.
            dotfiles = "/Users/${user}/.config";
          };
          modules = [
            home-manager.darwinModules.home-manager
            nix-homebrew.darwinModules.nix-homebrew
            ./modules/darwin
            module
          ];
        };

      hostFiles = lib.filterAttrs (f: t: t == "regular" && lib.hasSuffix ".nix" f) (
        builtins.readDir ./hosts
      );
    in
    {
      darwinConfigurations = lib.mapAttrs' (
        file: _:
        let
          hostname = lib.removeSuffix ".nix" file;
        in
        lib.nameValuePair hostname (mkDarwin hostname (import ./hosts/${file}))
      ) hostFiles;

      formatter.aarch64-darwin = nixpkgs.legacyPackages.aarch64-darwin.nixfmt-rfc-style;
    };
}
