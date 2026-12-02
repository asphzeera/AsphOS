{ den, ... }: {
  den.aspects.rofi = {
    nixos = { pkgs, ... }:
      let
        wallpaperMenu = pkgs.writeShellScriptBin "wallpaper_menu" (builtins.readFile ./scripts/wallpaper_menu.sh);
        workflowToogle = pkgs.writeShellScriptBin "workflow-toogle" (builtins.readFile ./scripts/workflow-toogle.sh);
      in {
        environment.systemPackages = [
          pkgs.rofi
          pkgs.libnotify
        ];

        systemd.tmpfiles.rules = [
          "d /home/asaph/.config/rofi 0755 asaph users -"
          "d /home/asaph/.config/rofi/scripts 0755 asaph users -"
          "L+ /home/asaph/.config/rofi/wallpaper_dir - - - - /home/asaph/nixos/modules/desktop/rofi/rofiConf/wallpaper_dir"
          "L+ /home/asaph/.config/rofi/NoSearchConfig.rasi - - - - /home/asaph/nixos/modules/desktop/rofi/rofiConf/NoSearchConfig.rasi"
          "L+ /home/asaph/.config/rofi/config.rasi - - - - /home/asaph/nixos/modules/desktop/rofi/rofiConf/config.rasi"
          "L+ /home/asaph/.config/rofi/scripts/wallpaper_menu.sh - - - - ${wallpaperMenu}/bin/wallpaper_menu"
          "L+ /home/asaph/.config/rofi/scripts/workflow-toogle.sh - - - - ${workflowToogle}/bin/workflow-toogle"
        ];
      };
  };
}
