{pkgs, ...}: {
  programs.thunar = {
    enable = true;
    plugins = with pkgs; [
      thunar-archive-plugin
      thunar-volman
    ];
  };
  programs.xfconf.enable = true;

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
    gvfs.enable = true; # Montagem automática de pendrives/discos e lixeira no Thunar
    tumbler.enable = true; # Miniaturas (thumbnails) de imagens e vídeos no Thunar
  };
}
