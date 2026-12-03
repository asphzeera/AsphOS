# Managed by NixApps (https://github.com/asphzeera/NixApps) — DO NOT EDIT MANUALLY
# Target: Home Manager | Channel: nixos-26.05
# Auto-adapts to both Home Manager (`home.packages`) and NixOS (`environment.systemPackages`).
{ pkgs, lib, options, ... }:
let
  managedPackages = with pkgs; [
    flatpak
    haruna
    kdePackages.kdenlive
    shotcut
  ];
in
{
  config = lib.mkMerge [
    (lib.optionalAttrs (options ? home && options.home ? packages) {
      home.packages = managedPackages;
    })
    (lib.optionalAttrs (options ? environment && options.environment ? systemPackages) {
      environment.systemPackages = managedPackages;
    })
  ];
}
