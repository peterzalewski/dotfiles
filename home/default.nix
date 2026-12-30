{ config, pkgs, ... }:
let
  # xterm-ghostty compiled for this platform's ncurses layout (hex directories
  # such as 78/ on macOS, letters such as x/ on Linux). Rex installs its own
  # xterm-rex entry with `rex terminfo setup`, so it is deliberately not here.
  ghosttyTerminfo = pkgs.runCommand "ghostty-terminfo" { nativeBuildInputs = [ pkgs.ncurses ]; } ''
    mkdir -p $out
    tic -x -o $out ${../terminfo/ghostty.terminfo}
  '';
in
{
  imports = [ ./containers.nix ./nix-gc.nix ./ollama.nix ./omniwm.nix ];

  home.stateVersion = "25.05";

  programs.home-manager.enable = true;

  # Everyday CLI tools for every machine. Language toolchains and servers
  # (node, basedpyright, stylua, ...) are deliberately left out: install them per
  # machine or per project, e.g. with mise.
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
    ripgrep
    uv
    vivid
    zoxide
    zsh
  ];

  # Files are linked one by one wherever a directory may also hold an untracked
  # *.local override or files that another program writes.
  xdg.configFile = {
    "atuin".source = ../atuin;
    "bat".source = ../bat;
    # Linked to the checkout, like nvim and zsh, so the untracked
    # ghostty/config.local can sit beside the tracked config.
    "ghostty".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/ghostty";
    "git/config".source = ../git/config;
    "git/ignore".source = ../git/ignore;
    "npm".source = ../npm;
    "nvim".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/nvim";
    "psql".source = ../psql;
    "ripgrep".source = ../ripgrep;
    "ssh/config".source = ../ssh/config;
    "zsh".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/zsh";
  };

  xdg.dataFile = {
    "zsh/plugins/zsh-syntax-highlighting".source =
      "${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting";
    "zsh/plugins/fzf-tab".source =
      "${pkgs.zsh-fzf-tab}/share/fzf-tab";
  };

  home.file = {
    ".zshenv".source = ../zshenv;
    # Linked to the checkout, like nvim, so edits to a skill take effect at once.
    # Skill by skill: ~/.claude/skills also holds skills that are not ours.
    ".claude/skills/coordinator".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/claude/skills/coordinator";
    # Linked file by file: `rex terminfo setup` writes into ~/.terminfo too.
    ".terminfo" = {
      source = ghosttyTerminfo;
      recursive = true;
    };
  };
}
