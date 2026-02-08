{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.cursor;
  jsonFormat = pkgs.formats.json { };
in
{
  options.programs.cursor = {
    enable = lib.mkEnableOption "Cursor, the AI code editor";

    package = lib.mkPackageOption pkgs "cursor-cli" {
      nullable = true;
      extraDescription = ''
        Set to `null` to not install the Cursor CLI system-wide.
      '';
    };

    mcpServers = lib.mkOption {
      type = lib.types.attrsOf jsonFormat.type;
      default = { };
      description = ''
        System-wide MCP (Model Context Protocol) servers configuration.
        Written to {file}`/etc/cursor/mcp.json`.
      '';
      example = {
        context7 = {
          type = "http";
          url = "https://mcp.context7.com/mcp";
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    environment = {
      systemPackages = lib.mkIf (cfg.package != null) [ cfg.package ];

      etc."cursor/mcp.json" = lib.mkIf (cfg.mcpServers != { }) {
        source = jsonFormat.generate "cursor-mcp.json" {
          mcpServers = cfg.mcpServers;
        };
      };
    };
  };
}
