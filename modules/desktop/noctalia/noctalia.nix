{ den, ... }: {
  den.aspects.noctalia = {
    nixos = { sources, pkgs, config, ... }: {
      environment.systemPackages = [
        (pkgs.callPackage "${sources.noctalia}" {})
      ];
      programs.noctalia = {
        enable = true;
        settings = {
          theme = {
        	  mode = "dark";
        	  source = "builtin";
        	  builtin = "Catppuccin";
        	};
        };
      };
    };
  };
};
