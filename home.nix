{
  config,
  pkgs,
  inputs,
  ...
}: let
  dotfiles = "${config.home.homeDirectory}/av-dotfiles/config";
  create_symlink = path: config.lib.file.mkOutOfStoreSymlink path;
  configs = {
    niri = "niri";
    foot = "foot";
    helix = "helix";
  };
in {
  imports = [
    ./modules/pi-coding.nix
    ./modules/noctalia.nix
    ./modules/helix.nix
    ./modules/dictation.nix
    ./modules/music.nix
    ./modules/nixapps-managed.nix
  ];

  home.username = "asaph";

  programs.git.enable = true;

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    shellAliases = {
      upd = "sudo nixos-rebuild switch --flake ~/av-dotfiles#avmonster --show-trace";
    };
  };

  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    ripgrep
    fd
    spotify
    gcc
    foot
    nix-search-cli
    obsidian
    tmux
    sox
    vinegar
    qbittorrent
    inputs.antigravity-nix.packages.x86_64-linux.google-antigravity-cli
    inputs.horizon.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.nixapps.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  home.pointerCursor = {
    package = pkgs.apple-cursor;
    name = "Apple Cursor";
    gtk.enable = true;
    x11.enable = true;
    size = 24;
  };

  xdg.configFile =
    builtins.mapAttrs (name: subpath: {
      source = create_symlink "${dotfiles}/${subpath}";
      recursive = true;
    })
    configs;
}
