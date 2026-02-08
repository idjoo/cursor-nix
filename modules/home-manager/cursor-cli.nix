{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.cursor;
  cliCfg = cfg.cli;
  jsonFormat = pkgs.formats.json { };
in
{
  options.programs.cursor.cli = {
    enable = lib.mkEnableOption "Cursor Agent, Cursor's agentic coding CLI";

    package = lib.mkPackageOption pkgs "cursor-cli" {
      nullable = true;
      extraDescription = ''
        Set to `null` to not install the Cursor CLI.
      '';
    };

    settings = lib.mkOption {
      inherit (jsonFormat) type;
      default = { };
      example = {
        editor.vimMode = false;
        permissions = {
          allow = [
            "Shell(git diff:*)"
            "Shell(git log:*)"
          ];
          deny = [
            "Shell(rm:*)"
            "Read(.env*)"
          ];
        };
        network.useHttp1ForAgent = false;
        attribution = {
          attributeCommitsToAgent = false;
          attributePRsToAgent = false;
        };
      };
      description = ''
        JSON configuration for Cursor Agent CLI.

        The `version` field is always set to `1` and does not need to be specified.

        See <https://cursor.com/docs/cli/reference/configuration> for available options.
      '';
    };
  };

  config = lib.mkIf (cfg.enable && cliCfg.enable) {
    home = {
      packages = lib.mkIf (cliCfg.package != null) [ cliCfg.package ];

      activation = lib.mkIf (cliCfg.settings != { }) {
        cursorCliConfig =
          let
            staticSettings = jsonFormat.generate "cursor-cli-config.json" (
              {
                version = 1;
              }
              // cliCfg.settings
            );
            jq = lib.getExe pkgs.jq;
          in
          lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            config_path="${config.home.homeDirectory}/.cursor/cli-config.json"
            mkdir -p "$(dirname "$config_path")"
            if [ ! -e "$config_path" ]; then
              echo '{}' > "$config_path"
            fi
            if ! ${jq} -S '. * $static[0]' \
                --slurpfile static ${staticSettings} \
                "$config_path" > "$config_path.tmp" 2>/dev/null; then
              ${jq} -S '.' ${staticSettings} > "$config_path.tmp"
            fi
            mv "$config_path.tmp" "$config_path"
          '';
      };
    };
  };
}
