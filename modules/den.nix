{ den, inputs, sources, ... }:
{
  imports = [ inputs.den.flakeModule ];

  den.default.nixos = {
    boot.loader.grub.enable = false;
  };

  den.hosts.x86_64-linux.casita.users = {
    asaph = { };
  };

  den.aspects.casita = {
    includes = [
      den.aspects.niri
      den.aspects.apps
      den.aspects.gaming
      den.aspects.widgets
      den.aspects.scripts
      den.aspects.terminal
      den.aspects.services
      den.aspects.bluetooth
    ];

    nixos =
      { pkgs, ... }:
      {
        imports = [ ./_nixos/configuration.nix ];
        environment.systemPackages = [
          pkgs.helix
          pkgs.tree
          pkgs.pavucontrol
          ((pkgs.callPackage "${sources.antigravity-nix}/pkgs/google-antigravity2.nix" {}).overrideAttrs (old: {
            installPhase = builtins.replaceStrings
              [ "if [ -f \"" ]
              [ "if false && [ -f \"" ]
              old.installPhase;
          }))
          (pkgs.callPackage "${sources.antigravity-nix}/pkgs/cli.nix" {})
          (inputs.ASSella.packages.${pkgs.stdenv.hostPlatform.system}.default.overridePythonAttrs (old: {
            propagatedBuildInputs = (old.propagatedBuildInputs or [ ]) ++ (with pkgs.python3Packages; [
              rich
              capstone
              configobj
              curl-cffi
              pycryptodome
              pyyaml
              pysocks
              wsproto
            ]);
          }))
        ];
      };
  };

  den.schema.user.includes = [ den.provides.define-user ];

  # user aspect
  den.aspects.asaph = {
    user.description = "Fortinho de Jesus";

    os = { pkgs, ... }:
      let
        gitconfig = pkgs.writeText "asaph-gitconfig" "[user]\n  name=Asaph\n";
      in
      {
        environment.systemPackages = [ ];
        systemd.tmpfiles.rules = [
          "L+ /home/asaph/.gitconfig - - - - ${gitconfig}"
        ];
      };
  };
}
