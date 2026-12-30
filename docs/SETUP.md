# Setup

The same configuration serves every machine. Nothing in the repo names a
machine or a user. What differs between machines lives in untracked `.local`
files beside the files they extend.

## Requirements

- Nix, installed with Determinate's installer (macOS or Linux).
- This repo checked out at `~/dotfiles`. The `nvim` and `zsh` links in
  `home/default.nix` point there.
- `USER` and `HOME` set. Some containers leave `USER` unset; `hms` fills it in.

## Switching

`flake.nix` has one standalone home-manager configuration per platform:
`aarch64-darwin`, `aarch64-linux` and `x86_64-linux`. Username and home
directory come from the environment, so every switch needs `--impure`.

### Coming from the dotbot layout

Machines set up before the flake (the old `install` script) have dotbot's
links: `~/.zshenv` and whole directories under `~/.config` pointing into
`~/dotfiles`, possibly through its resolved path if `~/dotfiles` is itself a
symlink. home-manager refuses to replace them, so remove them first, and
move git's local file to its new name and place. Run this in a plain shell
(`/bin/zsh -f`), right before the first switch, because it takes away the zsh
configuration until the switch puts it back. The snippet is zsh; it removes
only links into the checkout and reports any others it leaves:

    dots=${${:-$HOME/dotfiles}:A}
    for link in ~/.zshenv ~/.config/{atuin,bat,ghostty,git,npm,nvim,psql,ripgrep,tmux,zsh}; do
      [[ -L $link ]] || continue
      target=$(readlink "$link")
      # Resolved path for live links; the literal target for dangling ones (tmux/).
      if [[ ${link:A} == $dots/* || $target == ($HOME/dotfiles|$dots)/* ]]; then
        rm "$link"
      else
        print "kept, not a dotfiles link: $link -> $target"
      fi
    done
    mkdir -p ~/.config/git
    [[ -f ~/dotfiles/git/.gitconfig.local ]] &&
      mv ~/dotfiles/git/.gitconfig.local ~/.config/git/config.local

Also move `~/.zshrc.user`, if there is one, to `~/dotfiles/zsh/.zshrc.local`.
Extra PATH entries go in `zsh/path.zsh.local`.

### First switch

First time, before `home-manager` is installed. `--inputs-from` runs the
home-manager version pinned in `flake.lock`:

    nix run --inputs-from ~/dotfiles home-manager -- switch --impure -b hm-backup \
      --flake ~/dotfiles#$(nix eval --impure --raw --expr builtins.currentSystem)

After that, `hms` in zsh runs the same command.

There is no nix-darwin: every machine, Mac or Linux, uses standalone
home-manager. Touch ID for sudo is a one-time system step:

    sudo sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local

## Per-machine files (untracked)

| Extends | Local file | Holds |
|---|---|---|
| `flake.nix` / `home/` | `~/dotfiles/home.local.nix` | home-manager options for this machine |
| `zsh/path.zsh` | `zsh/path.zsh.local` | extra PATH entries, e.g. `path=( /opt/local/bin $path )` |
| `zsh/.zshenv` | `zsh/.zshenv.local` | env vars, credentials |
| `zsh/.zshrc` | `zsh/.zshrc.local` | aliases, functions, `PROMPT_HOST_COLOR` |
| `git/config` | `~/.config/git/config.local` | `user.email`, signing, work settings |
| `ghostty/config` | `ghostty/config.local` | fonts, window settings |
| `nvim/` | `nvim/lua/pizza/local.lua` | a lazy.nvim spec; return `{}` if only setting options |
| `ssh/config` | `~/.ssh/config` | hosts; must start with `Include ~/.config/ssh/config` |

Put PATH changes in `path.zsh.local`, not `.zshenv.local`. On macOS,
`/etc/zprofile` runs `path_helper` in login shells and reorders PATH. `.zprofile`
then re-applies `path.zsh` and its local file, but not `.zshenv.local`.

`.gitignore` covers all of them. Git also still reads the old name,
`~/.config/git/.gitconfig.local`. Rename it to `config.local` on each machine.
`~/.zshrc.user` is no longer read: move its contents to `zsh/.zshrc.local`.

### home.local.nix

Docker, Colima, Nix garbage collection, OmniWM and Ollama are off unless a
machine turns them on:

    {
      dotfiles.colima.enable = true;     # Colima as a launchd agent (macOS)
      dotfiles.dockerCli.enable = true;  # docker CLI + credential helpers, not Docker Desktop
      dotfiles.nixGc.enable = true;      # weekly Nix garbage collection (macOS and Linux)
      dotfiles.omniwm.enable = true;     # OmniWM tiling window manager (Apple silicon macOS)
      dotfiles.ollama.enable = true;     # Ollama as a launchd agent, plus claude-local (macOS)
      dotfiles.ollama.mlx.enable = true; # MLX engine and model for Ollama (Apple silicon macOS)
    }

- Sancerre: all on.
- Work MacBook: none. Colima is managed there. Turn on only `dockerCli`
  if the managed install lacks the docker command.
- Linux VMs and containers: none.

`dotfiles.nixGc.enable` runs `nix-collect-garbage` every Monday at 00:00. It
keeps whatever a profile, a `result` link or a running process still needs, which
includes every home-manager generation, so rolling back still works. Everything
else is deleted, and downloaded or built again when next needed.

- macOS: the launchd agent `org.nix-community.home.nix-gc`. If the Mac is asleep
  at that time it runs on waking; if it is shut down or you are logged out, that
  week is skipped. It keeps no log; see its run count and last exit code with
  `launchctl print gui/$UID/org.nix-community.home.nix-gc`.
- Linux: the systemd user timer `nix-gc.timer`, which starts `nix-gc.service`. A
  missed run happens as soon as the timer next starts. User timers stop at logout
  unless lingering is on (`loginctl enable-linger`). Check it with
  `systemctl --user list-timers nix-gc.timer`.

OmniWM starts as a launchd agent at the first switch. Grant it Accessibility and
Input Monitoring in System Settings > Privacy & Security. Leave its own "Start at
Login" off, since launchd already starts it. Its settings are not in this repo:
change them in the app, which saves them to `~/.config/omniwm/settings.luau`.

Ollama starts as a launchd agent at the first switch, listening only on
`127.0.0.1:11434` with a 64000-token context window. The `claude-local` command
runs Claude Code against it; plain `claude` is unchanged. With
`dotfiles.ollama.enable` alone it uses the GGUF build of the model. Pull that
once (about 36 GB) before the first run:

    ollama pull qwen4:35b-a3b-q4_K_M

On Apple silicon, adding `dotfiles.ollama.mlx.enable = true;` makes it use the
MLX build instead, which was somewhat faster in our own test. Pull that one
(also about 36 GB):

    ollama pull qwen4:35b-a3b

nixpkgs' Ollama has no MLX runtime, so the option adds the one from upstream's
release, pinned by hash. A nixpkgs bump of Ollama therefore fails the build until
the hash in `home/ollama.nix` is updated.

## Claude Code skills

`claude/skills/` holds personal skills, each linked into `~/.claude/skills` by
`home/default.nix`. The links point into the checkout, so an edit takes effect
without a switch, and a branch checked out in `~/dotfiles` changes the skill for
every session.

If `~/.claude/skills/<name>` already exists as a folder, move it out of
`~/.claude/skills` before the first switch. The backup that `hms` would make
beside it would load as a second copy of the skill.

`coordinator` needs `gh`, `jq` and Rex. Its tests are in `evals/`, in the layout
`claude plugin eval` reads. `evals/sandbox.py CASE DIR` builds the toy project a
test runs in, with stand-ins for `gh` and `rex`.

## Terminal type (Rex, libghostty)

- home-manager installs `xterm-ghostty` into `~/.terminfo`, one file at a time.
- Rex installs its own `xterm-rex` entry. Run `rex terminfo setup` once per
  account on each Mac, and on any Linux machine that runs a Rex server
  (pomerol). For machines you reach over SSH, run
  `rex terminfo host install <host>`. That record stays in `~/.config/rex`.
- `ssh/config` sends `COLORTERM`, `TERM_PROGRAM` and `TERM_PROGRAM_VERSION`.
  Each server must accept them in its sshd config:

      AcceptEnv COLORTERM TERM_PROGRAM TERM_PROGRAM_VERSION

  For a container, pass them with `docker exec -e`, or `remoteEnv` in a dev
  container.
- A `SetEnv TERM=...` line in `~/.ssh/config` overrides all of this for that host.

## Leaving nix-darwin

Sancerre used nix-darwin until 2026-12-24. On a Mac moving off it:

1. Create `home.local.nix` first, if the Mac needs Colima or the docker CLI.
2. Uninstall: `sudo nix run nix-darwin#darwin-uninstaller`. This removes the
   packages it kept in `/etc/profiles`, so shell tools vanish until step 4.
3. Restart the Nix daemon, which may still point at nix-darwin's deleted
   certificate bundle: `sudo launchctl kickstart -k system/org.nixos.nix-daemon`.
4. Run the first-time switch above.
5. Restore Touch ID for sudo (above).

Shells started by programs that were running before the uninstall (such as the
Rex server) inherit nix-darwin's variables; `zsh/path.zsh` clears them.
