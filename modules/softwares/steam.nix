{ den, inputs, ... }:{
  den.aspects.steam = {
    includes = [
      # den.aspects.sunshine
    ];
    nixos = { pkgs, ... }:{
      programs.steam = {
        enable = true;
        remotePlay.openFirewall = true;
        dedicatedServer.openFirewall = true;
        package = pkgs.steam.override {
            extraPkgs = pkgs: [
              pkgs.gamescope
            ];
            extraEnv = {
              LD_AUDIT = "${
                inputs.SLSsteam.packages.${pkgs.stdenv.hostPlatform.system}.sls-steam
              }/SLSsteam.so";
            };
          };
          # This makes Proton-GE globally available to your Steam client
          extraCompatPackages = with pkgs; [
            proton-ge-bin
          ];
      };
    };
  };
}
