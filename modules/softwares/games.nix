{ den, ...}:{
  den.aspects.games = {
      nixos = { pkgs, ... }:{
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
    };
  };
}
