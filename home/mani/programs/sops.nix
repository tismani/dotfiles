{ config, lib, pkgs, ... }:

let
  home = config.home.homeDirectory;

  # Every SSH private key, decrypted to ~/.ssh/<name>.key. ssh.nix points each
  # Host at these; the public halves are home.file entries there. Each name
  # must exist in secrets/ssh.yaml, or decryption fails as a whole.
  sshKeys = [ "hostinger" "halo" "github" "trex" ];
in {
  sops = {
    defaultSopsFile = ../../../secrets/ssh.yaml;

    # User-level age key, not the host key: home-manager's sops runs as mani,
    # who can't read the root-only /etc/ssh/ssh_host_ed25519_key. nightfury
    # reuses the admin key at sops' macOS default path; halo/ajwa each have
    # their own (see docs/secrets.md).
    age.keyFile =
      if pkgs.stdenv.hostPlatform.isDarwin
      then "${home}/Library/Application Support/sops/age/keys.txt"
      else "${config.xdg.configHome}/sops/age/keys.txt";

    secrets = lib.genAttrs sshKeys (name: {
      path = "${home}/.ssh/${name}.key";
      mode = "0400";
    });
  };
}
