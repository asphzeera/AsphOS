{ den, ... }: {
  den.aspects.bluetooth = {
    nixos = { pkgs, ... }: {
      # Suporte a Bluetooth (adaptador Intel Wireless 7260)
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
        settings = {
          General = {
            Experimental = true; # Exibe nível de bateria de dispositivos Bluetooth (como controles)
            FastConnectable = true;
            JustWorksRepairing = "always";
            Privacy = "device"; # Necessário para controles Xbox com firmware BLE (045E:0B20) não caírem em loop
          };
          LE = {
            MinConnectionInterval = 7;
            MaxConnectionInterval = 9;
            ConnectionLatency = 0;
            ConnectionSupervisionTimeout = 200;
          };
        };
      };

      # Driver Bluetooth para controles de Xbox One S/X e Series X|S
      # (mapeamento correto de botões, leitura de bateria e vibração nos gatilhos)
      hardware.xpadneo.enable = true;

      # Gerenciador gráfico Blueman (já inclui blueman-applet e ícone na bandeja do Waybar)
      services.blueman.enable = true;
    };
  };
}
