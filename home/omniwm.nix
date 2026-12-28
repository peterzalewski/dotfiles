{ config, lib, pkgs, ... }:
{
  # Off by default; turn it on in ~/dotfiles/home.local.nix with
  #   { dotfiles.omniwm.enable = true; }
  options.dotfiles.omniwm.enable =
    lib.mkEnableOption "OmniWM, run as a launchd agent (Apple silicon macOS; ignored elsewhere)";

  # The guard keeps a Mac's Linux configurations evaluating (see containers.nix).
  config = lib.mkIf (config.dotfiles.omniwm.enable && pkgs.stdenv.hostPlatform.isDarwin) {
    # `settings` is left unset on purpose: home-manager writes settings.toml,
    # but OmniWM 0.9.5 and later keep their settings in settings.luau.
    #
    # The agent runs the app from the Nix store, so targets.darwin.copyApps
    # would not change the path macOS sees. The app is signed with a Developer
    # ID, which lets macOS recognise it by signature when that path changes.
    programs.omniwm.enable = true;
  };
}
