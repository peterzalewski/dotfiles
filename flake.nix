{
  description = "Portable shell and editor environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # nix-darwin (transitional): remove with the darwinConfigurations block below.
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  # One standalone home-manager configuration per platform. Nothing here names a
  # machine or a user: both come from the environment, so every switch needs
  # --impure. Per-machine settings go in the untracked ~/dotfiles/home.local.nix.
  #
  #   home-manager switch --impure --flake ~/dotfiles#$(nix eval --impure --raw --expr builtins.currentSystem)
  #
  # The `hms` alias in zsh/.zshrc runs exactly that.
  outputs = { nixpkgs, home-manager, nix-darwin, ... }:
    let
      username = builtins.getEnv "USER";
      homeDirectory = builtins.getEnv "HOME";
      localModule = "${homeDirectory}/dotfiles/home.local.nix";

      mkHome = system:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./home
            {
              assertions = [{
                assertion = username != "" && homeDirectory != "";
                message = "USER and HOME must be set, and the switch run with --impure.";
              }];
              # Placeholders keep evaluation going far enough for the assertion
              # above to report the real problem.
              home.username = if username != "" then username else "nobody";
              home.homeDirectory = if homeDirectory != "" then homeDirectory else "/var/empty";
            }
          ] ++ nixpkgs.lib.optional (builtins.pathExists localModule) localModule;
        };
    in
    {
      homeConfigurations = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ] mkHome;

      # nix-darwin (transitional). Sancerre still runs nix-darwin; this keeps its
      # current behaviour until it moves to the standalone configuration above.
      # Removing nix-darwin = delete this block, the nix-darwin input, hosts/mac.nix
      # and the `drs` alias in zsh/.zshrc.
      darwinConfigurations."sancerre" = nix-darwin.lib.darwinSystem {
        system = "aarch64-darwin";
        modules = [
          ./hosts/mac.nix
          home-manager.darwinModules.home-manager
        ];
      };
    };
}
