# Nix environment and PATH. Sourced from .zshenv for every shell and again from
# .zprofile, because macOS's /etc/zprofile runs path_helper in login shells and
# would otherwise put the system directories ahead of Nix's.

# nix-darwin's environment outlives it in long-running parents (the Rex server,
# a login session started before it was uninstalled). Once it is gone, drop
# its markers and paths so the installer's script below sets them afresh.
if [[ -n "${__NIX_DARWIN_SET_ENVIRONMENT_DONE:-}" && ! -e /run/current-system ]]; then
  unset __NIX_DARWIN_SET_ENVIRONMENT_DONE __ETC_PROFILE_NIX_SOURCED NIX_PROFILES \
    NIX_USER_PROFILE_DIR TERMINFO_DIRS XDG_DATA_DIRS
fi
# A certificate bundle that no longer exists breaks every download Nix makes.
if [[ -n "${NIX_SSL_CERT_FILE:-}" && ! -r "${NIX_SSL_CERT_FILE}" ]]; then
  unset NIX_SSL_CERT_FILE
fi

# Without nix-darwin, the Nix installer's profile script sets NIX_PROFILES,
# NIX_SSL_CERT_FILE, XDG_DATA_DIRS and friends. nix-darwin's /etc/zshenv does
# that itself and marks it with __NIX_DARWIN_SET_ENVIRONMENT_DONE.
if [[ -z "${__ETC_PROFILE_NIX_SOURCED:-}" && -z "${__NIX_DARWIN_SET_ENVIRONMENT_DONE:-}" ]]; then
  for _nix_profile_script in \
    /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh \
    "${HOME}/.nix-profile/etc/profile.d/nix.sh"; do
    if [[ -r "${_nix_profile_script}" ]]; then
      . "${_nix_profile_script}"
      break
    fi
  done
  unset _nix_profile_script
fi

# home-manager's session variables. Nothing else sources them, because zsh is
# not configured through home-manager's programs.zsh module. The script guards
# itself against being sourced twice.
for _hm_vars in \
  "${HOME}/.nix-profile/etc/profile.d/hm-session-vars.sh" \
  "/etc/profiles/per-user/${USER}/etc/profile.d/hm-session-vars.sh"; do
  if [[ -r "${_hm_vars}" ]]; then
    . "${_hm_vars}"
    break
  fi
done
unset _hm_vars

typeset -U path
path=(
  "${HOME}/.nix-profile/bin"
  "/etc/profiles/per-user/${USER}/bin"
  "/run/current-system/sw/bin"
  "/nix/var/nix/profiles/default/bin"
  "${HOME}/.local/bin"
  "${HOME}/go/bin"
  "${CARGO_HOME}/bin"
  "${XDG_DATA_HOME}/npm/bin"
  # For non-interactive shells: `mise activate` only runs in interactive ones.
  "${XDG_DATA_HOME}/mise/shims"
  $path
)

# Rex sets REX_BIN_DIR in the environment of the shells it spawns
if [[ -n "${REX_BIN_DIR:-}" ]]; then
  path=( "${REX_BIN_DIR}" $path )
fi

# Untracked per-machine PATH changes, e.g. path=( /opt/local/bin $path ).
# Kept here rather than in .zshenv.local so that login shells re-apply them
# after path_helper too.
if [[ -r "${XDG_CONFIG_HOME:-${HOME}/.config}/zsh/path.zsh.local" ]]; then
  . "${XDG_CONFIG_HOME:-${HOME}/.config}/zsh/path.zsh.local"
fi

# Terminal descriptions (xterm-ghostty from home-manager, xterm-rex from
# `rex terminfo setup`) live in ~/.terminfo, which every ncurses searches, so
# TERMINFO_DIRS is deliberately left alone.
