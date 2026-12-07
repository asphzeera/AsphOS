{ den, ... }: {
  den.aspects.apps = {
    nixos = { pkgs, ... }:{
      environment.systemPackages = [
        pkgs.shotcut
        pkgs.notion-app-enhanced
        pkgs.xournalpp
        pkgs.obsidian
        pkgs.lutris
        pkgs.nix-search-cli
        pkgs.gemini-cli
        pkgs.fd
        pkgs.firefox
      ];
      services.flatpak.enable = true;
    };
  };
}
