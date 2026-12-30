{ pkgs, lib, ... }:

{
  programs.herdr = {
    enable = true;

    settings = {
      # home-manager generates config.toml as a read-only store symlink, so
      # herdr's attempt to persist "onboarding = false" after first-run setup
      # silently fails and the onboarding shows on every start. Declare it.
      onboarding = false;

      # Stylix has no herdr target, so the theme is set by hand: herdr's
      # "rose-pine" built-in, darkened to a richer variant of the same base16
      # palette used system-wide (modules/common/stylix.nix, base00 #191724).
      theme = {
        name = "rose-pine";

        # A darker take on rosé pine. panel_bg was "reset" (transparent, so
        # stylix's terminal opacity showed through), but that reads washed out
        # over the wallpaper; a solid background ~20% darker than rosé pine's
        # base gives a deeper canvas. The 0.9.x sidebar paints the focused row
        # with active_row_bg and the navigate cursor with selection_bg (normal
        # rows get no fill), and surface0 is the tab-bar/settings background —
        # all darkened to sit on the new panel. Text and the iris accent stay
        # at the rosé pine values for readability.
        custom.panel_bg = "#14121d";      # base #191724, ~20% darker
        custom.surface0 = "#1a1826";      # tab bar / settings background
        custom.active_row_bg = "#221f33"; # focused row
        custom.selection_bg = "#332f47";  # navigate cursor
      };

      # nightfury's macOS login shell is still zsh — nix-darwin only manages
      # UserShell for users in `knownUsers` and warns against adding the admin
      # user — and herdr spawns panes with $SHELL otherwise. Pin fish so panes
      # match kitty/Terminal.app, which force it explicitly too. halo/ajwa
      # already have fish as their login shell; this keeps all hosts identical.
      # Absolute store path, not the bare name: herdr can be started from a
      # context with a minimal PATH (a GUI-launched terminal inherits
      # launchd's, not the login shell's), and must not need to resolve
      # "fish" on PATH when it starts the server itself. fish is a system
      # package on all three hosts, and this config is rewritten on every
      # switch.
      terminal.default_shell = lib.getExe pkgs.fish;

      # Equivalent of tmux's split-window -c "#{pane_current_path}": new panes,
      # tabs and workspaces inherit the current directory.
      terminal.new_cwd = "follow";

      # nixpkgs owns the version, so silence the built-in updater rather than
      # be nagged about releases `herdr update` cannot install into the store.
      update.version_check = false;

      # Replaces the resurrect + continuum plugin pair. herdr runs a background
      # server, so panes survive detach and reboot on their own.
      session.resume_agents_on_restore = true;

      keys = {
        prefix = "ctrl+a";
        detach = "prefix+d";

        # Splits keep the tmux mnemonics: | is side-by-side, - is stacked.
        split_vertical = "prefix+|";
        split_horizontal = "prefix+-";

        # prefix+m is the old tmux binding; prefix+z is herdr's default.
        zoom = [ "prefix+m" "prefix+z" ];

        copy_mode = "prefix+[";
        last_pane = "prefix+a";
      };

      ui = {
        mouse_capture = true;
        copy_on_select = true;

        # tmux created windows instantly; skip herdr's name prompt to match.
        prompt_new_tab_name = false;
        hide_tab_bar_when_single_tab = true;

        # Route agent state changes to macOS/Linux notifications rather than
        # in-app toasts, since the point is noticing a blocked agent while
        # herdr is in the background.
        toast.delivery = "system";
      };
    };
  };
}
