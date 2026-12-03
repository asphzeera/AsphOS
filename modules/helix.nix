{ config, pkgs, ... }:

{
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
}
