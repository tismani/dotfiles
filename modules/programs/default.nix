{ pkgs, ... }: {

  imports = [
    ./fish.nix
  ];

  environment.variables = {
    EDITOR = "hx";
    VISUAL = "hx";
  };
}
