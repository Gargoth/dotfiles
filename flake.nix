{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      mkHome = system: username: homeDirectory:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./home.nix
            {
              home.username = username;
              home.homeDirectory = homeDirectory;
            }
          ];
        };
    in
    {
      homeConfigurations = {
        mac = mkHome "aarch64-darwin" "gargoth" "/Users/gargoth";
        ubuntu = mkHome "x86_64-linux" "gargoth" "/home/gargoth";
        work = mkHome "x86_64-linux" "christian.jay.rosales@canonical.com" "/home/christian.jay.rosales@canonical.com";
      };
    };
}
