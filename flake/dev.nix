{ ... }:
{
  perSystem =
    { pkgs, ... }:
    {
      formatter = pkgs.nixfmt-rfc-style;

      devShells.default = pkgs.mkShellNoCC {
        packages = with pkgs; [
          nil
          nixfmt-rfc-style
        ];
      };
    };
}
