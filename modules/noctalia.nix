{ inputs, config, pkgs, ... }: 
{
     imports = [
      inputs.noctalia.homeModules.default
    ];	
    programs.noctalia = {
      enable = true;
      settings = {
        theme = {
      	  mode = "dark";
      	  source = "builtin";
      	  builtin = "Catppuccin";
      	};
      	wallpaper = {
      	  enable = false;
      	  default.path = "~/Images/Wallpaper/wallhaven-vpyekp.jpg";
      	};
      };
    };
}

