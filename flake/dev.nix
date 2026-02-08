{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt;

      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          nil
          nixfmt
        ];
      };
    };
}
