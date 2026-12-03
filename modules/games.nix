{pkgs, ...}: {
  programs.steam.enable = true;
  programs.steam.gamescopeSession.enable = true;
  programs.gamemode.enable = true;
  environment.systemPackages = with pkgs; [
    mangohud
    protonup-qt
    heroic
    hydralauncher
    prismlauncher
    (lutris.override {
      extraPkgs = pkgs: [
        pkgs.zenity
        pkgs.libadwaita
        pkgs.vulkan-tools
        pkgs.vulkan-loader
        pkgs.vulkan-headers
        pkgs.winetricks
      ];
      extraLibraries = pkgs: [
        pkgs.libadwaita
        pkgs.gtk3
        pkgs.glib
      ];
    })
  ];
}
