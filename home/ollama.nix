{ config, lib, pkgs, ... }:
let
  # The model claude-local asks for. Pull it once with `ollama pull <model>`.
  # It follows the MLX option because on Apple silicon the plain tag is an MLX
  # build, which nixpkgs' Ollama can neither pull nor run without the runtime
  # added below. The q4_K_M tag is the GGUF build, which it runs as it is.
  model =
    if config.dotfiles.ollama.mlx.enable then "qwen4:35b-a3b" else "qwen4:35b-a3b-q4_K_M";
  # Ollama's context window, in tokens; the server and claude-local share it.
  contextLength = "64000";

  # Claude Code pointed at the local Ollama server, for this process only;
  # plain `claude` keeps its usual account and models. claude itself is not
  # from Nix, so it is found on PATH.
  claudeLocal = pkgs.writeShellApplication {
    name = "claude-local";
    text = ''
      export ANTHROPIC_BASE_URL=http://localhost:11434
      export ANTHROPIC_AUTH_TOKEN=ollama
      export ANTHROPIC_API_KEY=""
      # Claude Code sends background requests to the haiku model and resolves
      # the opus, sonnet and fable aliases (used by subagents and opusplan)
      # through these variables. Without them it would ask Ollama for Claude
      # model names it doesn't have.
      export ANTHROPIC_DEFAULT_HAIKU_MODEL=${model}
      export ANTHROPIC_DEFAULT_SONNET_MODEL=${model}
      export ANTHROPIC_DEFAULT_OPUS_MODEL=${model}
      export ANTHROPIC_DEFAULT_FABLE_MODEL=${model}
      export CLAUDE_CODE_SUBAGENT_MODEL=${model}
      # Claude Code assumes a 1M window for a model ID it doesn't recognise;
      # match the server's OLLAMA_CONTEXT_LENGTH so it compacts in time.
      export CLAUDE_CODE_MAX_CONTEXT_TOKENS=${contextLength}
      exec claude --model ${model} "$@"
    '';
  };

  # Ollama with its MLX engine. nixpkgs builds it with no MLX backend, but
  # the binary still has the MLX runner and dlopens the runtime at startup
  # from lib/ollama/mlx_metal_v{3,4} beside itself. That runtime includes
  # precompiled Metal shaders (mlx.metallib), which need Apple's `metal`
  # compiler from full Xcode and so cannot be built here. Take them from
  # upstream's own release of the same version instead.
  #
  # The URL follows base.version, so a nixpkgs bump changes it and the
  # pinned hash below fails the build until updated. To update, take the
  # new hash for ollama-darwin.tgz from the release's sha256sum.txt and
  # convert it with `nix hash convert --hash-algo sha256 <hex>`.
  ollamaMlx =
    let
      base = pkgs.ollama;
      upstream = pkgs.fetchurl {
        url = "https://github.com/ollama/ollama/releases/download/v${base.version}/ollama-darwin.tgz";
        hash = "sha256-UtF6DkYRuZjDCqtDc2GpNQPgqdDJ3Ino9+7CF5SqoEI=";
      };
    in
    # Copied, not symlinked: Go resolves its own executable's path, so a
    # symlinked bin/ollama (symlinkJoin) would look for the runtime beside
    # the original store path and miss it. OLLAMA_LIBRARY_PATH is not read.
    pkgs.runCommand "ollama-${base.version}-mlx"
      {
        inherit (base) meta;
        passthru = { inherit (base) version; };
      }
      ''
        mkdir -p $out
        cp -R ${base}/. $out/
        chmod -R u+w $out
        tar -xzf ${upstream} -C $out/lib/ollama \
          mlx_metal_v3 mlx_metal_v4 \
          MLX_LICENSE MLX_C_LICENSE XGRAMMAR_LICENSE XGRAMMAR_NOTICE
        test -f $out/lib/ollama/mlx_metal_v3/mlx.metallib
        test -f $out/lib/ollama/mlx_metal_v4/mlx.metallib
        test -f $out/bin/ollama && test ! -L $out/bin/ollama
      '';
in
{
  # Off by default; turn it on in ~/dotfiles/home.local.nix with
  #   { dotfiles.ollama.enable = true; }
  options.dotfiles.ollama.enable = lib.mkEnableOption ''
    Ollama, run as a launchd agent, and the claude-local command that runs
    Claude Code against it (macOS; ignored elsewhere)'';

  # Needs dotfiles.ollama.enable; adds the MLX engine and switches claude-local
  # from the GGUF build of the model to the MLX build.
  options.dotfiles.ollama.mlx.enable = lib.mkEnableOption ''
    Ollama's MLX engine, with the runtime taken from upstream's macOS release
    (Apple silicon; ignored elsewhere)'';

  # The guard keeps a Mac's Linux configurations evaluating (see containers.nix).
  config = lib.mkIf (config.dotfiles.ollama.enable && pkgs.stdenv.hostPlatform.isDarwin) {
    # Listens on the default 127.0.0.1:11434.
    services.ollama = {
      enable = true;
      package = lib.mkIf config.dotfiles.ollama.mlx.enable ollamaMlx;
      environmentVariables.OLLAMA_CONTEXT_LENGTH = contextLength;
    };

    home.packages = [ claudeLocal ];
  };
}
