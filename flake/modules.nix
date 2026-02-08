{ self, ... }:
{
  flake = {
    homeModules = {
      default = self.homeModules.cursor;
      cursor = ../modules/home-manager;
    };
  };
}
