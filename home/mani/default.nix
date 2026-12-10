{ pkgs, lib, ... }: {

  home.username = "mani";
  home.homeDirectory = lib.mkDefault "/home/mani"; # override per-host
  home.stateVersion = "24.11";
  # The Linux-only desktop (niri + noctalia) is imported per-host from
  # hosts/halo/desktop.nix, so nightfury (darwin) never evaluates it.
  imports = [ ./programs ];

  home.packages = with pkgs; [
    neovim
    python3
  ];

  programs.git = {
    enable = true;
    settings.user = {
	    name = "mani";
      email = "tismani@protonmail.com";
    };
    # SSH commit signing with the GitHub key (also registered on GitHub as a
    # signing key, for the Verified badge). Points at the private key file, so
    # it works without an agent; ssh-keygen -Y sign accepts either half.
    signing = {
      format = "ssh";
      key = "~/.ssh/github.key";
      signByDefault = true;
    };
    # Lets `git log --show-signature` verify our own signatures locally.
    settings.gpg.ssh.allowedSignersFile = "~/.ssh/allowed_signers";
  };

  home.file.".ssh/allowed_signers".text =
    "tismani@protonmail.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGKFHtlCJMjKwqtK2xqN/WUB/Wf28d62w0dnTqC5zpe7\n";

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # We don't use rofi, but stylix's rofi target still sets the renamed
  # programs.rofi.font, which triggers a rename warning on every eval.
  stylix.targets.rofi.enable = false;

  programs.home-manager.enable = true;
}
