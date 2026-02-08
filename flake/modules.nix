{ self, ... }:
{
  flake = {
    nixosModules = {
      default = self.nixosModules.cursor;
      cursor = ../modules/nixos;
    };

    homeModules = {
      default = self.homeModules.cursor;
      cursor = ../modules/home-manager;
    };

    darwinModules = {
      default = self.darwinModules.cursor;
      cursor = ../modules/nixos;
    };
  };
}
