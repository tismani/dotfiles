{ pkgs, ... }:

{
  programs.kitty = {
    enable = true;
    # Use Homebrew's signed macOS app to help preserve privacy permissions across updates; Home Manager manages settings.
    package = if pkgs.stdenv.hostPlatform.isDarwin then null else pkgs.kitty;

    # Font (FiraCode Nerd Font Mono @ 13) and background opacity are set by
    # stylix — see modules/common/stylix.nix (fonts.sizes.terminal /
    # opacity.terminal). Colours come from the stylix Rosé Pine theme.

    keybindings = {
      "ctrl+c" = "copy_or_interrupt";
      "ctrl+equal" = "change_font_size all +1.0";
      "ctrl+minus" = "change_font_size all -1.0";
      "ctrl+0" = "change_font_size all 0";
    };

    settings = {
      cursor_shape = "beam";
      cursor_trail = 1;
      cursor_trail_color = "#c4a7e7"; # Rosé Pine iris

      window_margin_width = "21";

      background_blur = 1;

      copy_on_select = "yes";
      strip_trailing_spaces = "smart";
      confirm_os_window_close = 0;

      # Plain fish while testing the Herdr GUI app (herdr-app cask on
      # nightfury). To open herdr on start instead: shell =
      # lib.getExe config.programs.herdr.package, re-adding lib/config to the
      # module args — the absolute store path because a GUI-launched kitty
      # only gets launchd's minimal PATH on macOS.
      shell = "/run/current-system/sw/bin/fish";
    };

    # Colours come from stylix (Rosé Pine). Font/opacity above are explicit and
    # take precedence over stylix's defaults.

    # Right-click pastes from clipboard (mouse_map isn't exposed as a HM
    # option, so it goes in raw config).
    extraConfig = ''
      mouse_map right press ungrabbed paste_from_clipboard
    '';
  };
}
