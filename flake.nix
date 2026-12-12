{
  description = "petezalewski's portable environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, nix-darwin, ... }: {
    darwinConfigurations."MacBook-Pro" = nix-darwin.lib.darwinSystem {
      system = "aarch64-darwin";
      modules = [
        ./hosts/mac.nix
        home-manager.darwinModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.backupFileExtension = "hm-backup";
          home-manager.users.petezalewski.imports = [ ./home ./home/darwin.nix ];
        }
      ];
    };
  
    # pomerol: Debian VM on bordeaux that runs the rex server (~/code/rex-vm).
    # Standalone home-manager: `home-manager switch --flake ~/dotfiles#pete@pomerol`.
    homeConfigurations."pete@pomerol" = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        ./home
        {
          home.username = "pete";
          home.homeDirectory = "/home/pete";
        }
      ];
    };
  };
}
