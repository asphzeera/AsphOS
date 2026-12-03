{
  pkgs,
  lib,
  ...
}: let
  # Instala um kit (zip/tar local ou URL) em ~/.local/share/drumkits/<nome>
  # Uso: drumkit-install <arquivo|URL> [nome]
  drumkit-install = pkgs.writeShellApplication {
    name = "drumkit-install";
    runtimeInputs = with pkgs; [curl unar coreutils findutils];
    text = ''
      if [ "$#" -lt 1 ]; then
        echo "uso: drumkit-install <arquivo.zip|URL> [nome]"
        exit 1
      fi

      src="$1"
      dest_root="$HOME/.local/share/drumkits"
      mkdir -p "$dest_root"

      tmp="$(mktemp -d)"
      trap 'rm -rf "$tmp"' EXIT

      case "$src" in
        http://*|https://*)
          curl -fL --progress-bar -o "$tmp/kit.archive" "$src"
          file="$tmp/kit.archive"
          ;;
        *)
          file="$src"
          ;;
      esac

      if [ "$#" -ge 2 ]; then
        name="$2"
      else
        name="$(basename "$src")"
        name="''${name%.*}"
      fi

      unar -q -D -o "$dest_root/$name" "$file"

      echo "Kit instalado em: $dest_root/$name"
      echo "Arquivos de kit encontrados:"
      find "$dest_root/$name" -maxdepth 3 \( -name '*.xml' -o -name '*.sfz' -o -name 'drumkit.xml' \) | head -20
    '';
  };

  # Diagnóstico rápido: a bateria está sendo reconhecida? Latência está ok?
  bateria-check = pkgs.writeShellApplication {
    name = "bateria-check";
    runtimeInputs = with pkgs; [usbutils alsa-utils pipewire gnugrep coreutils];
    text = ''
      echo "== Dispositivos USB (áudio/MIDI) =="
      lsusb | grep -i -E 'midi|audio|shelter|std|usb-midi' || echo "(nenhum encontrado — confira o cabo e se o módulo está ligado)"
      echo
      echo "== Portas MIDI ALSA =="
      aconnect -l
      echo
      echo "== Configuração de latência do PipeWire =="
      pw-metadata -n settings 0 | grep -E 'clock\.(rate|quantum|min-quantum|max-quantum)' || true
      echo
      echo "Dica: rode 'rtcqs' para ver sugestões de ajuste de tempo real."
    '';
  };

  # Mostra as notas MIDI que cada pad/prato envia (para mapear o kit).
  # Uso: bateria-monitor [nome-ou-client:porta]   (sem argumento, lista as portas)
  bateria-monitor = pkgs.writeShellApplication {
    name = "bateria-monitor";
    runtimeInputs = with pkgs; [alsa-utils];
    text = ''
      if [ "$#" -lt 1 ]; then
        aseqdump -l
        echo
        echo "Escolha uma porta e rode: bateria-monitor <client:porta>"
        exit 0
      fi
      echo "Batendo nos pads... (Ctrl+C para sair)"
      exec aseqdump -p "$1"
    '';
  };
in {
  ############################################################
  # musnix: áudio em tempo real
  ############################################################
  musnix = {
    enable = true;
    alsaSeq.enable = true; # carrega snd-seq / snd-rawmidi (MIDI da bateria)
    rtcqs.enable = true; # comando `rtcqs` para auditar o sistema
    # kernel.realtime fica desligado de propósito: recompila o kernel inteiro
    # (muito pesado em 8 GB de RAM) e com PipeWire + threadirqs não é necessário.
  };

  # O musnix força estes dois valores; aqui mantemos os SEUS (senão dá erro de
  # definição conflitante / gasta bateria à toa).
  boot.kernel.sysctl."vm.swappiness" = lib.mkForce 100; # zram
  powerManagement.cpuFreqGovernor = lib.mkForce null; # quem manda é o power-profiles-daemon

  ############################################################
  # PipeWire de baixa latência (128 amostras @ 48 kHz ≈ 2,7 ms)
  ############################################################
  services.pipewire = {
    extraConfig.pipewire."92-low-latency" = {
      "context.properties" = {
        "default.clock.rate" = 48000;
        "default.clock.quantum" = 128;
        "default.clock.min-quantum" = 64;
        "default.clock.max-quantum" = 1024;
      };
    };
    extraConfig.pipewire-pulse."92-low-latency" = {
      "pulse.properties" = {
        "pulse.min.req" = "128/48000";
        "pulse.default.req" = "128/48000";
        "pulse.min.quantum" = "128/48000";
      };
      "stream.properties" = {
        "node.latency" = "128/48000";
        "resample.quality" = 1;
      };
    };

    # Não suspender a saída de áudio quando ociosa: evita o atraso/estalo na
    # primeira batida depois de um tempo em silêncio.
    wireplumber.extraConfig."51-no-suspend" = {
      "monitor.alsa.rules" = [
        {
          matches = [{"node.name" = "~alsa_output.*";}];
          actions.update-props = {
            "session.suspend-timeout-seconds" = 0;
          };
        }
      ];
    };
  };

  ############################################################
  # Software
  ############################################################
  environment.systemPackages = with pkgs; [
    # Baterias / samplers
    hydrogen # bateria + sequenciador, já vem com kits (GMRockKit etc.)
    drumgizmo # sampler multi-mic realista (precisa de kits: drumkit-install)
    sfizz # player SFZ (plugin LV2/VST3 + cliente JACK)
    sfizz-ui
    x42-avldrums # kit/plugin LV2 de bateria acústica leve
    drumkv1 # sampler de bateria (LV2/JACK)
    geonkick # sintetizador de bateria

    # SoundFont GM (rápido para testar qualquer kit General MIDI)
    qsynth
    fluidsynth
    soundfont-fluid

    # Gravação e host de plugins
    ardour
    carla

    # Efeitos úteis para bateria (compressor, EQ, gate, reverb)
    lsp-plugins

    # Treino
    klick # metrônomo

    # Utilitários MIDI/áudio
    alsa-utils # aconnect, aseqdump, amidi
    qpwgraph # grafo de conexões PipeWire/JACK/MIDI

    # Scripts deste módulo
    drumkit-install
    bateria-check
    bateria-monitor
  ];
}
