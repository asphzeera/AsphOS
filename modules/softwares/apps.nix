{ den, ... }: {
  den.aspects.apps = {
    nixos = { pkgs, ... }:{
      environment.systemPackages = [
        pkgs.shotcut
        pkgs.xournalpp
        pkgs.nicotine-plus
        pkgs.spotdl
        pkgs.lutris
        pkgs.nix-search-cli
        pkgs.discordo
        pkgs.equibop
        pkgs.is-fast
        pkgs.gemini-cli
        pkgs.qbittorrent
        pkgs.fd
        pkgs.heroic
        pkgs.firefox
      ];
      services.flatpak.enable = true;
    };
  };
}
