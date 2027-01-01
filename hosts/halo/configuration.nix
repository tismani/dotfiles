{ config, pkgs, lib, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./llm.nix
      ./openwebui.nix
      ./flatpak.nix
      ./desktop.nix
      ./power.nix
      ./caddy.nix
      ./monitoring.nix
    ];

  sops.defaultSopsFile = ../../secrets/halo.yaml;

  # opencode talks to llama-swap on loopback (home/mani/programs/opencode.nix).
  home-manager.users.mani.programs.opencode.enable = true;

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  services.fwupd.enable = true;

  networking.hostName = "halo"; # Define your hostname.

  # Enable networking
  networking.networkmanager.enable = true;

  # Two ISPs with FUP; `use-wifi`/`use-eth` swap which default route carries
  # traffic. Profiles are found by device type at runtime — no SSIDs in the
  # repo. Metrics 50/700 straddle NM's per-type autos (100/600): preferred
  # wins, both stay up for failover. Preferred is reactivated first so an
  # SSH blip on the last step is harmless.
  programs.fish = {
    shellAliases = {
      use-wifi = "net-pref wifi";
      use-eth = "net-pref eth";
    };
    interactiveShellInit = ''
      function net-pref --description "Flip the default route between ISPs (FUP juggling): net-pref wifi|eth"
          set -l target $argv[1]
          if not contains -- $target wifi eth
              echo "usage: net-pref (wifi|eth)" >&2
              return 1
          end

          # `nmcli -g` emits raw internal type names, not the human-readable ones
          set -l want 802-11-wireless
          set -l other 802-3-ethernet
          if test "$target" = eth
              set want 802-3-ethernet
              set other 802-11-wireless
          end

          # UUID:type pairs are colon-separated; neither contains a colon
          set -l pref
          set -l demote
          for line in (nmcli -g UUID,TYPE connection show --active)
              set -l f (string split -m 1 : -- $line)
              if test "$f[2]" = "$want"
                  set pref $f[1]
              else if test "$f[2]" = "$other"
                  set demote $f[1]
              end
          end

          if test -z "$pref"
              echo "net-pref: no active $target connection; connect it first" >&2
              return 1
          end

          nmcli connection modify uuid $pref ipv4.route-metric 50 ipv6.route-metric 50
          or begin
              echo "net-pref: failed to re-metric the $target profile" >&2
              return 1
          end
          if test -n "$demote"
              nmcli connection modify uuid $demote ipv4.route-metric 700 ipv6.route-metric 700
              or return 1
          end

          nmcli connection up uuid $pref
          or return 1
          if test -n "$demote"
              nmcli connection up uuid $demote
          end

          ip route show default
      end
    '';
  };

  # Set your time zone.
  time.timeZone = "Asia/Riyadh";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN";
    LC_IDENTIFICATION = "en_IN";
    LC_MEASUREMENT = "en_IN";
    LC_MONETARY = "en_IN";
    LC_NAME = "en_IN";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_IN";
    LC_TELEPHONE = "en_IN";
    LC_TIME = "en_IN";
  };


  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # niri (see desktop.nix) is off for now — GNOME only.
  desktop.niri.enable = false;

  # Because GNOME is enabled, stylix's NixOS qt target defaults the platform to
  # "gnome", which its own home-manager target rejects (only "qtct" is
  # supported) and which also sets the deprecated qt.platformTheme.name =
  # "gnome". Pin qtct here rather than in the home config: it propagates to
  # home-manager via stylix.homeManagerIntegration.followSystem, so it applies
  # whether or not the niri desktop module is enabled. Qt apps are then themed
  # by stylix through qt5ct/qt6ct instead of GNOME's adwaita platform theme.
  # mkForce because stylix's own NixOS module sets "gnome" at normal priority.
  stylix.targets.qt.platform = lib.mkForce "qtct";

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.mani = {
    isNormalUser = true;
    description = "mani";
    shell = pkgs.fish;
    # video + render give the lemonade/NPU service user GPU device access.
    extraGroups = [ "networkmanager" "wheel" "video" "render" ];
    # Rootless Podman needs subordinate IDs for container users and groups.
    subUidRanges = [{ startUid = 100000; count = 65536; }];
    subGidRanges = [{ startGid = 100000; count = 65536; }];
  };

  # Install firefox.
  programs.firefox.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  virtualisation.podman.enable = true;

  environment.systemPackages = with pkgs; [
    btop
    python3Packages.huggingface-hub # Hugging Face CLI (hf)
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    # Bitwarden is installed as a Flatpak instead (see flatpak.nix) — clipboard
    # copy is broken in the nixpkgs build.
  ];

  # Run Electron apps natively on Wayland instead of through XWayland; the
  # nixpkgs Electron wrappers only pass --ozone-platform-hint=auto when this is
  # set. Applies to VSCode, Postman and anything else Chromium-based, and buys
  # proper HiDPI scaling. Flatpaks don't see it — they carry their own wrappers.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # List services that you want to enable:

  # Use the regular OpenSSH daemon for remote access.
  services.openssh = {
    enable = true;
    settings = {
      AllowUsers = [ "mani" ];
      PermitRootLogin = "no";
      PasswordAuthentication = true; # Temporary until mani has an authorized key.
      KbdInteractiveAuthentication = false;
    };
  };

  services.tailscale = {
    enable = true;
    # Tailscale SSH: on the tailnet IP, port 22 is answered by tailscaled, not
    # OpenSSH, and authorised by the tailnet policy's "ssh" section. It was
    # first enabled by hand (`tailscale up --ssh`); declared here so a fresh
    # install keeps it. Applied by tailscaled-set.service on each switch.
    extraSetFlags = [ "--ssh" ];
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
