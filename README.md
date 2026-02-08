# cursor-nix

Nix modules for configuring [Cursor](https://cursor.com) and [Cursor Agent](https://cursor.com/docs/cli).

Provides **NixOS**, **Home Manager**, and **nix-darwin** modules.

## Installation

### Flakes

Add `cursor-nix` to your flake inputs:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    cursor-nix = {
      url = "github:idjo/cursor-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

Then import the appropriate module:

#### Home Manager

```nix
{
  imports = [ cursor-nix.homeModules.cursor ];

  programs.cursor-agent = {
    enable = true;

    settings = {
      editor.vimMode = false;
      permissions.allow = [
        "Shell(git diff:*)"
        "Shell(git log:*)"
      ];
    };

    mcpServers = {
      context7 = {
        type = "http";
        url = "https://mcp.context7.com/mcp";
      };
    };

    rules = {
      code-style = ''
        ---
        description: "Code style guidelines"
        alwaysApply: true
        ---
        - Use consistent formatting
        - Follow language conventions
      '';
    };
  };
}
```

#### NixOS

```nix
{
  imports = [ cursor-nix.nixosModules.cursor ];

  programs.cursor = {
    enable = true;
  };
}
```

#### nix-darwin

```nix
{
  imports = [ cursor-nix.darwinModules.cursor ];

  programs.cursor = {
    enable = true;
  };
}
```

## Modules

### Home Manager: `programs.cursor-agent`

Full-featured configuration for Cursor Agent CLI, including:

| Option | Description |
|---|---|
| `enable` | Enable Cursor Agent configuration |
| `package` | The `cursor-cli` package to install |
| `settings` | JSON configuration merged into `~/.cursor/cli-config.json` |
| `mcpServers` | MCP server definitions for `~/.cursor/mcp.json` |
| `enableMcpIntegration` | Merge servers from `programs.mcp.servers` |
| `rules` / `rulesDir` | Cursor rules in `~/.cursor/rules/` |
| `agents` / `agentsDir` | Custom agents in `~/.cursor/agents/` |
| `commands` / `commandsDir` | Custom commands in `~/.cursor/commands/` |
| `skills` / `skillsDir` | Custom skills in `~/.cursor/skills/` |

### NixOS / nix-darwin: `programs.cursor`

System-wide Cursor configuration:

| Option | Description |
|---|---|
| `enable` | Enable system-wide Cursor configuration |
| `package` | The `cursor-cli` package to install |
| `mcpServers` | System-wide MCP server definitions |

## License

[MIT](LICENSE)
