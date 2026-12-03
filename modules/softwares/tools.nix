{}:{
  den.aspects.tools = {
    nixos = { ... }: {
      environment.systemPackages = with pkgs; [
        unrar-wrapper
        unar
        unzip
        file-roller
        vulkan-tools
        libva-utils
        pciutils
        usbutils
        lm_sensors
        btop
        fastfetch
        libadwaita
        winetricks
        xournalpp
        wineWow64Packages.staging
      ];

      services = {
        tailscale.enable = true;
      };
    }  
  };
}
