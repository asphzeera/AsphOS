{ den, ... }: {
  den.aspects.scripts = {
    nixos = { pkgs, ... }:
      let
        templatesDir = "/home/asaph/nixos/modules/desktop/widgets/hellwal/templates";

        ensureAwww = ''
          if ! ${pkgs.awww}/bin/awww query >/dev/null 2>&1; then
            ${pkgs.awww}/bin/awww-daemon >/dev/null 2>&1 &
            for _ in $(seq 1 30); do
              if ${pkgs.awww}/bin/awww query >/dev/null 2>&1; then
                break
              fi
              sleep 0.1
            done
          fi
        '';

        changewall = pkgs.writeShellScriptBin "changewall" ''
          set -euo pipefail

          if [ $# -lt 1 ] || [ -z "$1" ]; then
            echo "Uso: changewall /caminho/para/imagem.png"
            exit 1
          fi

          if [ ! -f "$1" ]; then
            echo "Erro: arquivo não encontrado: $1" >&2
            ${pkgs.libnotify}/bin/notify-send "Wallpaper" "Erro: arquivo não encontrado: $1" || true
            exit 1
          fi

          IMG="$(${pkgs.coreutils}/bin/realpath "$1")"
          CACHE_DIR="$HOME/.cache/hellwal"
          mkdir -p "$CACHE_DIR" "$HOME/.config/helix/themes" "$HOME/.config/mako"

          # Garante que o awww-daemon esteja rodando e pronto
          ${ensureAwww}

          # Aplica o wallpaper e salva como atual
          ${pkgs.awww}/bin/awww img "$IMG" \
            --transition-type grow \
            --transition-step 90 \
            --transition-fps 60
          printf '%s\n' "$IMG" > "$CACHE_DIR/current_wallpaper"

          # Gera a paleta e todos os templates do hellwal com contraste garantido
          ${pkgs.hellwal}/bin/hellwal \
            -i "$IMG" \
            --check-contrast \
            -f "${templatesDir}" \
            -o "$CACHE_DIR/"

          # Atualiza tema do Helix e recarrega instâncias abertas
          if [ -f "$CACHE_DIR/helix-theme.toml" ]; then
            cp "$CACHE_DIR/helix-theme.toml" "$HOME/.config/helix/themes/hellwal.toml"
            ${pkgs.procps}/bin/pkill -USR1 -x '(\.hx-wrapped|hx)' 2>/dev/null || true
          fi

          # Atualiza tema do Mako e recarrega
          if [ -f "$CACHE_DIR/mako-colors" ]; then
            cp "$CACHE_DIR/mako-colors" "$HOME/.config/mako/config"
            ${pkgs.mako}/bin/makoctl reload 2>/dev/null || true
          fi

          # Recarrega Waybar (ou inicia se não estiver rodando)
          if ${pkgs.procps}/bin/pgrep -x '(\.waybar-wrapped|waybar)' >/dev/null 2>&1; then
            ${pkgs.procps}/bin/pkill -USR2 -x '(\.waybar-wrapped|waybar)' 2>/dev/null || true
          else
            ${pkgs.waybar}/bin/waybar >/dev/null 2>&1 &
          fi

          # Recarrega cores do Niri (niri-colors.kdl)
          if command -v niri >/dev/null 2>&1; then
            niri msg action load-config-file >/dev/null 2>&1 || true
          fi

          # Recarrega thunar --daemon silenciosamente apenas se não houver nenhuma janela do Thunar aberta
          if ${pkgs.procps}/bin/pgrep -x '(\.thunar-wrapped|thunar)' >/dev/null 2>&1; then
            if command -v niri >/dev/null 2>&1 && ! niri msg windows 2>/dev/null | grep -qi 'App ID: "thunar"'; then
              thunar -q 2>/dev/null || true
              thunar --daemon >/dev/null 2>&1 &
            fi
          fi

          ${pkgs.libnotify}/bin/notify-send "Wallpaper & Hellwal" "Tema aplicado: $(basename "$IMG")" || true
          echo "Wallpaper e templates do hellwal aplicados com sucesso: $IMG"
        '';

        restoreWall = pkgs.writeShellScriptBin "restore-wall" ''
          set -euo pipefail

          CACHE_DIR="$HOME/.cache/hellwal"
          WALL_DIR="$HOME/Images/Wallpapers"
          IMG=""

          if [ -f "$CACHE_DIR/current_wallpaper" ]; then
            CANDIDATE="$(cat "$CACHE_DIR/current_wallpaper")"
            [ -f "$CANDIDATE" ] && IMG="$CANDIDATE"
          fi

          if [ -z "$IMG" ] && [ -f "$CACHE_DIR/variables.sh" ]; then
            CANDIDATE="$(${pkgs.gnused}/bin/sed -n "s/^wallpaper='\([^']*\)'/\1/p" "$CACHE_DIR/variables.sh" | head -n1)"
            [ -f "$CANDIDATE" ] && IMG="$CANDIDATE"
          fi

          if [ -z "$IMG" ] && [ -d "$WALL_DIR" ]; then
            shopt -s nullglob
            FILES=("$WALL_DIR"/*.{jpg,jpeg,png,gif,webp,bmp})
            if [ ''${#FILES[@]} -gt 0 ]; then
              IMG="''${FILES[0]}"
            fi
          fi

          if [ -z "$IMG" ]; then
            exit 0
          fi

          ${ensureAwww}

          if [ ! -f "$CACHE_DIR/waybar-colors.css" ] || [ ! -f "$CACHE_DIR/gtk3-colors.css" ] || [ ! -f "$CACHE_DIR/gtk4-colors.css" ] || [ ! -f "$HOME/.config/mako/config" ]; then
            exec ${changewall}/bin/changewall "$IMG"
          fi

          ${pkgs.awww}/bin/awww img "$IMG" --transition-type fade --transition-duration 1
        '';

        wallmenu = pkgs.writeShellScriptBin "wallmenu" ''
          WALL_DIR="$HOME/Images/Wallpapers"
          ROFI_CMD="${pkgs.rofi}/bin/rofi"
          COLORS_FILE="$HOME/.cache/hellwal/rofi.rasi"

          if [ -f "$COLORS_FILE" ]; then
            ROFI_THEME_ARGS=(-theme "$COLORS_FILE")
            FALLBACK_COLORS=""
          else
            ROFI_THEME_ARGS=()
            FALLBACK_COLORS="* { active-background: #5e81ac; background: #2e3440; foreground: #eceff4; }"
          fi

          THEME_GALLERY="
            $FALLBACK_COLORS
            configuration { show-icons: true; }
            window {
              width: 90%;
              anchor: center;
              location: center;
              padding: 20px;
              border: 3px;
              border-color: @active-background;
              background-color: @background;
              border-radius: 15px;
            }
            mainbox {
              background-color: transparent;
              children: [ inputbar, listview ];
            }
            inputbar {
              background-color: transparent;
              margin: 0px 0px 20px 0px;
              padding: 10px;
              children: [ prompt, entry ];
            }
            prompt {
              background-color: @active-background;
              text-color: @background;
              padding: 6px 12px;
              margin: 0px 12px 0px 0px;
              border-radius: 8px;
            }
            entry {
              background-color: transparent;
              text-color: @foreground;
              placeholder: \"Search wallpapers...\";
              vertical-align: 0.5;
            }
            listview {
              columns: 6;
              lines: 2;
              fixed-height: false;
              spacing: 20px;
              border: 0px;
              background-color: transparent;
            }
            element {
              orientation: vertical;
              padding: 15px;
              spacing: 10px;
              border-radius: 12px;
              background-color: transparent;
              text-color: @foreground;
            }
            element normal.normal, element alternate.normal {
              background-color: transparent;
              text-color: @foreground;
            }
            element selected.normal {
              background-color: @active-background;
              text-color: @background;
            }
            element-icon {
              size: 220px;
              horizontal-align: 0.5;
              background-color: transparent;
            }
            element-text {
              horizontal-align: 0.5;
              vertical-align: 0.5;
              background-color: transparent;
              text-color: inherit;
            }
          "

          if [ ! -d "$WALL_DIR" ]; then
            ${pkgs.libnotify}/bin/notify-send "Wallmenu" "Erro: Pasta $WALL_DIR não encontrada."
            exit 1
          fi

          shopt -s nullglob
          FILES=("$WALL_DIR"/*.{jpg,jpeg,png,gif,webp,bmp})

          if [ ''${#FILES[@]} -eq 0 ]; then
            ${pkgs.libnotify}/bin/notify-send "Wallmenu" "Nenhuma imagem encontrada em $WALL_DIR"
            exit 1
          fi

          ROFI_LIST=""
          for img in "''${FILES[@]}"; do
            filename=$(basename "$img")
            if [ -n "$ROFI_LIST" ]; then
              ROFI_LIST+="\n"
            fi
            ROFI_LIST+="$filename\0icon\x1f$img"
          done

          CHOSEN=$(printf '%b' "$ROFI_LIST" | "$ROFI_CMD" -no-config "''${ROFI_THEME_ARGS[@]}" -dmenu -i -p "Wallpapers" -theme-str "$THEME_GALLERY")

          if [ -n "$CHOSEN" ]; then
            ${changewall}/bin/changewall "$WALL_DIR/$CHOSEN"
          fi
        '';
      in
      {
        environment.systemPackages = [
          changewall
          restoreWall
          wallmenu
        ];
      };
  };
}
