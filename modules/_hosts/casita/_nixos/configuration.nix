{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
    };
    optimise.automatic = true;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.memtest86.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Carrega módulos NVIDIA no boot mesmo sem Xorg (Wayland-only com greetd + niri)
  boot.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];

  # Evita quedas de conexão Wi-Fi (iwlwifi) causadas por economia de energia em desktop
  boot.extraModprobeConfig = "options iwlwifi power_save=0";

  # Parâmetros de Kernel otimizados para GTX 1050 Ti (Pascal GP107 - 4GB VRAM):
  # - NVreg_UsePageAttributeTable=1: Otimiza transferências CPU <-> VRAM (PAT)
  # - NVreg_DynamicPowerManagement=0x00: Desativa RTD3 de notebooks Turing+
  # - NVreg_TemporaryFilePath=/var/tmp: Evita usar RAM (/tmp tmpfs) ao preservar VRAM na suspensão
  boot.kernelParams = [
    "nvidia.NVreg_UsePageAttributeTable=1"
    "nvidia.NVreg_DynamicPowerManagement=0x00"
    "nvidia.NVreg_TemporaryFilePath=/var/tmp"
  ];

  # ZRAM: Swap comprimida na RAM antes de tocar no SSD SATA ADATA SU630
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  # Ajustes de Memória Virtual para evitar travamento aos ~70% (11GB) de RAM com driver NVIDIA:
  # - vm.min_free_kbytes = 131072 (128MB): Reserva páginas físicas contíguas para alocações DMA atômicas do nvidia.ko
  # - vm.dirty_bytes / dirty_background_bytes: Evita engasgos de escrita no SSD QLC ADATA SU630
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.min_free_kbytes" = 131072;
    "vm.dirty_bytes" = 268435456;
    "vm.dirty_background_bytes" = 67108864;
  };

  services.earlyoom = {
    enable = true;
    freeMemThreshold = 5;
    freeSwapThreshold = 10;
    enableNotifications = true;
  };

  services.fstrim.enable = true;
  security.rtkit.enable = true;

  networking.hostName = "casita";
  networking.networkmanager = {
    enable = true;
    wifi.powersave = false;
  };
  networking.firewall.allowedTCPPorts = [ 22 ];
  time.timeZone = "America/Sao_Paulo";

  i18n.defaultLocale = "pt_BR.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    useXkbConfig = true;
  };

  # Montagem correta do HD secundário (Dados) por UUID
  fileSystems."/mnt/dados" = {
    device = "/dev/disk/by-uuid/b10a3eb5-7cf5-4db0-92dc-b94ede9f36ab";
    fsType = "ext4";
    options = [ "users" "nofail" ];
  };

  # Gráficos e Aceleração por Hardware (VAAPI para NVDEC na 1050 Ti)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      nvidia-vaapi-driver
    ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];
  services.gvfs.enable = true;
  services.udisks2.enable = true;

  hardware.nvidia = {
    modesetting.enable = true;
    # Ativa serviços systemd (nvidia-suspend/hibernate/resume) + NVreg_PreserveVideoMemoryAllocations=1
    powerManagement.enable = true;
    open = false; # GTX 1050 Ti (Pascal GP107) requer módulo proprietário (open = false)
    nvidiaSettings = true;
    # Drivers 590+/595+ removeram suporte a GPUs Pascal (GTX 1050 Ti); usar série legacy_580
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  hardware.opentabletdriver.enable = true;

  # Variáveis otimizadas para GTX 1050 Ti (4GB VRAM) no Wayland (sem GBM_BACKEND=nvidia-drm que vaza memória)
  environment.sessionVariables = {
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
    MOZ_DISABLE_RDD_SANDBOX = "1";
    NIXOS_OZONE_WL = "1";
    # Cache de Shaders em disco (4GB) em vez de recompilar na RAM
    __GL_SHADER_DISK_CACHE = "1";
    __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
    __GL_SHADER_DISK_CACHE_SIZE = "4294967296";
    # Impede que jogos DirectX 12 (VKD3D) estourem os 4GB de VRAM da 1050 Ti transbordando para os 11GB de RAM
    VKD3D_CONFIG = "no_upload_hvv";
    CUDA_DISABLE_PERF_BOOST = "1";
  };

  programs.firefox.enable = true;

  # Suporte para rodar binários Linux dinâmicos não portados para o NixOS
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      fuse3
      icu
      nss
      openssl
      curl
      expat
      libGL
      alsa-lib
    ];
  };

  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
    settings.PermitRootLogin = "no";
  };

  security.sudo.extraRules = [{
    users = [ "asaph" ];
    commands = [{
      command = "/run/current-system/sw/bin/systemctl";
      options = [ "NOPASSWD" ];
    }];
  }];
  security.polkit.enable = true;

  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome-authentication-agent-1";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd niri-session";
        user = "greeter";
      };
    };
  };
  systemd.services.greetd.serviceConfig.Type = "idle";
  services.dbus.enable = true;
  services.xserver.xkb.layout = "br";
  services.xserver.xkb.variant = "nodeadkeys";

  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  nixpkgs.config.allowUnfree = true;
  users.users.asaph = {
    isNormalUser = true;
    extraGroups = [ "wheel" "audio" "video" ];
  };

  environment.systemPackages = with pkgs; [
    vim
    git
    wget
    pciutils
    polkit_gnome
    # Ferramentas de diagnóstico de RAM, GPU/VRAM, sensores e discos
    memtester
    stress-ng
    memtest_vulkan
    vkmark
    glmark2
    vulkan-tools
    furmark
    lm_sensors
    smartmontools
    dmidecode
  ];

  system.stateVersion = "25.11";
}
