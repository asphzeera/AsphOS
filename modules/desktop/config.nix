{ den, ... }: {
  den.aspects.config = {
    includes = [
      den.aspects.thunar
    ];
    nixos = { config, lib, pkgs, ... }:
    {
      nix = {
        settings = {
          experimental-features = [ "nix-command" "flakes" ];
          auto-optimise-store = true;
        };
        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 7d";
        };
      };

      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;

      zramSwap = {
        enable = true;
        algorithm = "zstd";
        memoryPercent = 50;
      };

      boot.kernel.sysctl = {
        "vm.swappiness" = 100;
        "vm.vfs_cache_pressure" = 50;
      };

      services.fstrim.enable = true;
      security.rtkit.enable = true;
      security.polkit.enable = true;

      networking.networkmanager = {
        enable = true;
        wifi.powersave = false;
      };

      time.timeZone = "America/Sao_Paulo";
      i18n.defaultLocale = "pt_BR.UTF-8";
      console.useXkbConfig = true;
      services.xserver.xkb.layout = "br";

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      services.pipewire = {
        enable = true;
        pulse.enable = true;
      };

      services.greetd.enable = true;
      programs.firefox.enable = true;
      nixpkgs.config.allowUnfree = true;

      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1";
      };

      users.users.asaph = {
        isNormalUser = true;
        extraGroups = [ "wheel" "audio" "video" ];
      };

      environment.systemPackages = with pkgs; [
        wget
        polkit_gnome
      ];
    };
  };
}
