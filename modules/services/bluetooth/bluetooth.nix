{ den, ... }: {
  den.aspects.bluetooth = {
    nixos = { pkgs, ... }: {
      hardware.bluetooth = {
        enable = true;
        powerOnBoot = true;
        settings = {
          General = {
            Experimental = true;
            FastConnectable = true;
            JustWorksRepairing = "always";
            Privacy = "device";           };
          LE = {
            MinConnectionInterval = 7;
            MaxConnectionInterval = 9;
            ConnectionLatency = 0;
            ConnectionSupervisionTimeout = 200;
          };
        };
      };
      services.blueman.enable = true;
    };
  };
}
