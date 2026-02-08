# cursor.nix

[![Nix](https://img.shields.io/badge/Nix-5277C3?logo=nixos&logoColor=white)](https://nixos.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Nix modules for configuring [Cursor](https://cursor.com) and [Cursor Agent CLI](https://cursor.com/docs/cli).

Provides a **Home Manager** module under `programs.cursor` for declarative configuration of:
- MCP (Model Context Protocol) servers
- Custom rules, agents, commands, and skills
- Cursor Agent CLI settings and permissions

## Documentation

| Document | Description |
|----------|-------------|
| [API Reference](docs/API.md) | Complete options reference |
| [Architecture](docs/ARCHITECTURE.md) | Module internals and design |
| [Examples](docs/EXAMPLES.md) | Configuration patterns and recipes |

## Quick Start

### Installation

Add `cursor.nix` to your flake inputs:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    cursor-nix = {
      url = "github:idjoo/cursor.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

Import the module in your Home Manager configuration:

```nix
{ inputs, ... }:
{
  imports = [ inputs.cursor-nix.homeModules.cursor ];

  programs.cursor = {
    enable = true;
  };
}
```

### Basic Configuration

```nix
{
  programs.cursor = {
    enable = true;

    # MCP servers for extended capabilities
    mcpServers = {
      context7 = {
        type = "http";
        url = "https://mcp.context7.com/mcp";
      };
    };

    # Custom rules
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

    # Cursor Agent CLI
    cli = {
      enable = true;
      settings = {
        editor.vimMode = false;
        permissions.allow = [
          "Shell(git:*)"
          "Read(*)"
        ];
      };
    };
  };
}
```

## Options Overview

### `programs.cursor`

| Option | Type | Description |
|--------|------|-------------|
| `enable` | `bool` | Enable Cursor configuration |
| `package` | `package \| null` | Cursor editor package (set `null` to skip installation) |
| `mcpServers` | `attrsOf JSON` | MCP server definitions → `~/.cursor/mcp.json` |
| `enableMcpIntegration` | `bool` | Merge servers from `programs.mcp.servers` |
| `rules` / `rulesDir` | `attrsOf (str \| path)` / `path` | Cursor rules → `~/.cursor/rules/` |
| `agents` / `agentsDir` | `attrsOf (str \| path)` / `path` | Custom agents → `~/.cursor/agents/` |
| `commands` / `commandsDir` | `attrsOf (str \| path)` / `path` | Custom commands → `~/.cursor/commands/` |
| `skills` / `skillsDir` | `attrsOf (str \| path)` / `path` | Custom skills → `~/.cursor/skills/` |

### `programs.cursor.cli`

| Option | Type | Description |
|--------|------|-------------|
| `enable` | `bool` | Enable Cursor Agent CLI |
| `package` | `package \| null` | Cursor CLI package |
| `settings` | `JSON` | CLI configuration → `~/.cursor/cli-config.json` |

See the [API Reference](docs/API.md) for complete documentation.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Format with `nix fmt`
4. Submit a pull request

## License

[MIT](LICENSE)
