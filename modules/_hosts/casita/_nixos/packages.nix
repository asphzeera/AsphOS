{ inputs, sources }: { pkgs, ... }: {
  environment.systemPackages = [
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
}
