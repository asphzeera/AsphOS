{ den, ... }: {
  den.aspects.widgets = {
    nixos = { pkgs, ... }: {
      environment.systemPackages = [
        pkgs.waybar
        pkgs.hellwal
        pkgs.btop
      ];
      systemd.tmpfiles.rules = [
        "d /home/asaph/.config/hellwal 0755 asaph users -"
        "d /home/asaph/.config/hellwal/templates 0755 asaph users -"
        "d /home/asaph/.config/waybar 0755 asaph users -"
        "d /home/asaph/.config/mako 0755 asaph users -"
        "d /home/asaph/.config/helix/themes 0755 asaph users -"
        "L+ /home/asaph/.config/hellwal/templates/waybar-colors.css - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/waybar-colors.css"
        "L+ /home/asaph/.config/hellwal/templates/gtk3-colors.css - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/gtk3-colors.css"
        "L+ /home/asaph/.config/hellwal/templates/gtk4-colors.css - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/gtk4-colors.css"
        "L+ /home/asaph/.config/hellwal/templates/foot-colors.ini - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/foot-colors.ini"
        "L+ /home/asaph/.config/hellwal/templates/rofi.rasi - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/rofi.rasi"
        "L+ /home/asaph/.config/hellwal/templates/rofi.rasinc - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/rofi.rasinc"
        "L+ /home/asaph/.config/hellwal/templates/helix-theme.toml - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/helix-theme.toml"
        "L+ /home/asaph/.config/hellwal/templates/mako-colors - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/mako-colors"
        "L+ /home/asaph/.config/hellwal/templates/niri-colors.kdl - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/niri-colors.kdl"
        "L+ /home/asaph/.config/hellwal/templates/terminal.sh - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/terminal.sh"
        "L+ /home/asaph/.config/hellwal/templates/variables.sh - - - - /home/asaph/nixos/modules/desktop/widgets/hellwal/templates/variables.sh"
        "L+ /home/asaph/.config/waybar/config.jsonc - - - - /home/asaph/nixos/modules/desktop/widgets/waybar/config.jsonc"
        "L+ /home/asaph/.config/waybar/style.css - - - - /home/asaph/nixos/modules/desktop/widgets/waybar/style.css"
      ];
      fonts.packages = [
        pkgs.nerd-fonts.symbols-only
        pkgs.nerd-fonts.jetbrains-mono
        pkgs.inter
      ];
    };
  };
}
