export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-"${HOME}/.config"}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-"${HOME}/.cache"}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-"${HOME}/.local/share"}"

export CARGO_HOME="${XDG_DATA_HOME}/cargo"
export RUSTUP_HOME="${XDG_DATA_HOME}/rustup"

if [[ -e "${CARGO_HOME}/env" ]]; then
  . "${CARGO_HOME}/env"
fi

if [[ -x /usr/libexec/path_helper ]]; then
  export PATH=
  eval "$(/usr/libexec/path_helper -s)"
fi

. "${XDG_CONFIG_HOME}/zsh/path.zsh"

if command -v nvim &>/dev/null; then
  export EDITOR='nvim'
else
  export EDITOR='vim'
fi
export VISUAL="${EDITOR}"

export FZF_DEFAULT_COMMAND='rg --files --glob=!{.git,node_modules}'
export FZF_CTRL_T_COMMAND="${FZF_DEFAULT_COMMAND}"
export FZF_CTRL_Y_COMMAND="fd -td --color=never"
declare -a fzf_options
fzf_options=(
  --color=bg+:#414559,bg:#303446,spinner:#f2d5cf,hl:#e78284
  --color=fg:#c6d0f5,header:#e78284,info:#ca9ee6,pointer:#f2d5cf
  --color=marker:#f2d5cf,fg+:#c6d0f5,prompt:#ca9ee6,hl+:#e78284
  --color=gutter:#303446,scrollbar:#f2d5cf,pointer:#ef9f76
  --color=preview-border:#8caaee,preview-scrollbar:#f2d5cf
  --separator=""
  --layout=reverse
  --scrollbar="█"
  --info=hidden
  --prompt="❯ "
)
export FZF_DEFAULT_OPTS="${fzf_options[*]}"
export LANG='en_US.UTF-8'
declare -a less_options
less_options=(
  --LONG-PROMPT
  --RAW-CONTROL-CHARS
  --hilite-search
  --ignore-case
  --no-init
  --quit-if-one-screen
)
declare -r less_options
export LESS="${less_options[*]}"
export LESSHISTFILE='-'
export PAGER='less'
export INPUTRC="${ZDOTDIR}/inputrc"
export RIPGREP_CONFIG_PATH="${XDG_CONFIG_HOME}/ripgrep/config"

if command -v nvim &>/dev/null; then
  export MANPAGER='nvim +Man!'
fi

# Python ecosystem
export PYTHON_HISTORY="${XDG_CACHE_HOME}/python_history"
# pip config?

# Postgres
export PSQLRC="${XDG_CONFIG_HOME}/psql/config"
export PSQL_HISTORY="${XDG_CACHE_HOME}/psql_history"

# Node ecosystem
export NODE_REPL_HISTORY="${XDG_CACHE_HOME}/node_repl_history"
export NPM_CONFIG_USERCONFIG="${XDG_CONFIG_HOME}/npm/npmrc"

if command -v vivid &>/dev/null; then
  # The cache's first line records vivid's resolved path and the theme, so an
  # upgrade or a theme change regenerates it (Nix store mtimes can't tell).
  _vivid_cache="${XDG_CACHE_HOME}/vivid_ls_colors"
  _vivid_stamp="# ${$(command -v vivid):A} catppuccin-frappe"
  _vivid_first="" _vivid_colors=""
  [[ -s "$_vivid_cache" ]] && { read -r _vivid_first; read -r _vivid_colors; } < "$_vivid_cache"
  if [[ "$_vivid_first" != "$_vivid_stamp" || -z "$_vivid_colors" ]]; then
    _vivid_colors="$(vivid generate catppuccin-frappe)"
    print -r -- "$_vivid_stamp"$'\n'"$_vivid_colors" > "$_vivid_cache"
  fi
  export LS_COLORS="$_vivid_colors"
  unset _vivid_cache _vivid_stamp _vivid_first _vivid_colors
else
  # BSD ls reads LSCOLORS; GNU ls reads LS_COLORS and rejects this format.
  export LSCOLORS='ExFxcxdxBxegedabagacad'
fi

if [[ -e "${XDG_CONFIG_HOME}/zsh/.zshenv.local" ]]; then
  . "${XDG_CONFIG_HOME}/zsh/.zshenv.local"
fi
