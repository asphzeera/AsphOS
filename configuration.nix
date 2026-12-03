{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: {
  nixpkgs.overlays = [(import ./config/packages)];
  imports = [
    inputs.noctalia-greeter.nixosModules.default
    ./hardware-configuration.nix
    ./modules/kanata.nix
    ./modules/games.nix
    ./modules/tools.nix
    ./modules/drums.nix
  ];

  boot = {
    loader = {
      systemd-boot.enable = true;
      timeout = 0;
    };

    plymouth = {
      enable = true;
      themePackages = [pkgs.adi1090x-plymouth];
      theme = "rings";
    };

    initrd.kernelModules = ["amdgpu"];

    initrd.verbose = false;
    consoleLogLevel = 0;
    kernelParams = [
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "loglevel=3"
      "rd.systemd.show_status=false"
      "rd.udev.log_level=3"
      "udev.log_level=3"
      "amd_pstate=active"
    ];

    kernel.sysctl = {
      "vm.swappiness" = 100; # Ideal para zram
      "vm.vfs_cache_pressure" = 50;
      "vm.dirty_background_ratio" = 5;
      "vm.dirty_ratio" = 10;
    };
  };

  boot.loader.efi.canTouchEfiVariables = true;

  # Compressão de RAM via Zram (essencial para 8GB de RAM com iGPU compartilhada)
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };

  networking.hostName = "avmonster";

  networking.networkmanager = {
    enable = true;
    # Evita quedas de conexão e latência alta no chip Realtek RTL8821CE
    wifi.powersave = false;
  };

  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = true;

  hardware.xpadneo.enable = true; # Driver para controle de Xbox One/Series via Bluetooth

  # Estabilidade do Bluetooth (chip Realtek RTL8821CE + controle Xbox BLE/xpadneo)
  boot.extraModprobeConfig = ''
    options bluetooth disable_ertm=1
    options btusb enable_autosuspend=0
  '';

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    disabledPlugins = ["rap"]; # Evita erro "RAP unable to attach" no BlueZ 5.86 com controle Xbox BLE
    settings = {
      General = {
        Experimental = true; # Mostra porcentagem de bateria de fones/controles Bluetooth
        FastConnectable = true;
        JustWorksRepairing = "always"; # Necessário para reconectar/reparear controle Xbox BLE
        Privacy = "device";
        ControllerMode = "dual";
      };
      Input = {
        UserspaceHID = true;
      };
    };
  };

  time.timeZone = "America/Sao_Paulo";
  i18n.defaultLocale = "pt_BR.UTF-8";
  console.useXkbConfig = true;

  services.xserver.enable = true;
  services.xserver.xkb.layout = "br";
  services.xserver.xkb.variant = "abnt2";
  services.xserver.xkb.options = "eurosign:e,caps:escape";
  services.xserver.videoDrivers = ["amdgpu"];

  # Gerenciamento de energia, SSD e firmware do ASUS Vivobook 15
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.fstrim.enable = true;
  services.fwupd.enable = true;

  # Limite de carga da bateria em 80% para preservar a vida útil no ASUS Vivobook
  # + Desativa USB autosuspend no rádio Bluetooth Realtek (13d3:3556) para evitar travamentos pós-suspensão
  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", KERNEL=="BAT0", ATTR{charge_control_end_threshold}="80"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="13d3", ATTR{idProduct}=="3556", ATTR{power/control}="on"
  '';
  systemd.services.battery-charge-threshold = {
    description = "Set ASUS Vivobook battery charge threshold to 80%";
    wantedBy = ["multi-user.target" "post-resume.target"];
    after = ["multi-user.target" "post-resume.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.runtimeShell} -c 'if [ -f /sys/class/power_supply/BAT0/charge_control_end_threshold ]; then echo 80 > /sys/class/power_supply/BAT0/charge_control_end_threshold; fi'";
    };
  };

  services.gnome.gnome-keyring.enable = true;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
    wireplumber.extraConfig."10-bluez" = {
      "monitor.bluez.properties" = {
        "bluez5.enable-sbc-xq" = true;
        "bluez5.enable-msbc" = true;
        "bluez5.enable-hw-volume" = true;
      };
    };
  };
  services.libinput.enable = true;
  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${config.programs.niri.package}/bin/niri-session";
        user = "asaph";
      };
    };
  };
  security.polkit.enable = true;
  security.pam.services.swaylock = {};

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
  };

  fonts.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
  ];

  users.users.asaph = {
    shell = pkgs.zsh;
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "input"
      "uinput"
      "audio"
      "gamemode"
    ];
    packages = with pkgs; [
      tree
      rojo
      wl-clipboard
      cliphist
      notepad-next
      xclip
      qimgv
    ];
  };

  programs.firefox.enable = true;
  programs.niri.enable = true;
  programs.starship.enable = true;
  programs.zsh.enable = true;
  programs.noctalia-greeter = {
    enable = true;
    settings = {
      cursor = {
        theme = "Bibata-Modern-Ice";
        size = 24;
        path = "${pkgs.bibata-cursors}/share/icons";
      };
      keyboard = {
        layout = "br";
      };
    };
  };
  environment.systemPackages = with pkgs; [
    wget
    xwayland-satellite
    ghostty
    zen
    polkit_gnome
    swaylock
    playerctl
    brightnessctl
    radmin-vpn-linux
  ];

  environment.sessionVariables = {
    GTK_IM_MODULE = "simple";
    NIXOS_OZONE_WL = "1";
  };

  programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  nixpkgs.config.allowUnfree = true;

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Recomendado para Steam, Wine e emuladores
  };
  systemd.user.services.niri.enableDefaultPath = false;

  nix = {
    settings = {
      experimental-features = ["nix-command" "flakes"];
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
  };

  system.stateVersion = "26.05";
}
