{
  description = "Home Manager configuration of spandan";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # ranger file icons plugin (plain repo); update with: nix flake update ranger-devicons
    ranger-devicons = {
      url = "github:alexanderjeurissen/ranger_devicons";
      flake = false;
    };
  };

  outputs =
    { nixpkgs, home-manager, ranger-devicons, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      homeConfigurations."spandan" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        modules = [ ./home.nix ];

        # Pass flake inputs through to the modules
        extraSpecialArgs = { inherit ranger-devicons; };
      };
    };
}
