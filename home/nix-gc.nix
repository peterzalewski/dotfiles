{ config, lib, ... }:
{
  # Off by default; turn it on in ~/dotfiles/home.local.nix with
  #   { dotfiles.nixGc.enable = true; }
  options.dotfiles.nixGc.enable = lib.mkEnableOption ''
    a weekly Nix garbage collection, run as a launchd agent on macOS and a
    systemd user timer on Linux'';

  config = lib.mkIf config.dotfiles.nixGc.enable {
    nix.gc = {
      automatic = true;
      # Monday at 00:00 on both platforms. On macOS home-manager takes only
      # named intervals such as this one, not a time of day.
      dates = "weekly";
      # `options` is left unset on purpose: --delete-older-than or -d would also
      # delete old home-manager generations, and with them the way to roll back.
    };
  };
}
