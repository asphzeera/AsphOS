{pkgs, ...}: let
  zen-flake = import (
    builtins.fetchTarball {
      url = "https://github.com/youwen5/zen-browser-flake/archive/master.tar.gz";
      sha256 = "1yk6z0kdacn10iblz6y1g4s18cln807nrzir6r9h3ds5857j0j95";
    }
  ) {inherit pkgs;};
in
  zen-flake.default
