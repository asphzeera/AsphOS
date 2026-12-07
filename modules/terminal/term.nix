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
      
      users.users.asaph.shell = pkgs.zsh;
      
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };
      
      programs.nh = {
        enable = true;
      };
      
      environment.systemPackages = with pkgs; [
        helix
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
        fzf
        ncspot
        npins
        zsh-completions
      ];
    };
  };
}
