# nix-darwin (transitional): see the darwinConfigurations block in flake.nix.
{ ... }:
{
  system.primaryUser = "petezalewski";
  system.stateVersion = 6;

  users.users.petezalewski.home = "/Users/petezalewski";

  security.pam.services.sudo_local.touchIdAuth = true;

  # DSI manages Nix itself — keep nix-darwin out of /etc/nix/nix.conf.
  nix.enable = false;

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.backupFileExtension = "hm-backup";
  home-manager.users.petezalewski = {
    imports = [ ../home ];
    dotfiles.colima.enable = true;
    dotfiles.dockerCli.enable = true;
  };
}
