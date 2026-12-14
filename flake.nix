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
      mkHome = system: username: homeDirectory: opencodeModelFile:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit opencodeModelFile; };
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
        mac = mkHome "aarch64-darwin" "gargoth" "/Users/gargoth" "opencode/machines/personal.json";
        ubuntu = mkHome "x86_64-linux" "gargoth" "/home/gargoth" "opencode/machines/personal.json";
        work = mkHome "x86_64-linux" "christian.jay.rosales@canonical.com" "/home/christian.jay.rosales@canonical.com" "opencode/machines/work.json";
      };
    };
}
