{ pkgs, ... }: {

  imports = [
    ./kitty.nix
    ./yt-dlp.nix
    ./starship.nix
    ./herdr.nix
    ./ssh.nix
    ./sops.nix
    ./helix.nix
    ./omp.nix
    ./opencode.nix
    ./claude-halo.nix
    ./superfile.nix
    ./lazy.nix
  ];
}
