{
  pkgs ? import <nixpkgs> {}
}:
  pkgs.stdenv.mkDerivation rec {
    pname = "adi1090x-plymouth";
    version = "0.0.1";

    src = pkgs.fetchgit {
      url = "https://github.com/adi1090x/plymouth-themes.git";
      hash = "sha256-e3lRgIBzDkKcWEp5yyRCzQJM6yyTjYC5XmNUZZroDuw=";
    };

    buildInputs = [
      pkgs.git
    ];

    configurePhase = ''
mkdir -p $out/share/plymouth/themes/
    '';

    buildPhase = ''
    '';

    installPhase = ''
  cp -r pack_4/rings $out/share/plymouth/themes
cat pack_4/rings/rings.plymouth | sed  "s@\/usr\/@$out\/@" > $out/share/plymouth/themes/rings/rings.plymouth
    '';
  }
