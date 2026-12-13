{ ... }:

{
  # Public halves. The private keys are sops secrets (secrets/ssh.yaml),
  # decrypted to ~/.ssh/<name>.key by ./sops.nix.
  home.file.".ssh/halo.pub".text = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGrXTBSu8Qc25QC+4Y5Lk0mwzOlF9xTZBCKqjhpFYSRI\n";
  home.file.".ssh/hostinger.pub".text = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBJB31gq6Jv0QwEOs23AGjAif3i7wkTtrXi/jf2BXxoW\n";
  home.file.".ssh/github.pub".text = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGKFHtlCJMjKwqtK2xqN/WUB/Wf28d62w0dnTqC5zpe7\n";
  home.file.".ssh/trex.pub".text = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDTFI0qYCxAPCU1xTVOqfozr7ixRru4unTuz/Kp0HlGU\n";

  programs.ssh = {
    enable = true;

    # Home-manager's implicit `Host *` defaults are being removed upstream;
    # opt out and set the ones we want ourselves to silence the warning.
    enableDefaultConfig = false;

    settings = {
      "*" = {
        # No agent: every key is a sops-decrypted file, named per Host with
        # IdentitiesOnly, so an ad-hoc `ssh somewhere-else` offers nothing.
        IdentityAgent = "none";

        # Former home-manager defaults, kept verbatim.
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };

      "10.2.2.143" = {
        Hostname = "10.1.2.143";
        User = "mani";
      };

      # Push/pull over SSH; the same key signs commits (home/mani/default.nix).
      "github.com" = {
        User = "git";
        IdentityFile = "~/.ssh/github.key";
        IdentitiesOnly = true;
      };

      halo = {
        HostName = "10.1.3.246";
        User = "mani";
        IdentityFile = "~/.ssh/halo.key";
        IdentitiesOnly = true;
      };

      # No key yet — password auth.
      ajwa = {
        HostName = "192.168.100.171";
        User = "mani";
      };

      hostinger = {
        HostName = "195.35.22.19";
        User = "mani";
        IdentityFile = "~/.ssh/hostinger.key";
        IdentitiesOnly = true;
      };

      # TrueNAS, over Tailscale (MagicDNS name ts-trex).
      trex = {
        HostName = "ts-trex";
        User = "truenas_admin";
        IdentityFile = "~/.ssh/trex.key";
        IdentitiesOnly = true;
      };
    };
  };
}
