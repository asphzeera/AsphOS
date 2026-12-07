{ den, inputs, sources, ... }:
{
  imports = [ inputs.den.flakeModule ];

  den.default.nixos = {
    boot.loader.grub.enable = false;
  };

  den.hosts.x86_64-linux.avmonster.users = {
    asaph = { };
  };

  den.hosts.x86_64-linux.casita.users = {
    asaph = { };
  };

  den.aspects.avmonster = {
    includes = [
      den.aspects.niri
      den.aspects.games
      den.aspects.steam
      den.aspects.config
      den.aspects.terminal
      den.aspects.noctalia
      den.aspects.bluetooth
    ];

    asaph.user = { pkgs, ... }: {
      packages = [
        pkgs.ripgrep
        pkgs.fd
        pkgs.spotify
        pkgs.gcc
        pkgs.foot
        pkgs.nix-search-cli
        pkgs.obsidian
        pkgs.tmux
        pkgs.sox
        pkgs.vinegar
        pkgs.qbittorrent
      ];
    };
    
    nixos =
      { pkgs, ... }:
      {
        imports = [ ./_hosts/avmonster/_nixos/avmonster.nix ];
        programs.zsh.shellAliases.upd = "sudo nixos-rebuild switch --flake ~/av-dotfiles#avmonster --show-trace";  
      };
  };

  den.aspects.casita = {
    includes = [
      den.aspects.niri
      den.aspects.rofi
      den.aspects.apps
      den.aspects.steam
      den.aspects.config
      den.aspects.widgets
      den.aspects.scripts
      den.aspects.terminal
      den.aspects.bluetooth
    ];

    nixos =
      { pkgs, ... }:
      {
        imports = [
          ./_hosts/casita/_nixos/casita.nix
          (import ./_hosts/casita/_nixos/packages.nix { inherit inputs sources; })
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
