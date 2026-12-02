{ den, ... }:{
  den.aspects.terminal = {
    nixos = { pkgs, ... }:{
      programs.foot = {
        enable = true;
      };
      programs.appimage = {
        enable = true;
        binfmt = true;
      };
      programs.bash = {
        promptInit = "\n[ -f ~/.cache/hellwal/variables.sh ] && source ~/.cache/hellwal/variables.sh\n[ -f ~/.cache/hellwal/terminal.sh ] && sh ~/.cache/hellwal/terminal.sh\n";
      };
      programs.zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestions = {
          enable = true;
          strategy = [ "history" "completion" ];
        };
        syntaxHighlighting.enable = true;
        interactiveShellInit = ''
          [ -f ~/.cache/hellwal/variables.sh ] && source ~/.cache/hellwal/variables.sh
          [ -f ~/.cache/hellwal/terminal.sh ] && sh ~/.cache/hellwal/terminal.sh

          # Menu interativo e autocomplete insensível a maiúsculas/minúsculas
          zstyle ':completion:*' menu select
          zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
        '';
      };
      programs.starship = {
        enable = true;
      };
      users.users.asaph.shell = pkgs.zsh;
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
      programs.nh = {
        enable = true;
      };
      environment.systemPackages = [
        pkgs.fzf
        pkgs.ncspot
        pkgs.npins
        pkgs.zsh-completions
      ];
      environment.shellAliases = {
        rb = "sudo nixos-rebuild switch --file /home/asaph/nixos/default.nix -A flake.nixosConfigurations.casita";
        cf = "cd /home/asaph/nixos/modules";
        niriN = "niri msg output HDMI-A-1 transform normal";
        niriL = "niri msg output HDMI-A-1 transform 90";
        suhx = "sudo -E hx";
        java-env = "nix flake init -t /home/asaph/nixos/templates#java";
        c-env = "nix flake init -t /home/asaph/nixos/templates#c";
      };
      systemd.tmpfiles.rules = [
        "d /home/asaph/.config/foot 0755 asaph users -"
        "d /home/asaph/.config/helix 0755 asaph users -"
        "L+ /home/asaph/.config/foot/foot.ini - - - - /home/asaph/nixos/modules/terminal/foot.ini"
        "L+ /home/asaph/.config/helix/config.toml - - - - /home/asaph/nixos/modules/terminal/helix/helix.toml"
        "L+ /home/asaph/.config/helix/languages.toml - - - - /home/asaph/nixos/modules/terminal/helix/languages.toml"
      ];
    };
  };
}
