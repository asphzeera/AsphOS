{ den, ... }: {
  den.aspects.apps = {
    nixos = { ... }: {
      services.flatpak.enable = true;
    };
  };
}
