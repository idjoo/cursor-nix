# Architecture

Technical documentation of the `cursor.nix` module architecture.

## Overview

```
cursor.nix/
├── flake.nix                    # Flake entrypoint
├── flake/
│   ├── default.nix              # Imports all flake modules
│   ├── modules.nix              # Exports homeModules
│   └── dev.nix                  # Development shell & formatter
└── modules/
    └── home-manager/
        ├── default.nix          # Module aggregator
        ├── cursor.nix           # Main Cursor editor module
        └── cursor-cli.nix       # Cursor Agent CLI module
```

## Flake Structure

### Entrypoint (`flake.nix`)

The flake uses [flake-parts](https://github.com/hercules-ci/flake-parts) for modular configuration:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = { ... };
    systems.url = "github:nix-systems/default";
  };

  outputs = { flake-parts, systems, ... }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import systems;
      imports = [ ./flake ];
    };
}
```

**Design Rationale:**
- `flake-parts` enables splitting flake configuration across multiple files
- `systems` provides default supported platforms
- The `./flake` import pulls in all configuration modules

### Module Exports (`flake/modules.nix`)

```nix
{ self, ... }:
{
  flake = {
    homeModules = {
      default = self.homeModules.cursor;
      cursor = ../modules/home-manager;
    };
  };
}
```

This exports:
- `homeModules.cursor` → Full module at `modules/home-manager/`
- `homeModules.default` → Alias for convenience

### Development Environment (`flake/dev.nix`)

```nix
{
  perSystem = { pkgs, ... }: {
    formatter = pkgs.nixfmt;
    devShells.default = pkgs.mkShellNoCC {
      packages = with pkgs; [ nil nixfmt ];
    };
  };
}
```

Provides:
- `nix fmt` → Formats all Nix files with `nixfmt`
- `nix develop` → Shell with `nil` (LSP) and `nixfmt`

---

## Home Manager Module Structure

### Module Aggregator (`modules/home-manager/default.nix`)

```nix
{
  imports = [
    ./cursor.nix
    ./cursor-cli.nix
  ];
}
```

Combines the editor and CLI modules into a single importable unit.

### Cursor Editor Module (`cursor.nix`)

**Responsibility:** Manages Cursor editor configuration, MCP servers, rules, agents, commands, and skills.

#### Option Definitions

```
programs.cursor
├── enable              :: bool
├── package             :: package | null
├── enableMcpIntegration :: bool
├── mcpServers          :: attrsOf JSON
├── rules               :: attrsOf (lines | path)
├── rulesDir            :: path | null
├── agents              :: attrsOf (lines | path)
├── agentsDir           :: path | null
├── commands            :: attrsOf (lines | path)
├── commandsDir         :: path | null
├── skills              :: attrsOf (lines | path)
└── skillsDir           :: path | null
```

#### MCP Server Transformation

When `enableMcpIntegration = true`, servers from `programs.mcp.servers` are transformed:

```nix
transformedMcpServers = lib.optionalAttrs (cfg.enableMcpIntegration && config.programs.mcp.enable) (
  lib.mapAttrs (name: server:
    (removeAttrs server [ "disabled" ])
    // (lib.optionalAttrs (server ? url) { type = "http"; })
    // (lib.optionalAttrs (server ? command) { type = "stdio"; })
    // { enabled = !(server.disabled or false); }
  ) config.programs.mcp.servers
);

mergedMcpServers = transformedMcpServers // cfg.mcpServers;  # Cursor takes precedence
```

**Transformation Flow:**

```
programs.mcp.servers          programs.cursor.mcpServers
        │                               │
        ▼                               │
┌─────────────────┐                     │
│ Transform:      │                     │
│ - Add type      │                     │
│ - disabled→!enabled                   │
└────────┬────────┘                     │
         │                              │
         ▼                              ▼
    ┌────────────────────────────────────┐
    │        Merge (cursor wins)         │
    └────────────────────────────────────┘
                     │
                     ▼
            ~/.cursor/mcp.json
```

#### File Generation Strategy

The module uses different strategies based on content type:

| Input Type | Strategy                                    |
| ---------- | ------------------------------------------- |
| Inline `string` | `home.file."path".text = content;`     |
| `path` (file)   | `home.file."path".source = path;`      |
| `path` (dir)    | `home.file."path" = { source; recursive = true; };` |

**Skills Special Case:**

```nix
lib.mapAttrs' (name: content:
  if lib.isPath content && lib.pathIsDirectory content then
    # Directory: symlink entire directory
    lib.nameValuePair ".cursor/skills/${name}" {
      source = content;
      recursive = true;
    }
  else
    # File or string: create SKILL.md inside skill directory
    lib.nameValuePair ".cursor/skills/${name}/SKILL.md" (
      if lib.isPath content then { source = content; } else { text = content; }
    )
) cfg.skills
```

#### Assertions

```nix
assertions = [
  {
    assertion = !(cfg.rules != { } && cfg.rulesDir != null);
    message = "Cannot specify both `programs.cursor.rules` and `programs.cursor.rulesDir`";
  }
  # ... similar for agents, commands, skills
];
```

### Cursor CLI Module (`cursor-cli.nix`)

**Responsibility:** Manages Cursor Agent CLI configuration.

#### Option Definitions

```
programs.cursor.cli
├── enable    :: bool
├── package   :: package | null
└── settings  :: JSON
```

#### Configuration Strategy

Unlike editor config (declarative files), CLI config is **merged** at activation time:

```nix
activation.cursorCliConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
  config_path="${config.home.homeDirectory}/.cursor/cli-config.json"
  mkdir -p "$(dirname "$config_path")"

  if [ ! -e "$config_path" ]; then
    echo '{}' > "$config_path"
  fi

  # Merge static config with existing, preserving runtime settings
  if ! ${jq} -S '. * $static[0]' \
      --slurpfile static ${staticSettings} \
      "$config_path" > "$config_path.tmp" 2>/dev/null; then
    # Fallback: use static config if merge fails
    ${jq} -S '.' ${staticSettings} > "$config_path.tmp"
  fi
  mv "$config_path.tmp" "$config_path"
'';
```

**Why Merge Instead of Replace?**

1. CLI config may contain runtime state (API keys, session data)
2. User may manually modify settings between rebuilds
3. Nix-managed settings take precedence while preserving others

**Activation Order:**

```
linkGeneration → cursorCliConfig
```

The activation runs after `linkGeneration` to ensure `~/.cursor/` exists.

---

## Data Flow

### Configuration Evaluation

```
┌─────────────────────────────────────────────────────────────┐
│                     User's home.nix                          │
├─────────────────────────────────────────────────────────────┤
│ programs.cursor = {                                          │
│   enable = true;                                             │
│   mcpServers.context7 = { type = "http"; url = "..."; };    │
│   rules.style = "...";                                       │
│   cli = {                                                    │
│     enable = true;                                           │
│     settings.editor.vimMode = true;                          │
│   };                                                         │
│ };                                                           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Module Evaluation                          │
├─────────────────────────────────────────────────────────────┤
│ cursor.nix:                                                  │
│   - Validates assertions                                     │
│   - Transforms MCP servers                                   │
│   - Generates home.file entries                              │
│                                                              │
│ cursor-cli.nix:                                              │
│   - Generates activation script                              │
│   - Adds package to home.packages                            │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                  Generated Configuration                     │
├─────────────────────────────────────────────────────────────┤
│ home.packages = [ pkgs.code-cursor pkgs.cursor-cli ];       │
│                                                              │
│ home.file = {                                                │
│   ".cursor/mcp.json".source = <derivation>;                 │
│   ".cursor/rules/style.md".text = "...";                    │
│ };                                                           │
│                                                              │
│ home.activation.cursorCliConfig = <script>;                  │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    home-manager switch                       │
├─────────────────────────────────────────────────────────────┤
│ 1. Install packages to profile                              │
│ 2. Symlink files to ~/.cursor/                              │
│ 3. Run activation scripts (merge cli-config.json)           │
└─────────────────────────────────────────────────────────────┘
```

### File System Layout

After `home-manager switch`:

```
~/.cursor/
├── mcp.json                 # MCP servers (symlink to store)
├── cli-config.json          # CLI settings (regular file, merged)
├── rules/
│   ├── style.md             # Inline rule (symlink or regular)
│   └── security.md          # External file (symlink)
├── agents/
│   └── reviewer.md
├── commands/
│   └── commit.md
└── skills/
    ├── pdf/
    │   └── SKILL.md         # Single-file skill
    └── data-analysis/       # Directory skill
        ├── SKILL.md
        ├── templates/
        └── examples/
```

---

## Extension Points

### Adding New Options

To add a new Cursor feature (e.g., `templates`):

1. **Add option in `cursor.nix`:**

```nix
options.programs.cursor = {
  # ... existing options ...

  templates = lib.mkOption {
    type = lib.types.attrsOf (lib.types.either lib.types.lines lib.types.path);
    default = { };
    description = "Custom templates for Cursor";
  };

  templatesDir = lib.mkOption {
    type = lib.types.nullOr lib.types.path;
    default = null;
    description = "Path to templates directory";
  };
};
```

2. **Add assertion:**

```nix
assertions = [
  # ... existing assertions ...
  {
    assertion = !(cfg.templates != { } && cfg.templatesDir != null);
    message = "Cannot specify both `programs.cursor.templates` and `programs.cursor.templatesDir`";
  }
];
```

3. **Add file generation:**

```nix
home.file = {
  # ... existing entries ...

  ".cursor/templates" = lib.mkIf (cfg.templatesDir != null) {
    source = cfg.templatesDir;
    recursive = true;
  };
}
// lib.mapAttrs' (name: content:
  lib.nameValuePair ".cursor/templates/${name}.md" (
    if lib.isPath content then { source = content; } else { text = content; }
  )
) cfg.templates;
```

### Adding New CLI Settings

CLI settings are passed through as JSON, so new settings are automatically supported. Document them in `API.md` as they become available.

---

## Testing

### Manual Testing

```bash
# Build the module
nix build .#homeModules.cursor

# Test in a VM or with home-manager
home-manager switch --flake .#username

# Verify generated files
cat ~/.cursor/mcp.json | jq .
cat ~/.cursor/cli-config.json | jq .
ls -la ~/.cursor/rules/
```

### Validation

```bash
# Format check
nix fmt -- --check .

# Evaluate without building
nix eval .#homeModules.cursor
```
