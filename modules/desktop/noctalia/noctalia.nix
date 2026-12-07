{ den, inputs, ... }: {
  den.aspects.noctalia = {
    nixos = { pkgs, ... }: {
      imports = [
        inputs.noctalia.nixosModules.default
        inputs.noctalia-greeter.nixosModules.default
      ];

      programs.noctalia = {
        enable = true;
        # Nota: `programs.noctalia.settings` só existe nos módulos homeModules/hjemModules,
        # não no módulo NixOS.
      };

      services.displayManager.noctalia-greeter = {
        enable = true;
        settings = {
          cursor = {
            theme = "Bibata-Modern-Ice";
            size = 24;
            path = "${pkgs.bibata-cursors}/share/icons";
          };
          keyboard = {
            layout = "br";
          };
        };
      };
    };
  };
}
