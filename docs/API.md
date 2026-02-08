# API Reference

Complete reference documentation for `cursor.nix` Home Manager modules.

## Module Overview

The `cursor.nix` flake exports Home Manager modules for configuring [Cursor](https://cursor.com) and the [Cursor Agent CLI](https://cursor.com/docs/cli).

### Exported Modules

| Module                      | Description                     |
| --------------------------- | ------------------------------- |
| `homeModules.cursor`        | Full Cursor + CLI configuration |
| `homeModules.default`       | Alias for `homeModules.cursor`  |

---

## `programs.cursor` Options

Main configuration for the Cursor editor and its ecosystem.

### `programs.cursor.enable`

Whether to enable Cursor configuration.

| Property    | Value                                    |
| ----------- | ---------------------------------------- |
| **Type**    | `boolean`                                |
| **Default** | `false`                                  |
| **Example** | `true`                                   |

```nix
programs.cursor.enable = true;
```

---

### `programs.cursor.package`

The Cursor editor package to install.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `package` or `null`                                      |
| **Default** | `pkgs.code-cursor`                                       |
| **Example** | `pkgs.code-cursor` or `null`                             |

Set to `null` to manage Cursor installation separately (e.g., via system package manager).

```nix
programs.cursor = {
  enable = true;
  package = null; # Don't install, use existing installation
};
```

---

### `programs.cursor.mcpServers`

MCP (Model Context Protocol) servers configuration. These servers extend Cursor's capabilities with external tools and data sources.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `attrsOf JSON`                                           |
| **Default** | `{}`                                                     |
| **Output**  | `~/.cursor/mcp.json`                                     |

**Server Types:**

| Type    | Description                      | Required Fields       |
| ------- | -------------------------------- | --------------------- |
| `http`  | HTTP-based MCP server            | `url`                 |
| `stdio` | Standard I/O process-based server| `command`, optionally `args` |

**Example:**

```nix
programs.cursor.mcpServers = {
  # HTTP server
  context7 = {
    type = "http";
    url = "https://mcp.context7.com/mcp";
  };

  # STDIO server with npx
  playwright = {
    type = "stdio";
    command = "npx";
    args = [ "-y" "@playwright/mcp@latest" ];
  };

  # STDIO server with environment variables
  filesystem = {
    type = "stdio";
    command = "npx";
    args = [ "-y" "@anthropic/mcp-filesystem" "/home/user/projects" ];
    env = {
      DEBUG = "true";
    };
  };

  # Disabled server (won't be activated)
  experimental = {
    type = "http";
    url = "https://experimental.example.com/mcp";
    enabled = false;
  };
};
```

---

### `programs.cursor.enableMcpIntegration`

Whether to merge MCP servers from `programs.mcp.servers` into Cursor's configuration.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `boolean`                                                |
| **Default** | `false`                                                  |

When enabled, servers defined in `programs.mcp.servers` are automatically transformed and merged. Cursor-specific servers (`programs.cursor.mcpServers`) take precedence over shared MCP servers.

**Transformation Rules:**

| Source Field | Cursor Field | Notes                        |
| ------------ | ------------ | ---------------------------- |
| `url`        | `url`        | Sets `type = "http"`         |
| `command`    | `command`    | Sets `type = "stdio"`        |
| `disabled`   | `enabled`    | Inverted boolean             |

```nix
{
  programs.mcp = {
    enable = true;
    servers.shared-server = {
      url = "https://shared.example.com/mcp";
    };
  };

  programs.cursor = {
    enable = true;
    enableMcpIntegration = true; # Includes shared-server
    mcpServers.cursor-only = {
      type = "http";
      url = "https://cursor-only.example.com/mcp";
    };
  };
}
```

---

### `programs.cursor.rules`

Cursor rule files for customizing AI behavior. Rules are stored in `~/.cursor/rules/`.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `attrsOf (lines | path)`                                 |
| **Default** | `{}`                                                     |
| **Output**  | `~/.cursor/rules/<name>.md`                              |

Rules support MDC (Markdown Components) frontmatter for metadata.

**Frontmatter Options:**

| Field         | Type      | Description                           |
| ------------- | --------- | ------------------------------------- |
| `description` | `string`  | Human-readable rule description       |
| `alwaysApply` | `boolean` | Apply rule to all conversations       |
| `globs`       | `list`    | File patterns that trigger this rule  |

**Example:**

```nix
programs.cursor.rules = {
  # Inline rule with frontmatter
  code-style = ''
    ---
    description: "Code style guidelines"
    alwaysApply: true
    ---
    - Use consistent formatting
    - Follow language conventions
    - Prefer explicit over implicit
  '';

  # Rule for specific file types
  nix-conventions = ''
    ---
    description: "Nix-specific conventions"
    globs: ["*.nix", "flake.nix"]
    ---
    - Use `lib.mkOption` for module options
    - Prefer `lib.mkIf` over `if-then-else`
    - Format with nixfmt
  '';

  # External file reference
  security = ./rules/security.mdc;
};
```

---

### `programs.cursor.rulesDir`

Path to a directory containing rule files. All files are symlinked to `~/.cursor/rules/`.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `path` or `null`                                         |
| **Default** | `null`                                                   |

> ⚠️ **Assertion**: Cannot use both `rules` and `rulesDir` simultaneously.

```nix
programs.cursor.rulesDir = ./cursor-rules;
```

---

### `programs.cursor.agents`

Custom agents for specialized tasks. Agents are stored in `~/.cursor/agents/`.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `attrsOf (lines | path)`                                 |
| **Default** | `{}`                                                     |
| **Output**  | `~/.cursor/agents/<name>.md`                             |

**Agent Frontmatter:**

| Field         | Type     | Description                           |
| ------------- | -------- | ------------------------------------- |
| `name`        | `string` | Agent identifier                      |
| `description` | `string` | What the agent does                   |
| `tools`       | `string` | Comma-separated list of allowed tools |

**Example:**

```nix
programs.cursor.agents = {
  code-reviewer = ''
    ---
    name: code-reviewer
    description: Specialized code review agent
    tools: Read, Edit, Grep, Glob
    ---

    You are a senior software engineer specializing in code reviews.

    ## Focus Areas
    - Code quality and maintainability
    - Security vulnerabilities
    - Performance implications
    - Test coverage
  '';

  documentation = ./agents/documentation.md;
};
```

---

### `programs.cursor.agentsDir`

Path to a directory containing agent files.

| Property    | Value                 |
| ----------- | --------------------- |
| **Type**    | `path` or `null`      |
| **Default** | `null`                |

> ⚠️ **Assertion**: Cannot use both `agents` and `agentsDir` simultaneously.

---

### `programs.cursor.commands`

Custom slash commands for Cursor. Commands are stored in `~/.cursor/commands/`.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `attrsOf (lines | path)`                                 |
| **Default** | `{}`                                                     |
| **Output**  | `~/.cursor/commands/<name>.md`                           |

Commands are invoked with `/command-name` in Cursor's chat interface.

**Example:**

```nix
programs.cursor.commands = {
  commit = ''
    Based on the current staged changes, create a git commit with:
    - A concise subject line (50 chars max)
    - Conventional commit format (feat:, fix:, etc.)
    - Optional body for complex changes
  '';

  explain = ''
    Explain the selected code in detail:
    1. What it does
    2. How it works
    3. Why it might be implemented this way
    4. Potential improvements
  '';

  fix-issue = ./commands/fix-issue.md;
};
```

---

### `programs.cursor.commandsDir`

Path to a directory containing command files.

| Property    | Value                 |
| ----------- | --------------------- |
| **Type**    | `path` or `null`      |
| **Default** | `null`                |

> ⚠️ **Assertion**: Cannot use both `commands` and `commandsDir` simultaneously.

---

### `programs.cursor.skills`

Custom skills (complex capabilities with supporting files). Skills are stored in `~/.cursor/skills/`.

| Property    | Value                                                    |
| ----------- | -------------------------------------------------------- |
| **Type**    | `attrsOf (lines | path)`                                 |
| **Default** | `{}`                                                     |

Skills can be:
- **Inline content**: Creates `~/.cursor/skills/<name>/SKILL.md`
- **File path**: Creates `~/.cursor/skills/<name>/SKILL.md`
- **Directory path**: Creates `~/.cursor/skills/<name>/` with all files

**Example:**

```nix
programs.cursor.skills = {
  # Inline skill
  pdf-processing = ''
    ---
    name: pdf-processing
    description: Extract text and tables from PDF files
    ---

    # PDF Processing

    Use pdfplumber for text extraction:
    ```python
    import pdfplumber
    with pdfplumber.open(path) as pdf:
        text = "".join(page.extract_text() for page in pdf.pages)
    ```
  '';

  # Single file skill
  xlsx = ./skills/xlsx.md;

  # Directory skill (includes SKILL.md + supporting files)
  data-analysis = ./skills/data-analysis;
};
```

---

### `programs.cursor.skillsDir`

Path to a directory containing skill directories.

| Property    | Value                 |
| ----------- | --------------------- |
| **Type**    | `path` or `null`      |
| **Default** | `null`                |

> ⚠️ **Assertion**: Cannot use both `skills` and `skillsDir` simultaneously.

---

## `programs.cursor.cli` Options

Configuration for the Cursor Agent CLI (`cursor-cli`).

### `programs.cursor.cli.enable`

Whether to enable the Cursor Agent CLI.

| Property    | Value      |
| ----------- | ---------- |
| **Type**    | `boolean`  |
| **Default** | `false`    |

> **Note**: Requires `programs.cursor.enable = true`.

```nix
programs.cursor = {
  enable = true;
  cli.enable = true;
};
```

---

### `programs.cursor.cli.package`

The Cursor CLI package to install.

| Property    | Value                    |
| ----------- | ------------------------ |
| **Type**    | `package` or `null`      |
| **Default** | `pkgs.cursor-cli`        |

```nix
programs.cursor.cli = {
  enable = true;
  package = null; # Use existing installation
};
```

---

### `programs.cursor.cli.settings`

JSON configuration for the Cursor Agent CLI. Stored in `~/.cursor/cli-config.json`.

| Property    | Value                                                                   |
| ----------- | ----------------------------------------------------------------------- |
| **Type**    | `JSON`                                                                  |
| **Default** | `{}`                                                                    |
| **Output**  | `~/.cursor/cli-config.json`                                             |
| **Docs**    | [CLI Configuration Reference](https://cursor.com/docs/cli/reference/configuration) |

> **Note**: The `version` field is automatically set to `1`.

**Available Settings:**

#### `editor`

| Setting   | Type      | Description              |
| --------- | --------- | ------------------------ |
| `vimMode` | `boolean` | Enable Vim keybindings   |

#### `permissions`

Control CLI access to files and commands.

| Setting | Type       | Description                |
| ------- | ---------- | -------------------------- |
| `allow` | `[string]` | Permitted operations       |
| `deny`  | `[string]` | Blocked operations         |

**Permission Patterns:**

| Pattern              | Description                        |
| -------------------- | ---------------------------------- |
| `Shell(cmd:*)"`      | Allow/deny shell command           |
| `Read(pattern)`      | Allow/deny reading files           |
| `Write(pattern)`     | Allow/deny writing files           |
| `Edit(pattern)`      | Allow/deny editing files           |

#### `network`

| Setting             | Type      | Description                |
| ------------------- | --------- | -------------------------- |
| `useHttp1ForAgent`  | `boolean` | Force HTTP/1.1 for agent   |

#### `attribution`

| Setting                   | Type      | Description                     |
| ------------------------- | --------- | ------------------------------- |
| `attributeCommitsToAgent` | `boolean` | Attribute git commits to agent  |
| `attributePRsToAgent`     | `boolean` | Attribute PRs to agent          |

**Complete Example:**

```nix
programs.cursor.cli.settings = {
  editor.vimMode = true;

  permissions = {
    allow = [
      "Shell(git diff:*)"
      "Shell(git log:*)"
      "Shell(git status:*)"
      "Shell(nix:*)"
      "Read(*)"
    ];
    deny = [
      "Shell(rm -rf:*)"
      "Shell(sudo:*)"
      "Read(.env*)"
      "Read(**/secrets/**)"
      "Write(.git/**)"
    ];
  };

  network.useHttp1ForAgent = false;

  attribution = {
    attributeCommitsToAgent = false;
    attributePRsToAgent = false;
  };
};
```

---

## Generated Files

Summary of files created by the module:

| Option                  | Output Path                            |
| ----------------------- | -------------------------------------- |
| `mcpServers`            | `~/.cursor/mcp.json`                   |
| `rules.<name>`          | `~/.cursor/rules/<name>.md`            |
| `rulesDir`              | `~/.cursor/rules/` (symlinked)         |
| `agents.<name>`         | `~/.cursor/agents/<name>.md`           |
| `agentsDir`             | `~/.cursor/agents/` (symlinked)        |
| `commands.<name>`       | `~/.cursor/commands/<name>.md`         |
| `commandsDir`           | `~/.cursor/commands/` (symlinked)      |
| `skills.<name>`         | `~/.cursor/skills/<name>/SKILL.md`     |
| `skills.<name>` (dir)   | `~/.cursor/skills/<name>/` (symlinked) |
| `skillsDir`             | `~/.cursor/skills/` (symlinked)        |
| `cli.settings`          | `~/.cursor/cli-config.json`            |

---

## Assertions

The module enforces the following constraints:

| Constraint                                      | Error Message                                                              |
| ----------------------------------------------- | -------------------------------------------------------------------------- |
| `rules` and `rulesDir` are mutually exclusive   | "Cannot specify both `programs.cursor.rules` and `programs.cursor.rulesDir`" |
| `agents` and `agentsDir` are mutually exclusive | "Cannot specify both `programs.cursor.agents` and `programs.cursor.agentsDir`" |
| `commands` and `commandsDir` are mutually exclusive | "Cannot specify both `programs.cursor.commands` and `programs.cursor.commandsDir`" |
| `skills` and `skillsDir` are mutually exclusive | "Cannot specify both `programs.cursor.skills` and `programs.cursor.skillsDir`" |
