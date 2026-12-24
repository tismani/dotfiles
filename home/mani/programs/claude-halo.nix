# `claude-halo`: Claude Code pointed at halo's llama-swap instead of
# Anthropic's API. llama-swap routes the Anthropic Messages endpoints
# (/v1/messages, /v1/messages/count_tokens) by the model in the request,
# and every halo chat server speaks that dialect — gufo natively,
# llama-server since llama.cpp's Anthropic Messages API — so this is only
# environment variables around the claude CLI. Off by default; enabled per
# host (nightfury, halo), like opencode.
{ pkgs, lib, config, ... }:

let
  inherit (import ../../../hosts/halo/chat-models.nix) qwen4;

  cfg = config.programs.claude-halo;

  # Same split as opencode.nix: nightfury goes through Caddy over Tailscale,
  # halo hits llama-swap on loopback. No /v1 suffix here: Claude Code
  # appends /v1/messages itself (the OpenAI SDK appends only
  # /chat/completions, which is why opencode's URL carries /v1).
  baseURL =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "https://llm.halo.tismani.com"
    else "http://127.0.0.1:9292";

  # Every tier on the one agent model, matching opencode's default. The
  # haiku tier matters: Claude Code sends background tasks (summaries,
  # classifications) there, and llama-swap swaps by model ID — pointing it
  # at the task model (Qwen3.6) would evict the session's model for every
  # background call, since Qwen3.6 is only resident beside Qwen Image.
  model = qwen4;
in
{
  options.programs.claude-halo.enable =
    lib.mkEnableOption "claude-halo, Claude Code against halo's llama-swap";

  config = lib.mkIf cfg.enable {
    home.packages = [
      (pkgs.writeShellScriptBin "claude-halo" ''
        export ANTHROPIC_BASE_URL="${baseURL}"
        # llama-swap and gufo ignore credentials; Claude Code only needs a
        # non-empty token so it skips the claude.ai login.
        export ANTHROPIC_AUTH_TOKEN="none"
        export ANTHROPIC_MODEL="${model}"
        export ANTHROPIC_DEFAULT_HAIKU_MODEL="${model}"
        export ANTHROPIC_DEFAULT_SONNET_MODEL="${model}"
        export ANTHROPIC_DEFAULT_OPUS_MODEL="${model}"
        # Claude Code doesn't recognize halo model IDs and would assume a 1M
        # window, mis-sizing auto-compaction; declare the x3 route's real
        # per-session context (its --context in hosts/halo/llm.nix) instead.
        # Overridable per launch for smaller-window models swapped in with
        # --model: CLAUDE_CODE_MAX_CONTEXT_TOKENS=262144 claude-halo ...
        export CLAUDE_CODE_MAX_CONTEXT_TOKENS="''${CLAUDE_CODE_MAX_CONTEXT_TOKENS:-524288}"
        # A cold swap can take minutes (llama-swap healthCheckTimeout is 30);
        # raise Claude Code's response-header timeout to match.
        export API_TIMEOUT_MS="1800000"
        exec ${lib.getExe pkgs.claude-code} "$@"
      '')
    ];
  };
}
