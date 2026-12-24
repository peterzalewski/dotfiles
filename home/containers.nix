{ config, lib, pkgs, ... }:
let
  cfg = config.dotfiles;
in
{
  # Both off by default, so a machine without a home.local.nix gets neither.
  # Turn them on in ~/dotfiles/home.local.nix, e.g.
  #   { dotfiles.colima.enable = true; dotfiles.dockerCli.enable = true; }
  options.dotfiles = {
    colima.enable = lib.mkEnableOption "Colima, run as a launchd agent (macOS)";
    dockerCli.enable = lib.mkEnableOption ''
      the docker command and docker-credential-helpers (the CLI only, not Docker Desktop)'';
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.colima.enable {
      assertions = [{
        assertion = pkgs.stdenv.hostPlatform.isDarwin;
        message = "dotfiles.colima.enable is meant for macOS only.";
      }];
      services.colima.enable = true;
    })
    (lib.mkIf cfg.dockerCli.enable {
      home.packages = [ pkgs.docker pkgs.docker-credential-helpers ];
    })
  ];
}
