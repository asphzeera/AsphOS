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
            
      programs.zsh = {
        enable = true;
        enableCompletion = true;
        autosuggestions = {
          enable = true;
          strategy = [ "history" "completion" ];
        };
        syntaxHighlighting.enable = true;
      };
            
      programs.starship = {
        enable = true;
      };
      
      programs.helix = {
        enable = true;
        extraPackages = with pkgs; [
          nil
          alejandra
          jdt-language-server
          gopls
          gotools
          prettier
          typescript-language-server
          vscode-langservers-extracted
          pyright
          black
          rust-analyzer
          clang-tools
          marksman
        ];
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
    };
  };
}
