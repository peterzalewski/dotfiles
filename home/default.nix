{ config, pkgs, ... }:
{
  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    atuin
    bat
    difftastic
    eza
    fd
    fzf
    gh
    glow
    httpie
    mise
    neovim
    nodejs
    ripgrep
    stylua
    typescript-language-server
    uv
    zoxide
    zsh
  ];

  xdg.configFile = {
    "atuin".source = ../atuin;
    "bat".source = ../bat;
    "ghostty".source = ../ghostty;
    "git".source = ../git;
    "npm".source = ../npm;
    "nvim".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/nvim";
    "psql".source = ../psql;
    "ripgrep".source = ../ripgrep;
    "tmux".source = ../tmux;
    "zsh".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/zsh";
  };

  xdg.dataFile = {
    "zsh/plugins/zsh-syntax-highlighting".source =
      "${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting";
    "zsh/plugins/fzf-tab".source =
      "${pkgs.zsh-fzf-tab}/share/fzf-tab";
  };

  home.file.".zshenv".source = ../zshenv;
}
