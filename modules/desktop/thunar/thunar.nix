{ den, ... }: {
  den.aspects.thunar = {
    nixos = { pkgs, ... }:
      let
        xfceHelpersRc = pkgs.writeText "xfce4-helpers.rc" ''
          TerminalEmulator=foot
          FileManager=thunar
        '';

        userDirs = pkgs.writeText "user-dirs.dirs" ''
          XDG_DESKTOP_DIR="$HOME/Desktop"
          XDG_DOWNLOAD_DIR="$HOME/Downloads"
          XDG_TEMPLATES_DIR="$HOME"
          XDG_PUBLICSHARE_DIR="$HOME"
          XDG_DOCUMENTS_DIR="$HOME/Documents"
          XDG_MUSIC_DIR="$HOME/Music"
          XDG_PICTURES_DIR="$HOME/Pictures"
          XDG_VIDEOS_DIR="$HOME/Videos"
        '';

        thunarVolmanXml = pkgs.writeText "thunar-volman.xml" ''
          <?xml version="1.1" encoding="UTF-8"?>

          <channel name="thunar-volman" version="1.0">
            <property name="automount-drives" type="empty">
              <property name="enabled" type="bool" value="true"/>
            </property>
            <property name="automount-media" type="empty">
              <property name="enabled" type="bool" value="true"/>
            </property>
            <property name="autobrowse" type="empty">
              <property name="enabled" type="bool" value="false"/>
            </property>
            <property name="autoopen" type="empty">
              <property name="enabled" type="bool" value="false"/>
            </property>
          </channel>
        '';
      in
      {
        # Explorador de arquivos Thunar + plugins essenciais
        programs.thunar = {
          enable = true;
          plugins = with pkgs; [
            thunar-archive-plugin    # Compactar / extrair via menu de contexto (usa file-roller)
            thunar-volman            # Montagem automática de pendrives e mídias removíveis
            thunar-media-tags-plugin # Edição de tags ID3 e renomeação em lote de áudios
          ];
        };

        # Persistência de preferências do Thunar (colunas, zoom, modo de exibição, barra lateral)
        programs.xfconf.enable = true;

        # Serviços de backend: miniaturas (imagens/vídeos/PDF/WebP/SVG), lixeira, MTP, SMB, SFTP e montagem de discos
        services.tumbler.enable = true;
        services.gvfs.enable = true;
        services.udisks2.enable = true;

        # Suporte a partições NTFS em pendrives e HDs externos
        boot.supportedFilesystems = [ "ntfs" ];

        # Garante que apps Terminal=true (ex.: Helix, btop) abram corretamente no Foot ao clicar no Thunar
        xdg.terminal-exec = {
          enable = true;
          settings.default = [ "foot.desktop" ];
        };

        environment.systemPackages = with pkgs; [
          # Gerenciador de arquivos compactados (integração nativa com thunar-archive-plugin) + backends CLI
          file-roller
          p7zip
          unzip
          zip
          unrar
          gnutar
          gzip
          bzip2
          xz
          zstd

          # Miniaturas (vídeos e WebP)
          ffmpegthumbnailer
          webp-pixbuf-loader

          # Visualizadores e editores leves nativos Wayland para abrir arquivos direto do Thunar
          loupe             # Visualizador de imagens (GTK4/Libadwaita)
          mpv               # Player de vídeo e áudio com aceleração VAAPI/NVDEC
          papers            # Visualizador de PDF e documentos (GTK4/Libadwaita)
          gnome-text-editor # Editor de texto gráfico opcional em "Abrir com..."

          # Utilitários essenciais de desktop e mídias removíveis
          wl-clipboard
          xdg-utils
          xdg-user-dirs
          ntfs3g
          exfatprogs
          dosfstools
        ];

        # Associações padrão (MIME) para abertura direta e integração com o thunar-archive-plugin
        xdg.mime = {
          enable = true;
          defaultApplications = {
            "inode/directory" = "thunar.desktop";

            # Imagens -> Loupe
            "image/png" = "org.gnome.Loupe.desktop";
            "image/jpeg" = "org.gnome.Loupe.desktop";
            "image/webp" = "org.gnome.Loupe.desktop";
            "image/gif" = "org.gnome.Loupe.desktop";
            "image/bmp" = "org.gnome.Loupe.desktop";
            "image/svg+xml" = "org.gnome.Loupe.desktop";
            "image/tiff" = "org.gnome.Loupe.desktop";
            "image/avif" = "org.gnome.Loupe.desktop";
            "image/jxl" = "org.gnome.Loupe.desktop";
            "image/heif" = "org.gnome.Loupe.desktop";
            "image/heic" = "org.gnome.Loupe.desktop";

            # Vídeos e Áudio -> MPV
            "video/mp4" = "mpv.desktop";
            "video/x-matroska" = "mpv.desktop";
            "video/webm" = "mpv.desktop";
            "video/x-msvideo" = "mpv.desktop";
            "video/quicktime" = "mpv.desktop";
            "video/ogg" = "mpv.desktop";
            "video/mpeg" = "mpv.desktop";
            "video/x-flv" = "mpv.desktop";
            "audio/mpeg" = "mpv.desktop";
            "audio/flac" = "mpv.desktop";
            "audio/ogg" = "mpv.desktop";
            "audio/wav" = "mpv.desktop";
            "audio/x-wav" = "mpv.desktop";
            "audio/mp4" = "mpv.desktop";
            "audio/aac" = "mpv.desktop";
            "audio/opus" = "mpv.desktop";

            # Documentos PDF / EPUB -> Papers
            "application/pdf" = "org.gnome.Papers.desktop";
            "application/epub+zip" = "org.gnome.Papers.desktop";

            # Texto e Código -> Helix (abre no Foot via xdg-terminal-exec)
            "text/plain" = "Helix.desktop";
            "text/markdown" = "Helix.desktop";
            "text/x-shellscript" = "Helix.desktop";
            "text/csv" = "Helix.desktop";
            "application/json" = "Helix.desktop";
            "application/xml" = "Helix.desktop";
            "application/x-yaml" = "Helix.desktop";
            "application/toml" = "Helix.desktop";

            # Arquivos compactados -> File Roller (usado pelo thunar-archive-plugin)
            "application/zip" = "org.gnome.FileRoller.desktop";
            "application/x-7z-compressed" = "org.gnome.FileRoller.desktop";
            "application/vnd.rar" = "org.gnome.FileRoller.desktop";
            "application/x-rar" = "org.gnome.FileRoller.desktop";
            "application/x-rar-compressed" = "org.gnome.FileRoller.desktop";
            "application/x-tar" = "org.gnome.FileRoller.desktop";
            "application/gzip" = "org.gnome.FileRoller.desktop";
            "application/x-compressed-tar" = "org.gnome.FileRoller.desktop";
            "application/x-bzip2-compressed-tar" = "org.gnome.FileRoller.desktop";
            "application/x-xz-compressed-tar" = "org.gnome.FileRoller.desktop";
            "application/x-zstd-compressed-tar" = "org.gnome.FileRoller.desktop";
          };
        };

        systemd.tmpfiles.rules = [
          "d /home/asaph/.config/Thunar 0755 asaph users -"
          "d /home/asaph/.config/xfce4 0755 asaph users -"
          "d /home/asaph/.config/xfce4/xfconf 0755 asaph users -"
          "d /home/asaph/.config/xfce4/xfconf/xfce-perchannel-xml 0755 asaph users -"
          "L+ /home/asaph/.config/Thunar/uca.xml - - - - /home/asaph/nixos/modules/desktop/thunar/uca.xml"
          "L+ /home/asaph/.config/xfce4/helpers.rc - - - - ${xfceHelpersRc}"
          "L+ /home/asaph/.config/user-dirs.dirs - - - - ${userDirs}"
          "C /home/asaph/.config/xfce4/xfconf/xfce-perchannel-xml/thunar-volman.xml 0644 asaph users - ${thunarVolmanXml}"
        ];
      };
  };
}
