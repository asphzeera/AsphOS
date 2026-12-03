{
  config,
  pkgs,
  inputs,
  lib,
  ...
}: let
  system = pkgs.stdenv.hostPlatform.system;
  baseWhisperDictation =
    inputs.whisper-dictation.lib.${system}.mkWhisperDictation pkgs.whisper-cpp-vulkan;

  typelibPath = lib.makeSearchPath "lib/girepository-1.0" [
    pkgs.gtk4
    pkgs.gtk4-layer-shell
    pkgs.gobject-introspection
    pkgs.graphene
    pkgs.pango.out
    pkgs.gdk-pixbuf
    pkgs.harfbuzz
  ];

  whisperDictationPt = baseWhisperDictation.overrideAttrs (old: {
    pname = "whisper-dictation-pt-vulkan";
    buildInputs =
      (old.buildInputs or [])
      ++ [
        pkgs.wtype
        pkgs.wl-clipboard
        pkgs.gtk4-layer-shell
        pkgs.graphene
        pkgs.pango
        pkgs.gdk-pixbuf
        pkgs.harfbuzz
      ];

    postPatch = ''
      # Add F1-F12 keys to config.py KEY_MAP
      substituteInPlace src/whisper_dictation/config.py \
        --replace-fail '"semicolon": ecodes.KEY_SEMICOLON,' '"semicolon": ecodes.KEY_SEMICOLON, "f1": ecodes.KEY_F1, "f2": ecodes.KEY_F2, "f3": ecodes.KEY_F3, "f4": ecodes.KEY_F4, "f5": ecodes.KEY_F5, "f6": ecodes.KEY_F6, "f7": ecodes.KEY_F7, "f8": ecodes.KEY_F8,'

      cat > src/whisper_dictation/paste.py << 'EOF'
      """
      Text pasting module optimized for Wayland (Niri/Hyprland/Sway) and Portuguese UTF-8 via wtype + wl-copy
      """

      import logging
      import subprocess
      import time

      logger = logging.getLogger(__name__)


      class TextPaster:
          """Pastes text into active window using wtype (Wayland virtual-keyboard) and wl-copy"""

          def __init__(self, config):
              self.config = config

          def paste(self, text: str):
              """Paste text into active window with full UTF-8 / Portuguese accent support"""
              if not text:
                  return

              logger.info(f"Pasting text: {text[:50]}...")

              try:
                  time.sleep(self.config.get("typing.start_delay", 0.2))

                  # Copy to Wayland clipboard as backup (Ctrl+V / cliphist)
                  try:
                      subprocess.run(
                          ["wl-copy", "--", text],
                          check=False,
                          timeout=2,
                      )
                  except Exception as clip_err:
                      logger.debug(f"wl-copy backup failed: {clip_err}")

                  # Type directly via Wayland virtual-keyboard protocol (supports accents, terminals, GUI apps)
                  subprocess.run(
                      ["wtype", "--", text + " "],
                      check=True,
                      timeout=15,
                  )

                  logger.info("Text pasted successfully via wtype")

              except Exception as e:
                  logger.warning(f"wtype failed ({e}), falling back to ydotool")
                  key_delay = str(self.config.get("typing.key_delay", 10))
                  key_hold = str(self.config.get("typing.key_hold", 10))
                  subprocess.run(
                      ["ydotool", "type", "--key-delay", key_delay, "--key-hold", key_hold, text + " "],
                      check=True,
                  )
      EOF

      # Minimalist Dynamic Island UI anchored below the camera using Gtk4LayerShell
      cat > src/whisper_dictation/ui.py << 'EOF'
      """
      Minimalist Dynamic Island UI for Wayland (Gtk4LayerShell) anchored under the camera
      Styled with Catppuccin Mocha to match Noctalia & Niri
      """

      from ctypes import CDLL
      import logging
      import subprocess
      import time

      try:
          CDLL("libgtk4-layer-shell.so")
      except Exception:
          pass

      import gi

      gi.require_version("Gtk", "4.0")
      gi.require_version("Gdk", "4.0")
      try:
          gi.require_version("Gtk4LayerShell", "1.0")
          from gi.repository import Gtk4LayerShell
          HAS_LAYER_SHELL = True
      except Exception:
          HAS_LAYER_SHELL = False

      from gi.repository import Gdk, GLib, Gtk

      logger = logging.getLogger(__name__)

      ISLAND_CSS = """
      window.whisper-island-window {
        background: transparent;
      }
      box.island-pill {
        background-color: #11111b;
        border-radius: 999px;
        padding: 5px 14px;
        margin: 2px 6px;
        border: 1.5px solid #313244;
        transition: all 150ms ease-in-out;
      }
      box.island-recording {
        border-color: #f38ba8;
      }
      box.island-transcribing {
        border-color: #89b4fa;
      }
      box.island-success {
        border-color: #a6e3a1;
      }
      box.island-error {
        border-color: #fab387;
      }
      label.island-dot {
        font-family: "JetBrainsMono Nerd Font", monospace;
        font-size: 12px;
        font-weight: 800;
      }
      label.dot-rec {
        color: #f38ba8;
      }
      label.dot-rec-dim {
        color: #6c3b4aa0;
      }
      label.dot-wait {
        color: #89b4fa;
      }
      label.dot-ok {
        color: #a6e3a1;
      }
      label.dot-err {
        color: #fab387;
      }
      label.island-text {
        color: #cdd6f4;
        font-family: "JetBrainsMono Nerd Font", monospace;
        font-size: 11.5px;
        font-weight: 600;
      }
      """


      class DictationUI:
          """Minimalist Dynamic Island pill right below the top-center camera"""

          def __init__(self, config):
              self.config = config
              self.window = None
              self.pill_box = None
              self.dot_label = None
              self.text_label = None
              self.hide_timer_id = None
              self.tick_timer_id = None
              self.record_start = 0.0
              self.pulse_state = True
              self.is_toggle = False
              self._initialized = False

          def init_gtk(self):
              if self._initialized:
                  return
              try:
                  Gtk.init()
                  display = Gdk.Display.get_default()
                  if display is None:
                      logger.warning("No Wayland/Gdk display found, falling back to notify-send")
                      return

                  css_provider = Gtk.CssProvider()
                  css_provider.load_from_string(ISLAND_CSS)
                  Gtk.StyleContext.add_provider_for_display(
                      display, css_provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
                  )

                  self.window = Gtk.Window()
                  self.window.add_css_class("whisper-island-window")
                  self.window.set_decorated(False)
                  self.window.set_can_focus(False)
                  self.window.set_focusable(False)

                  if HAS_LAYER_SHELL and Gtk4LayerShell.is_supported():
                      Gtk4LayerShell.init_for_window(self.window)
                      Gtk4LayerShell.set_namespace(self.window, "whisper-island")
                      Gtk4LayerShell.set_layer(self.window, Gtk4LayerShell.Layer.OVERLAY)
                      Gtk4LayerShell.set_anchor(self.window, Gtk4LayerShell.Edge.TOP, True)
                      Gtk4LayerShell.set_margin(self.window, Gtk4LayerShell.Edge.TOP, 4)
                      Gtk4LayerShell.set_exclusive_zone(self.window, -1)
                      Gtk4LayerShell.set_keyboard_mode(
                          self.window, Gtk4LayerShell.KeyboardMode.NONE
                      )

                  self.pill_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
                  self.pill_box.add_css_class("island-pill")

                  self.dot_label = Gtk.Label(label="●")
                  self.dot_label.add_css_class("island-dot")

                  self.text_label = Gtk.Label(label="")
                  self.text_label.add_css_class("island-text")

                  self.pill_box.append(self.dot_label)
                  self.pill_box.append(self.text_label)
                  self.window.set_child(self.pill_box)
                  self.window.set_visible(False)
                  self._initialized = True
                  logger.info("Dynamic Island GTK4 LayerShell initialized")
              except Exception as e:
                  logger.error(f"Failed to initialize GTK Island: {e}")

          def _cancel_timers(self):
              if self.hide_timer_id is not None:
                  GLib.source_remove(self.hide_timer_id)
                  self.hide_timer_id = None
              if self.tick_timer_id is not None:
                  GLib.source_remove(self.tick_timer_id)
                  self.tick_timer_id = None

          def _set_style_state(self, pill_class: str, dot_class: str):
              for cls in ["island-recording", "island-transcribing", "island-success", "island-error"]:
                  self.pill_box.remove_css_class(cls)
              for cls in ["dot-rec", "dot-rec-dim", "dot-wait", "dot-ok", "dot-err"]:
                  self.dot_label.remove_css_class(cls)
              self.pill_box.add_css_class(pill_class)
              self.dot_label.add_css_class(dot_class)

          def _on_tick(self):
              if not self._initialized or not self.window.get_visible():
                  self.tick_timer_id = None
                  return False
              elapsed = int(time.monotonic() - self.record_start)
              mins, secs = divmod(elapsed, 60)
              self.pulse_state = not self.pulse_state
              self.dot_label.remove_css_class("dot-rec" if not self.pulse_state else "dot-rec-dim")
              self.dot_label.add_css_class("dot-rec" if self.pulse_state else "dot-rec-dim")
              suffix = " · livre" if self.is_toggle else ""
              self.text_label.set_text(f"{mins}:{secs:02d}{suffix}")
              return True

          def _hide_window(self):
              self.hide_timer_id = None
              if self.window is not None:
                  self.window.set_visible(False)
              return False

          def show_ready(self):
              logger.info("UI: Ready")

          def set_toggle_indicator(self, is_toggle: bool):
              self.is_toggle = is_toggle

          def show_recording(self):
              def _update():
                  if not self._initialized:
                      return False
                  self._cancel_timers()
                  self.record_start = time.monotonic()
                  self.pulse_state = True
                  self.is_toggle = False
                  self._set_style_state("island-recording", "dot-rec")
                  self.dot_label.set_text("●")
                  self.text_label.set_text("0:00")
                  self.window.set_visible(True)
                  self.window.present()
                  self.tick_timer_id = GLib.timeout_add(450, self._on_tick)
                  return False

              GLib.idle_add(_update)

          def show_transcribing(self):
              def _update():
                  if not self._initialized:
                      return False
                  self._cancel_timers()
                  self._set_style_state("island-transcribing", "dot-wait")
                  self.dot_label.set_text("◌")
                  self.text_label.set_text("···")
                  self.window.set_visible(True)
                  return False

              GLib.idle_add(_update)

          def show_success(self, text: str):
              def _update():
                  if not self._initialized:
                      return False
                  self._cancel_timers()
                  self._set_style_state("island-success", "dot-ok")
                  self.dot_label.set_text("●")
                  words = text.strip().split()
                  short = " ".join(words[:4]) + ("…" if len(words) > 4 else "")
                  self.text_label.set_text(short if short else "✓")
                  self.window.set_visible(True)
                  self.hide_timer_id = GLib.timeout_add(1100, self._hide_window)
                  return False

              GLib.idle_add(_update)

          def show_error(self, message: str):
              def _update():
                  if not self._initialized:
                      return False
                  self._cancel_timers()
                  self._set_style_state("island-error", "dot-err")
                  self.dot_label.set_text("●")
                  self.text_label.set_text(message)
                  self.window.set_visible(True)
                  self.hide_timer_id = GLib.timeout_add(1300, self._hide_window)
                  return False

              GLib.idle_add(_update)

          def close(self):
              def _update():
                  self._cancel_timers()
                  if self.window is not None:
                      self.window.set_visible(False)
                      self.window.close()
                  return False

              GLib.idle_add(_update)
      EOF

      cat > src/whisper_dictation/daemon.py << 'EOF'
      #!/usr/bin/env python3
      """
      Main daemon for whisper-dictation with GTK4 Dynamic Island and one-hand Super+F3/F4/F5 hotkeys
      """

      import argparse
      import logging
      import signal
      import sys
      import threading
      import time
      from pathlib import Path

      from evdev import InputDevice, ecodes, list_devices
      from gi.repository import GLib

      from .config import Config
      from .paste import TextPaster
      from .recorder import AudioRecorder
      from .transcriber import WhisperTranscriber
      from .ui import DictationUI

      logger = logging.getLogger(__name__)

      # Support Super + F3, Super + F4, and Super + F5 for comfortable left-hand reach
      TRIGGER_KEYS = {
          ecodes.KEY_F3,
          ecodes.KEY_F4,
          ecodes.KEY_F5,
      }


      class DictationDaemon:
          """Main daemon that coordinates all components"""

          def __init__(self, config_path: Path = None):
              self.config = Config(config_path)
              self.recorder = AudioRecorder(self.config)
              self.transcriber = WhisperTranscriber(self.config)
              self.ui = DictationUI(self.config)
              self.paster = TextPaster(self.config)

              self.keys_pressed = set()
              self.is_recording = False
              self.record_start_time = 0.0
              self.toggle_mode = False
              self.keyboard_device = None
              self.main_loop = None

          def _is_virtual_device(self, device_name):
              virtual_patterns = [
                  "virtual",
                  "ydotoold",
                  "xdotool",
                  "uinput",
                  "sleep button",
                  "power button",
                  "lid switch",
                  "video bus",
              ]
              return any(pattern.lower() in device_name.lower() for pattern in virtual_patterns)

          def _has_required_keys(self, capabilities):
              if ecodes.EV_KEY not in capabilities:
                  return False, False
              keys = capabilities[ecodes.EV_KEY]
              has_letters = ecodes.KEY_A in keys
              has_modifiers = (
                  ecodes.KEY_LEFTMETA in keys
                  or ecodes.KEY_RIGHTMETA in keys
                  or ecodes.KEY_LEFTCTRL in keys
              )
              return has_letters, has_modifiers

          def find_keyboard_device(self):
              configured_device = self.config.get_input_device()
              if configured_device:
                  logger.info(f"Looking for configured device: {configured_device}")
                  for device_path in list_devices():
                      try:
                          device = InputDevice(device_path)
                          if configured_device.lower() in device.name.lower() or configured_device == device_path:
                              logger.info(f"Found configured device: {device.name} at {device_path}")
                              return device
                      except (OSError, PermissionError):
                          continue
                  logger.warning(f"Configured device '{configured_device}' not found! Falling back to auto-detection.")

              # Prefer kanata if present, otherwise physical keyboard
              for device_path in list_devices():
                  try:
                      device = InputDevice(device_path)
                      if "kanata" in device.name.lower():
                          logger.info(f"Auto-selected kanata device: {device.name} at {device_path}")
                          return device
                  except (OSError, PermissionError):
                      continue

              for device_path in list_devices():
                  try:
                      device = InputDevice(device_path)
                      has_letters, has_modifiers = self._has_required_keys(device.capabilities())
                      if has_letters and has_modifiers and not self._is_virtual_device(device.name):
                          logger.info(f"Auto-selected keyboard: {device.name} at {device_path}")
                          return device
                  except (OSError, PermissionError):
                      continue

              return None

          def start_recording(self):
              if self.is_recording:
                  return
              logger.info("Starting recording...")
              self.is_recording = True
              self.record_start_time = time.monotonic()
              self.toggle_mode = False
              self.ui.show_recording()
              self.recorder.start()

          def stop_recording_and_transcribe(self):
              if not self.is_recording:
                  return
              logger.info("Stopping recording...")
              self.is_recording = False
              self.toggle_mode = False

              audio_file = self.recorder.stop()
              self.ui.show_transcribing()

              if not audio_file or not audio_file.exists() or audio_file.stat().st_size < 6000:
                  logger.warning("No audio recorded or file too small")
                  self.ui.show_error("vazio")
                  return

              hotkey_modifiers = set(self.config.get_hotkey_modifiers())

              def on_transcription_complete(text):
                  if text:
                      logger.info(f"Transcription: {text}")
                      wait_start = time.monotonic()
                      while (self.keys_pressed & hotkey_modifiers) and (time.monotonic() - wait_start < 1.0):
                          time.sleep(0.05)
                      self.paster.paste(text)
                      self.ui.show_success(text)
                  else:
                      logger.warning("No speech detected")
                      self.ui.show_error("sem fala")

              def on_transcription_error(error):
                  logger.error(f"Transcription error: {error}")
                  self.ui.show_error("erro")

              self.transcriber.transcribe_async(
                  audio_file, on_complete=on_transcription_complete, on_error=on_transcription_error
              )

          def on_key_event(self, event):
              if event.type != ecodes.EV_KEY:
                  return

              if event.value == 1:
                  self.keys_pressed.add(event.code)
              elif event.value == 0:
                  self.keys_pressed.discard(event.code)

              hotkey_modifiers = self.config.get_hotkey_modifiers()
              configured_key = self.config.get_hotkey_key()
              active_trigger_keys = TRIGGER_KEYS | {configured_key}

              has_modifiers = any(mod in self.keys_pressed for mod in hotkey_modifiers)

              # Key DOWN with Super held (or without Super if already in toggle mode to stop easily)
              if event.code in active_trigger_keys and event.value == 1:
                  if not self.is_recording and has_modifiers:
                      logger.info("🎤 HOTKEY DETECTED - Starting recording!")
                      self.start_recording()
                      return
                  elif self.is_recording and self.toggle_mode:
                      logger.info("🛑 TOGGLE HOTKEY DETECTED - Stopping recording!")
                      self.stop_recording_and_transcribe()
                      return

              # Allow Escape to finish when in toggle mode
              if self.is_recording and self.toggle_mode and event.code == ecodes.KEY_ESC and event.value == 1:
                  logger.info("🛑 ESC DETECTED - Stopping toggle recording!")
                  self.stop_recording_and_transcribe()
                  return

              # Key UP
              if event.code in active_trigger_keys and event.value == 0 and self.is_recording:
                  held_duration = time.monotonic() - self.record_start_time
                  if held_duration < 0.35 and not self.toggle_mode:
                      self.toggle_mode = True
                      self.ui.set_toggle_indicator(True)
                      logger.info("🔒 Quick tap detected: switched to hands-free toggle mode")
                  elif not self.toggle_mode:
                      logger.info("🛑 HOTKEY RELEASED - Stopping push-to-talk recording!")
                      self.stop_recording_and_transcribe()

          def _evdev_loop(self):
              try:
                  for event in self.keyboard_device.read_loop():
                      self.on_key_event(event)
              except Exception as e:
                  logger.error(f"Evdev loop error: {e}", exc_info=True)
                  if self.main_loop is not None:
                      GLib.idle_add(self.main_loop.quit)

          def run(self):
              logger.info("Starting Whisper Dictation daemon...")
              self.keyboard_device = self.find_keyboard_device()
              if not self.keyboard_device:
                  logger.error("Could not find keyboard device")
                  sys.exit(1)

              self.ui.init_gtk()
              self.main_loop = GLib.MainLoop()

              def cleanup(sig, frame):
                  logger.info("Shutting down...")
                  if self.is_recording:
                      self.recorder.stop()
                  self.ui.close()
                  if self.main_loop is not None and self.main_loop.is_running():
                      self.main_loop.quit()
                  sys.exit(0)

              signal.signal(signal.SIGINT, cleanup)
              signal.signal(signal.SIGTERM, cleanup)

              logger.info(f"Monitoring keyboard: {self.keyboard_device.name}")
              self.ui.show_ready()

              evdev_thread = threading.Thread(target=self._evdev_loop, daemon=True)
              evdev_thread.start()

              try:
                  self.main_loop.run()
              except KeyboardInterrupt:
                  cleanup(None, None)


      def main():
          parser = argparse.ArgumentParser(description="Whisper Dictation Daemon")
          parser.add_argument("-d", "--debug", action="store_true")
          parser.add_argument("-v", "--verbose", action="store_true")
          parser.add_argument("-l", "--language", type=str)
          parser.add_argument("-m", "--model", type=str)
          args = parser.parse_args()

          log_level = logging.WARNING
          if args.debug:
              log_level = logging.DEBUG
          elif args.verbose:
              log_level = logging.INFO

          logging.basicConfig(
              level=log_level, format="%(asctime)s - %(name)s - %(levelname)s - %(message)s"
          )

          daemon = DictationDaemon()
          if args.language:
              daemon.config.config["whisper"]["language"] = args.language
          if args.model:
              daemon.config.config["whisper"]["model"] = args.model
          daemon.run()


      if __name__ == "__main__":
          main()
      EOF
    '';

    installPhase = ''
      mkdir -p $out/bin
      mkdir -p $out/lib/whisper-dictation

      cp -r src/whisper_dictation $out/lib/whisper-dictation/

      makeWrapper ${
        (pkgs.python312.withPackages (ps:
          with ps; [
            evdev
            pygobject3
            pyaudio
            numpy
            scipy
            pyyaml
          ]))
      }/bin/python3 $out/bin/whisper-dictation \
        --add-flags "-m whisper_dictation" \
        --set PYTHONPATH "$out/lib/whisper-dictation" \
        --prefix PATH : ${
        pkgs.lib.makeBinPath [
          pkgs.whisper-cpp-vulkan
          pkgs.ffmpeg
          pkgs.wtype
          pkgs.wl-clipboard
          pkgs.ydotool
          pkgs.libnotify
        ]
      } \
        --prefix LD_LIBRARY_PATH : "${pkgs.gtk4-layer-shell}/lib" \
        --prefix GI_TYPELIB_PATH : "${typelibPath}"
    '';
  });
in {
  home.packages = [
    whisperDictationPt
    pkgs.wtype
    pkgs.wl-clipboard
  ];

  xdg.configFile."whisper-dictation/config.yaml" = {
    force = true;
    text = ''
      # Configuração do Whisper Dictation otimizada para NixOS + Niri + Kanata + GPU AMD Vulkan
      hotkey:
        modifiers:
          - super
        key: f4

      # Monitora o dispositivo virtual do Kanata para funcionar com Colemak e QWERTY
      input_device: "kanata"

      whisper:
        # Modelo 'base' (~142MB): rápido (1-2s com GPU Vulkan) e leve para 8GB de RAM
        model: base
        # Idioma fixado em Português para máxima velocidade e precisão
        language: pt
        # 6 threads físicas do AMD Ryzen 5 4600H
        threads: 6
        # Usa aceleração de GPU via Vulkan (AMD Radeon Vega)
        use_gpu: true

      ui:
        show_waveform: false
        theme: dark

      processing:
        remove_filler_words: false
        auto_capitalize: true
        auto_punctuate: false

      typing:
        key_delay: 0
        key_hold: 0
        start_delay: 0.2
    '';
  };

  systemd.user.services.whisper-dictation = {
    Unit = {
      Description = "Whisper Dictation - Ditado por voz local (Português + Vulkan GPU + Dynamic Island)";
      After = ["graphical-session.target" "pipewire.service"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "simple";
      ExecStart = "${whisperDictationPt}/bin/whisper-dictation --verbose";
      Restart = "on-failure";
      RestartSec = 3;
      Environment = [
        "PYTHONUNBUFFERED=1"
      ];
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };
}
