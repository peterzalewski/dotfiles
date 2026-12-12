{ pkgs, ... }:
{
  # macOS-only parts of the home config (imported by the MacBook-Pro host).
  home.packages = with pkgs; [
    docker
    docker-credential-helpers
  ];

  # Colima VM as a launchd agent (starts at login, restarts on crash).
  services.colima.enable = true;
}
