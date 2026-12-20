# System-wide Rosé Pine theme via stylix. Shared by every host (NixOS + darwin).
#
# Only cross-platform settings live here. Anything Linux-only (cursor theme,
# desktop targets) is set in the host that needs it. Because home-manager is a
# system module, stylix propagates these into our home config automatically, so
# kitty, helix, bat, fish, starship, GTK, etc. all get themed from here.
# (herdr has no stylix target; its theme is set in home/mani/programs/herdr.nix.)
{ pkgs, ... }:

{
  stylix = {
    enable = true;

    # Stylix master still reports release 26.11 while nixpkgs/home-manager/
    # nix-darwin unstable are 27.05, so every build warns about a version
    # mismatch. All inputs track unstable on purpose; drop this once stylix
    # bumps its release.
    enableReleaseChecks = false;

    # Rosé Pine base16 palette from the tinted-theming collection. Setting this
    # explicitly means stylix does not need a wallpaper to derive colors.
    base16Scheme = "${pkgs.base16-schemes}/share/themes/rose-pine.yaml";
    polarity = "dark";

    fonts = {
      monospace = {
        package = pkgs.nerd-fonts.fira-code;
        name = "FiraCode Nerd Font Mono";
      };
      sansSerif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Sans";
      };
      serif = {
        package = pkgs.dejavu_fonts;
        name = "DejaVu Serif";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };

      # Preserve the terminal font size we used before stylix.
      sizes.terminal = 13;
    };

    # Semi-transparent terminal background (kitty had background_opacity 0.9).
    opacity.terminal = 0.9;
  };

  # Stylix's river target still sets home-manager's renamed
  # `wayland.windowManager.river.settings` (now `river-classic`), which warns
  # on every build. We don't use river; disable the target to silence it.
  home-manager.sharedModules = [{ stylix.targets.river.enable = false; }];
}
