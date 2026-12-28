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
      lib = nixpkgs.lib;
      mkHome = { system, username, homeDirectory, opencodeDefaultProfile, desktop ? false }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          extraSpecialArgs = { inherit opencodeDefaultProfile; };
          modules = [
            ./home.nix
            {
              home.username = username;
              home.homeDirectory = homeDirectory;
            }
          ] ++ lib.optional desktop ./desktop.nix;
        };
    in
    {
      homeConfigurations = {
        # macOS is a desktop, but the Linux desktop stack
        # (Umbriel/Noctalia) is deliberately not enabled here.
        mac = mkHome {
          system = "aarch64-darwin";
          username = "gargoth";
          homeDirectory = "/Users/gargoth";
          opencodeDefaultProfile = "personal";
        };

        ubuntu-server = mkHome {
          system = "x86_64-linux";
          username = "gargoth";
          homeDirectory = "/home/gargoth";
          opencodeDefaultProfile = "personal";
        };

        ubuntu-desktop = mkHome {
          system = "x86_64-linux";
          username = "gargoth";
          homeDirectory = "/home/gargoth";
          opencodeDefaultProfile = "personal";
          desktop = true;
        };

        work = mkHome {
          system = "x86_64-linux";
          username = "christian.jay.rosales@canonical.com";
          homeDirectory = "/home/christian.jay.rosales@canonical.com";
          opencodeDefaultProfile = "work-copilot";
          desktop = true;
        };
      };
    };
}
