{ den, ... }: {
	den.aspects.niri = {
		includes = [
			den.aspects.rofi
			den.aspects.thunar
		];
		nixos = { lib, pkgs, ... }:
			let
				cursorTheme = "Bibata-Modern-Classic";
				cursorSize = 24;
				gtkTheme = "adw-gtk3-dark";
				iconTheme = "Papirus-Dark";
				gtkFont = "Inter 10";

				cursorIndexTheme = pkgs.writeText "default-cursor-index.theme" ''
					[Icon Theme]
					Name=Default
					Comment=Default Cursor Theme
					Inherits=${cursorTheme}
				'';

				gtk3SettingsIni = pkgs.writeText "gtk3-settings.ini" ''
					[Settings]
					gtk-theme-name=${gtkTheme}
					gtk-icon-theme-name=${iconTheme}
					gtk-font-name=${gtkFont}
					gtk-cursor-theme-name=${cursorTheme}
					gtk-cursor-theme-size=${toString cursorSize}
					gtk-application-prefer-dark-theme=1
				'';

				gtk4SettingsIni = pkgs.writeText "gtk4-settings.ini" ''
					[Settings]
					gtk-icon-theme-name=${iconTheme}
					gtk-font-name=${gtkFont}
					gtk-cursor-theme-name=${cursorTheme}
					gtk-cursor-theme-size=${toString cursorSize}
					gtk-application-prefer-dark-theme=1
				'';

				gtk3Css = pkgs.writeText "gtk3-hellwal.css" ''
					@import url("file:///home/asaph/.cache/hellwal/gtk3-colors.css");
				'';

				gtk4Css = pkgs.writeText "gtk4-hellwal.css" ''
					@import url("file:///home/asaph/.cache/hellwal/gtk4-colors.css");
				'';
			in {
			programs.niri.enable = true;

			# Preferências globais GTK / Libadwaita / Portals via dconf
			programs.dconf = {
				enable = true;
				profiles.user.databases = [
					{
						settings = {
							"org/gnome/desktop/interface" = {
								color-scheme = "prefer-dark";
								gtk-theme = gtkTheme;
								icon-theme = iconTheme;
								cursor-theme = cursorTheme;
								cursor-size = lib.gvariant.mkInt32 cursorSize;
								font-name = gtkFont;
							};
						};
					}
				];
			};

			environment.sessionVariables = {
				XCURSOR_THEME = cursorTheme;
				XCURSOR_SIZE = toString cursorSize;
			};

			environment.systemPackages = [
				pkgs.mako
				pkgs.awww
				pkgs.swaylock
				pkgs.playerctl
				pkgs.xwayland-satellite
				pkgs.bibata-cursors
				pkgs.adw-gtk3
				pkgs.papirus-icon-theme
			];
			systemd.tmpfiles.rules = [
				"d /home/asaph/.config/niri 0755 asaph users -"
				"d /home/asaph/.icons 0755 asaph users -"
				"d /home/asaph/.icons/default 0755 asaph users -"
				"d /home/asaph/.local/share/icons 0755 asaph users -"
				"d /home/asaph/.local/share/icons/default 0755 asaph users -"
				"d /home/asaph/.config/gtk-3.0 0755 asaph users -"
				"d /home/asaph/.config/gtk-4.0 0755 asaph users -"
				"L+ /home/asaph/.config/niri/config.kdl - - - - /home/asaph/nixos/modules/desktop/niri/config.kdl"
				"L+ /home/asaph/.icons/default/index.theme - - - - ${cursorIndexTheme}"
				"L+ /home/asaph/.icons/${cursorTheme} - - - - ${pkgs.bibata-cursors}/share/icons/${cursorTheme}"
				"L+ /home/asaph/.local/share/icons/default/index.theme - - - - ${cursorIndexTheme}"
				"L+ /home/asaph/.local/share/icons/${cursorTheme} - - - - ${pkgs.bibata-cursors}/share/icons/${cursorTheme}"
				"L+ /home/asaph/.config/gtk-3.0/settings.ini - - - - ${gtk3SettingsIni}"
				"L+ /home/asaph/.config/gtk-3.0/gtk.css - - - - ${gtk3Css}"
				"L+ /home/asaph/.config/gtk-4.0/settings.ini - - - - ${gtk4SettingsIni}"
				"L+ /home/asaph/.config/gtk-4.0/gtk.css - - - - ${gtk4Css}"
			];
		};
	};
}
