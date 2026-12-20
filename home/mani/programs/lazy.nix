{ pkgs, ... }:

{
  programs.lazydocker = {
    enable = true;
    # Rosé Pine, hand-matched like herdr; stylix has no lazydocker target.
    # Colours mirror the same base16 roles as before (accent, base03, base02).
    settings.gui.theme = {
      activeBorderColor = [ "#c4a7e7" "bold" ];
      inactiveBorderColor = [ "#6e6a86" ];
      selectedLineBgColor = [ "#26233a" ];
    };
  };

  # Themed by stylix's lazygit target.
  programs.lazygit.enable = true;
}
