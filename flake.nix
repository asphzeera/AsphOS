{
  description = "NixOS from Scratch";
  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    musnix = {
      url = "github:musnix/musnix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    whisper-dictation = {
      url = "github:jacopone/whisper-dictation";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    horizon = {
      url = "github:forge-sa/horizon-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixapps = {
      url = "github:asphzeera/NixApps";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    radmin-vpn-linux.url = "github:baptisterajaut/radmin-vpn-linux";
  };

  outputs = {
    self,
    nixpkgs,
    home-manager,
    antigravity-nix,
    musnix,
    whisper-dictation,
    radmin-vpn-linux,
    ...
  } @ inputs: {
    nixosConfigurations.avmonster = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = {inherit inputs;};
      modules = [
        {nixpkgs.overlays = [radmin-vpn-linux.overlays.default];}
        ./configuration.nix
        musnix.nixosModules.musnix
        home-manager.nixosModules.home-manager

        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.asaph = import ./home.nix;
            backupFileExtension = "backup";
            extraSpecialArgs = {inherit inputs;};
          };
        }
      ];
    };
  };
}
