{ pkgs, lib, config, ... }:

let
  inherit (import ../../../hosts/halo/chat-models.nix) qwen4 chatModels;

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
    model = "halo/${qwen4}";
    provider.halo = {
      npm = "@ai-sdk/openai-compatible";
      name = "Halo (llama-swap)";
      # llama-swap is unauthenticated; the SDK only needs a non-empty key.
      options = { inherit baseURL; apiKey = "none"; };
      # opencode can't discover models from /v1/models.
      models = lib.genAttrs chatModels (name: { inherit name; });
    };
  };

  # Rosepine is an opencode 2 built-in theme. The stylix-generated theme
  # can't be used: its flat format predates opencode 2's base/light/dark
  # theme schema, and cli.json wants theme as { name = ...; } — a bare
  # string is silently ignored. Keep the tui mkForce (stylix's opencode
  # target still sets tui.theme, which opencode 2 ignores); drop once
  # stylix targets cli.
  programs.opencode.cli.theme.name = "rosepine";
  programs.opencode.tui = lib.mkForce { };

  # Session sidebar hidden, as set in the TUI. cli.json is force-
  # overwritten on every switch (below), so TUI-side tweaks don't survive
  # a rebuild — declarative prefs have to live here.
  programs.opencode.cli.session.sidebar = "hide";

  # OpenCode 2 rewrites cli.json whenever a setting changes in the TUI,
  # replacing the store symlink with a drifted regular file. flake.nix
  # sets home-manager.backupFileExtension = "backup", which moves such a
  # file aside once — but the next drift collides with the stale .backup
  # and activation aborts before changing anything. force skips that
  # collision check for this path; activation still moves the drifted
  # file to cli.json.backup (replacing the stale one) before linking.
  # Gated as a whole attrset, not at the leaf: a leaf-level mkIf would
  # still create the key, and on ajwa (module off → no source defined)
  # the empty entry fails evaluation.
  xdg.configFile = lib.mkIf config.programs.opencode.enable {
    "opencode/cli.json".force = true;
  };
}
