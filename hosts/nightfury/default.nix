{ config, lib, pkgs, inputs, ... }: {

  networking.hostName = "nightfury";
  nixpkgs.hostPlatform = "aarch64-darwin";
  system.primaryUser = "mani";

  # TouchID for sudo authentication (reattach makes it work inside a
  # multiplexer session, i.e. herdr panes)
  security.pam.services.sudo_local = {
    touchIdAuth = true;
    reattach = true;
  };

  system.defaults = {
    dock = {
      autohide = true;
      show-recents = false;
      launchanim = false;
      tilesize = 36;
      minimize-to-application = true;
      mineffect = "scale";
    };
    finder.AppleShowAllExtensions = true;
    finder.FXPreferredViewStyle = "clmv"; # column view
    trackpad.Clicking = true;
    trackpad.TrackpadRightClick = true; # Optional: enables two-finger tap for right click
    NSGlobalDomain."com.apple.mouse.tapBehavior" = 1;
    NSGlobalDomain.KeyRepeat = 2;
    NSGlobalDomain.ApplePressAndHoldEnabled = false;
    NSGlobalDomain.AppleICUForce24HourTime = true;
    NSGlobalDomain.NSNavPanelExpandedStateForSaveMode = true;
    NSGlobalDomain.NSNavPanelExpandedStateForSaveMode2 = true;
    NSGlobalDomain.PMPrintingExpandedStateForPrint = true;
    NSGlobalDomain.PMPrintingExpandedStateForPrint2 = true;
    NSGlobalDomain.NSDocumentSaveNewDocumentsToCloud = false;
    menuExtraClock = {
      Show24Hour = true;
      ShowAMPM = false;
    };
  };

  system.keyboard = {
    enableKeyMapping = true;
    userKeyMapping = [
      {
        # Caps Lock → Left Control
        HIDKeyboardModifierMappingSrc = 30064771129;  # 0x700000039
        HIDKeyboardModifierMappingDst = 30064771296;  # 0x7000000E0
      }
      {
        # Left Control → Caps Lock
        HIDKeyboardModifierMappingSrc = 30064771296;  # 0x7000000E0
        HIDKeyboardModifierMappingDst = 30064771129;  # 0x700000039
      }
    ];
  };

  system.defaults.CustomUserPreferences = {
    # ISO 8601 dates (2026-07-29) system-wide. This is the key System Settings'
    # "Date format" customisation writes; nix-darwin has no typed option for it
    # (only AppleICUForce24HourTime above), hence the escape hatch.
    #
    # Keys 1-4 are the ICU short/medium/long/full date styles. Applies to Cocoa
    # apps — Finder, Mail, the menu bar, Safari's UI. Browsers that ship their
    # own ICU (Chrome, Vivaldi, Firefox) format *page* content from their own
    # UI language instead and are not affected by this.
    "NSGlobalDomain".AppleICUDateFormatStrings = {
      "1" = "y-MM-dd";
      "2" = "y-MM-dd";
      "3" = "y-MM-dd";
      "4" = "EEEE, y-MM-dd";
    };

    "com.apple.finder" = {
      ShowExternalHardDrivesOnDesktop = true;
      ShowHardDrivesOnDesktop = false;
      ShowMountedServersOnDesktop = false;
      ShowRemovableMediaOnDesktop = true;
      _FXSortFoldersFirst = true;
      # search the current folder by default
      FXDefaultSearchScope = "SCcf";
      DisableAllAnimations = true;
      NewWindowTarget = "PfDe";
      NewWindowTargetPath = "file:///Users/mani/Desktop/";
      FXEnableExtensionChangeWarning = false;
      ShowStatusBar = true;
      ShowPathbar = true;
      WarnOnEmptyTrash = false;
    };
    "com.apple.desktopservices" = {
      # Avoid creating .DS_Store files on network or USB volumes
      DSDontWriteNetworkStores = true;
      DSDontWriteUSBStores = true;
    };
    "com.apple.HIToolbox" = {
      # Completely disable Caps Lock functionality
      AppleFnUsageType = 1; # Enable Fn key functionality
      AppleKeyboardUIMode = 3;
    };

    "com.apple.ActivityMonitor" = {
      OpenMainWindow = true;
      IconType = 5;
      SortColumn = "CPUUsage";
      SortDirection = 0;
    };
    "com.apple.Safari" = {
      # Privacy: don’t send search queries to Apple
      UniversalSearchEnabled = false;
      SuppressSearchSuggestions = true;
    };
    "com.apple.AdLib" = {
      allowApplePersonalizedAdvertising = false;
    };
    "com.apple.SoftwareUpdate" = {
      AutomaticCheckEnabled = true;
      # Check for software updates daily, not just once per week
      ScheduleFrequency = 1;
      # Download newly available updates in background
      AutomaticDownload = 1;
      # Install System data files & security updates
      CriticalUpdateInstall = 1;
    };
    "com.apple.TimeMachine".DoNotOfferNewDisksForBackup = true;
    # Prevent Photos from opening automatically when devices are plugged in
    "com.apple.ImageCapture".disableHotPlug = true;
    # Turn on app auto-update
    "com.apple.commerce".AutoUpdate = true;
    "com.google.Chrome" = {
      DisablePrintPreview = true;
    };
  };

  environment.systemPackages = with pkgs; [
    mas
    nixos-rebuild # deploy halo remotely
  ];

  # nix-darwin's /etc/zprofile does not run macOS's path_helper, so
  # /etc/paths.d/homebrew is never read and brew-installed binaries (omp, and
  # brew itself) are invisible to both zsh and fish. Add the prefix here so
  # both shells get it from one place. mkAfter appends, keeping nix ahead of
  # homebrew on the PATH so a formula cannot shadow a nix package.
  environment.systemPath = lib.mkAfter [ "/opt/homebrew/bin" ];

  homebrew = {
    enable = true;
    onActivation = {
      cleanup = "zap";
      autoUpdate = true;
      upgrade = true;
    };
    global.autoUpdate = true;

    casks = [
     	"firefox"
      "google-chrome"
      "vivaldi"
      "kitty"
     	"wezterm"
     	"tinycast"
     	"octarine"
      "stats"
      "vorssaint"
      "protonvpn"
      "warp"
      "vlc"
      "claude"
      "chatgpt"
      "bettertouchtool"
      "coconutbattery"
      "naps2"
      "voiceink"
      "wifiman"
      "synology-drive"
      "docker-desktop" # virtualisation.docker.enable is not available on nix-darwin
      "codex"
      "unsloth"
      "rex-app"
      # GUI Herdr; the TUI in home/mani/programs/herdr.nix coexists (separate
      # config dirs). The cask declares auto_updates: the app self-updates and
      # brew skips it on upgrade.
      "herdr-app"
    ];

    # Homebrew refuses to load formulae from third-party taps unless the tap
    # is trusted, since a tap can run arbitrary Ruby at install time.
    # trusted = true renders `trusted: true` into the Brewfile entry, which is
    # the declarative equivalent of running `brew trust can1357/tap`.
    taps = [
      {
        name = "can1357/tap";
        trusted = true;
      }
      {
        name = "netbirdio/tap";
        trusted = true;
      }
    ];

    brews = [
      # OMP coding agent. A formula, not a cask: the tap ships a prebuilt
      # binary, so this is a download rather than a build.
      "omp"
      "netbirdio/tap/netbird"
    ];

    masApps = {
      "Amphetamine" = 937984704;
      "Bitwarden" = 1352778147;
      "rCmd" = 1596283165;
      "Tailscale" = 1475387142;
      "The Unarchiver" = 425424353;
      "Snippety" = 1530751461;
      "FE File Explorer Pro" = 1466198841;
      "WhatsApp Messenger" = 310633997;
      "uBlock Origin Lite" = 6745342698;
      "Infuse" = 1136220934;
      "Parachute Backup"= 6748614170;
      "Termix - Remote Access" = 6752672071;
    };
  };

  users.users.mani = {
    home = "/Users/mani";
  };
  home-manager.users.mani.home.homeDirectory = lib.mkForce "/Users/mani";
  home-manager.users.mani.programs.opencode.enable = true;
  home-manager.users.mani.programs.claude-halo.enable = true;

  # Terminal stores fonts as archived NSFont objects, so a plain FontSize
  # preference has no effect. Preserve the profiles and resize their fonts.
  home-manager.users.mani.home.activation.terminalPreferences =
    {
      after = [ "writeBoundary" ];
      before = [];
      data = ''
      run ${pkgs.python3}/bin/python3 <<'PY'
      import plistlib
      import subprocess

      domain = "com.apple.Terminal"
      result = subprocess.run(
          ["/usr/bin/defaults", "export", domain, "-"],
          capture_output=True, check=False,
      )
      prefs = plistlib.loads(result.stdout) if result.returncode == 0 else {}
      prefs["Shell"] = "/run/current-system/sw/bin/fish"
      profiles = prefs.setdefault("Window Settings", {})
      for key in ("Default Window Settings", "Startup Window Settings"):
          name = prefs.setdefault(key, "Basic")
          profile = profiles.setdefault(name, {"name": name, "type": "Window Settings"})
          if "Font" in profile:
              font = plistlib.loads(profile["Font"])
          else:
              font = {
                  "$version": 100000, "$archiver": "NSKeyedArchiver",
                  "$top": {"root": plistlib.UID(1)},
                  "$objects": ["$null", {
                      "NSName": plistlib.UID(2), "NSSize": 13.0,
                      "NSfFlags": 16, "$class": plistlib.UID(3),
                  }, "Menlo-Regular", {
                      "$classname": "NSFont", "$classes": ["NSFont", "NSObject"],
                  }],
              }
          for obj in font["$objects"]:
              if isinstance(obj, dict) and "NSSize" in obj:
                  obj["NSSize"] = float(${toString config.stylix.fonts.sizes.terminal})
          profile["Font"] = plistlib.dumps(font, fmt=plistlib.FMT_BINARY)
      subprocess.run(
          ["/usr/bin/defaults", "import", domain, "-"],
          input=plistlib.dumps(prefs), check=True,
      )
      PY
      '';
    };

  system.stateVersion = 5;
}
