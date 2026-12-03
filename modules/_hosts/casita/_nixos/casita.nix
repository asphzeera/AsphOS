{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  nix.optimise.automatic = true;

  boot.loader.systemd-boot.memtest86.enable = true;
  boot.kernelModules = [
    "nvidia"
    "nvidia_modeset"
    "nvidia_uvm"
    "nvidia_drm"
  ];
  boot.extraModprobeConfig = "options iwlwifi power_save=0";
  boot.kernelParams = [
    "nvidia.NVreg_UsePageAttributeTable=1"
    "nvidia.NVreg_DynamicPowerManagement=0x00"
    "nvidia.NVreg_TemporaryFilePath=/var/tmp"
  ];

  zramSwap.priority = 100;
  boot.kernel.sysctl = {
    "vm.page-cluster" = 0;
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

  networking.hostName = "casita";
  networking.firewall.allowedTCPPorts = [ 22 ];

  console.font = "Lat2-Terminus16";

  fileSystems."/mnt/dados" = {
    device = "/dev/disk/by-uuid/b10a3eb5-7cf5-4db0-92dc-b94ede9f36ab";
    fsType = "ext4";
    options = [ "users" "nofail" ];
  };

  hardware.graphics.extraPackages = with pkgs; [
    nvidia-vaapi-driver
  ];

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    open = false; # GTX 1050 Ti (Pascal GP107) requer módulo proprietário
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  hardware.opentabletdriver.enable = true;

  environment.sessionVariables = {
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    LIBVA_DRIVER_NAME = "nvidia";
    NVD_BACKEND = "direct";
    MOZ_DISABLE_RDD_SANDBOX = "1";
    __GL_SHADER_DISK_CACHE = "1";
    __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
    __GL_SHADER_DISK_CACHE_SIZE = "4294967296";
    VKD3D_CONFIG = "no_upload_hvv";
    CUDA_DISABLE_PERF_BOOST = "1";
  };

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

  services.greetd.settings.default_session = {
    command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd niri-session";
    user = "greeter";
  };
  systemd.services.greetd.serviceConfig.Type = "idle";

  services.dbus.enable = true;
  services.xserver.xkb.variant = "nodeadkeys";

  environment.systemPackages = with pkgs; [
    vim
    git
    pciutils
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

  environment.shellAliases = {
    rb = "sudo nixos-rebuild switch --file /home/asaph/nixos/default.nix -A flake.nixosConfigurations.casita";
    cf = "cd /home/asaph/nixos/modules";
    niriN = "niri msg output HDMI-A-1 transform normal";
    niriL = "niri msg output HDMI-A-1 transform 90";
    suhx = "sudo -E hx";
    java-env = "nix flake init -t /home/asaph/nixos/templates#java";
    c-env = "nix flake init -t /home/asaph/nixos/templates#c";
  };
  systemd.tmpfiles.rules = [
    "d /home/asaph/.config/foot 0755 asaph users -"
    "d /home/asaph/.config/helix 0755 asaph users -"
    "L+ /home/asaph/.config/foot/foot.ini - - - - /home/asaph/nixos/modules/terminal/foot.ini"
    "L+ /home/asaph/.config/helix/config.toml - - - - /home/asaph/nixos/modules/terminal/helix/helix.toml"
    "L+ /home/asaph/.config/helix/languages.toml - - - - /home/asaph/nixos/modules/terminal/helix/languages.toml"
  ];

  programs.bash = {
    promptInit = "\n[ -f ~/.cache/hellwal/variables.sh ] && source ~/.cache/hellwal/variables.sh\n[ -f ~/.cache/hellwal/terminal.sh ] && sh ~/.cache/hellwal/terminal.sh\n";
  };

  programs.zsh = {
    interactiveShellInit = ''
      [ -f ~/.cache/hellwal/variables.sh ] && source ~/.cache/hellwal/variables.sh
      [ -f ~/.cache/hellwal/terminal.sh ] && sh ~/.cache/hellwal/terminal.sh

      # Menu interativo e autocomplete insensível a maiúsculas/minúsculas
      zstyle ':completion:*' menu select
      zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
    '';
  };

  system.stateVersion = "25.11";
}
