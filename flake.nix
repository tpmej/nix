{
  description = "https://github.com/tpmej/nix";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-flatpak.url = "github:gmodena/nix-flatpak";
  };

  outputs = {nixpkgs, nix-flatpak, ...}: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      modules = [
        ./hardware-configuration.nix
        ./mono.nix
        ./ai.nix
        nix-flatpak.nixosModules.nix-flatpak
      ];
    };
  };
}
