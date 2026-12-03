{pkgs, ...}: let
  # yt-dlp atualizado (release oficial mais recente), pois o do nixos-26.05 (2026.07.04)
  # já estava antigo para o YouTube (erro HTTP 403).
  ytDlpBin = pkgs.fetchurl {
    url = "https://github.com/yt-dlp/yt-dlp/releases/download/2026.11.23/yt-dlp";
    hash = "sha256-6GZe1k1rkXJ3PoEviR+3B6DLHujZ70/BrLAMq+5MUlY=";
  };

  yt-dlp-latest = pkgs.writeShellApplication {
    name = "yt-dlp";
    runtimeInputs = with pkgs; [
      python3
      deno
      ffmpeg
    ];
    text = ''
      exec "${pkgs.python3}/bin/python3" "${ytDlpBin}" "$@"
    '';
  };

  # Baixa músicas/álbuns/playlists prontos para DAP (FiiO):
  # - Usa yt-dlp atualizado + deno (resolve desafios JS do YouTube sem erro 403)
  # - Com tags ID3 e capa convertida para JPG (FiiO não exibe capas WebP)
  # - Aceita link do Spotify, YouTube, YouTube Music, Bandcamp, SoundCloud ou termo de busca
  # - Se rodar apenas `dlm` (sem argumentos), lê automaticamente o link da área de transferência!
  dlm = pkgs.writeShellApplication {
    name = "dlm";
    runtimeInputs = [
      yt-dlp-latest
      pkgs.spotdl
      pkgs.ffmpeg
      pkgs.deno
      pkgs.wl-clipboard
      pkgs.coreutils
      pkgs.findutils
    ];
    text = ''
      set -euo pipefail

      MUSIC_DIR="$HOME/music"
      mkdir -p "$MUSIC_DIR"

      INPUT="''${1:-}"
      if [ -z "$INPUT" ]; then
        INPUT="$(wl-paste --no-newline 2>/dev/null || true)"
        if [ -z "$INPUT" ]; then
          echo "Uso: dlm <URL ou termo de busca>"
          echo "Dica: copie um link (YouTube Music, Spotify, Bandcamp...) e rode apenas 'dlm'!"
          exit 1
        fi
        echo "Usando link da área de transferência: $INPUT"
      fi

      if [[ "$INPUT" == *"open.spotify.com"* ]]; then
        echo ">> Baixando via spotDL (Spotify -> $MUSIC_DIR)..."
        spotdl download "$INPUT" \
          --ffmpeg "${pkgs.ffmpeg}/bin/ffmpeg" \
          --format mp3 \
          --bitrate 320k \
          --output "$MUSIC_DIR/{artist}/{album}/{track-number} - {title}.{output-ext}"
      else
        TARGET="$INPUT"
        if [[ "$INPUT" != http://* && "$INPUT" != https://* ]]; then
          TARGET="ytsearch1:$INPUT"
        fi
        PLAYLIST_FLAG="--yes-playlist"
        if [[ "$TARGET" == *"watch?v="* && "$TARGET" == *"list=RD"* ]]; then
          PLAYLIST_FLAG="--no-playlist"
        fi
        echo ">> Baixando via yt-dlp (áudio 320k + tags + capa JPG -> $MUSIC_DIR)..."
        yt-dlp \
          --js-runtimes deno \
          --remote-components ejs:github \
          --ffmpeg-location "${pkgs.ffmpeg}/bin" \
          --extract-audio \
          --audio-format mp3 \
          --audio-quality 0 \
          --embed-metadata \
          --embed-thumbnail \
          --convert-thumbnails jpg \
          --ignore-errors \
          "$PLAYLIST_FLAG" \
          --output "$MUSIC_DIR/%(artist,uploader)s/%(album,playlist_title|Singles)s/%(playlist_index&{:02d} - |)s%(title)s.%(ext)s" \
          "$TARGET"
        find "$MUSIC_DIR" -type d -empty -delete 2>/dev/null || true
      fi

      echo ">> Concluído! Arquivos salvos em: $MUSIC_DIR"
    '';
  };

  # Sincroniza ~/music com o cartão microSD / DAP FiiO sem duplicar arquivos
  # (compatível com FAT32/exFAT: sem symlinks/permissões POSIX e janela de 2s)
  fiio-sync = pkgs.writeShellApplication {
    name = "fiio-sync";
    runtimeInputs = with pkgs; [
      rsync
      coreutils
      findutils
    ];
    text = ''
      set -euo pipefail

      SRC="$HOME/music/"
      DEST="''${1:-}"

      if [ -z "$DEST" ]; then
        MEDIA_BASE="/run/media/$USER"
        if [ -d "$MEDIA_BASE" ]; then
          MOUNTS=()
          while IFS= read -r dir; do
            MOUNTS+=("$dir")
          done < <(find "$MEDIA_BASE" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort)

          if [ "''${#MOUNTS[@]}" -eq 1 ]; then
            DEST="''${MOUNTS[0]}/Music"
          elif [ "''${#MOUNTS[@]}" -gt 1 ]; then
            echo "Mais de um dispositivo montado em $MEDIA_BASE:"
            printf '  - %s\n' "''${MOUNTS[@]}"
            echo "Passe o destino desejado: fiio-sync /run/media/$USER/<NOME>/Music"
            exit 1
          fi
        fi
      fi

      if [ -z "$DEST" ]; then
        echo "Nenhum cartão/DAP detectado em /run/media/$USER."
        echo "Conecte o FiiO ou o cartão microSD (abra no Thunar para montar) e rode:"
        echo "  fiio-sync"
        echo "Ou informe o caminho manualmente:"
        echo "  fiio-sync /caminho/do/fiio/Music"
        exit 1
      fi

      mkdir -p "$DEST"
      echo ">> Sincronizando $SRC -> $DEST ..."
      rsync -rtv --modify-window=2 --progress --ignore-existing "$SRC" "$DEST/"
      sync
      echo ">> Sincronização concluída! Já pode ejetar com segurança."
    '';
  };
in {
  home.packages = [
    # Download de músicas (FLAC/MP3 lossless via Soulseek + yt-dlp atualizado + spotdl)
    pkgs.nicotine-plus
    yt-dlp-latest
    pkgs.spotdl
    pkgs.ffmpeg
    pkgs.deno

    # Organização de tags ID3/Vorbis e capas de álbum para o FiiO
    pkgs.picard
    pkgs.rsync

    # Atalhos simples de terminal (1 palavra)
    dlm
    fiio-sync
  ];
}
