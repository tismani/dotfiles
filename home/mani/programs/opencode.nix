{ pkgs, lib, ... }:

let
  inherit (import ../../../hosts/halo/chat-models.nix) gemma chatModels;

  # nightfury goes through Caddy over Tailscale (hosts/halo/caddy.nix), like
  # OMP; on halo itself, hit llama-swap on loopback so it works without
  # Tailscale. Only enabled on these two hosts, so isDarwin picks between them.
  baseURL =
    if pkgs.stdenv.hostPlatform.isDarwin
    then "https://llm.halo.tismani.com/v1"
    else "http://127.0.0.1:9292/v1";
in
{
  # Off by default; enabled per host (nightfury, halo), not on ajwa.
  programs.opencode.settings = {
    model = "halo/${gemma}";
    provider.halo = {
      npm = "@ai-sdk/openai-compatible";
      name = "Halo (llama-swap)";
      # llama-swap is unauthenticated; the SDK only needs a non-empty key.
      options = { inherit baseURL; apiKey = "none"; };
      # opencode can't discover models from /v1/models.
      models = lib.genAttrs chatModels (name: { inherit name; });
    };
  };

  # Stylix's opencode target still sets the theme in tui.json, which
  # OpenCode 2 ignores (and home-manager warns about); point cli.json at the
  # stylix theme it generates instead. Drop once stylix targets cli.
  programs.opencode.cli.theme = "stylix";
  programs.opencode.tui = lib.mkForce { };
}
