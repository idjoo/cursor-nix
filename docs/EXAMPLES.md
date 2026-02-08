# Examples

Practical examples and common configuration patterns for `cursor.nix`.

## Table of Contents

- [Basic Setup](#basic-setup)
- [MCP Servers](#mcp-servers)
- [Rules](#rules)
- [Agents](#agents)
- [Commands](#commands)
- [Skills](#skills)
- [CLI Configuration](#cli-configuration)
- [Complete Examples](#complete-examples)

---

## Basic Setup

### Minimal Configuration

```nix
{
  programs.cursor = {
    enable = true;
  };
}
```

### Without Package Installation

Use when Cursor is installed via another method (e.g., Flatpak, AppImage):

```nix
{
  programs.cursor = {
    enable = true;
    package = null;  # Don't install, just configure
  };
}
```

---

## MCP Servers

### HTTP Server

```nix
{
  programs.cursor.mcpServers = {
    context7 = {
      type = "http";
      url = "https://mcp.context7.com/mcp";
    };
  };
}
```

### STDIO Server (npx)

```nix
{
  programs.cursor.mcpServers = {
    playwright = {
      type = "stdio";
      command = "npx";
      args = [ "-y" "@playwright/mcp@latest" ];
    };
  };
}
```

### STDIO Server with Environment Variables

```nix
{
  programs.cursor.mcpServers = {
    database = {
      type = "stdio";
      command = "mcp-postgres";
      args = [ "--host" "localhost" "--port" "5432" ];
      env = {
        PGUSER = "developer";
        PGDATABASE = "myapp";
      };
    };
  };
}
```

### Integration with programs.mcp

Share MCP servers across multiple tools:

```nix
{
  programs.mcp = {
    enable = true;
    servers = {
      shared-context7 = {
        url = "https://mcp.context7.com/mcp";
      };
      shared-filesystem = {
        command = "npx";
        args = [ "-y" "@anthropic/mcp-filesystem" "/home/user" ];
      };
    };
  };

  programs.cursor = {
    enable = true;
    enableMcpIntegration = true;  # Import from programs.mcp

    # Cursor-specific servers (these take precedence)
    mcpServers = {
      playwright = {
        type = "stdio";
        command = "npx";
        args = [ "-y" "@playwright/mcp@latest" ];
      };
    };
  };
}
```

---

## Rules

### Inline Rule

```nix
{
  programs.cursor.rules = {
    code-style = ''
      ---
      description: "General code style guidelines"
      alwaysApply: true
      ---

      # Code Style

      - Use consistent formatting
      - Follow language idioms
      - Prefer explicit over implicit
      - Write self-documenting code
    '';
  };
}
```

### File-Type Specific Rule

```nix
{
  programs.cursor.rules = {
    nix = ''
      ---
      description: "Nix language conventions"
      globs: ["*.nix", "flake.nix", "default.nix"]
      ---

      # Nix Conventions

      - Use `lib.mkOption` for module options
      - Prefer `lib.mkIf` over `if-then-else` in module configs
      - Use `lib.optionalAttrs` for conditional attribute sets
      - Format with `nixfmt`
      - Prefer `callPackage` pattern for package definitions
    '';

    python = ''
      ---
      description: "Python conventions"
      globs: ["*.py"]
      ---

      # Python Conventions

      - Follow PEP 8 style guide
      - Use type hints for function signatures
      - Prefer `pathlib` over `os.path`
      - Use f-strings for string formatting
    '';
  };
}
```

### External Rule Files

```nix
{
  programs.cursor.rules = {
    security = ./rules/security.mdc;
    accessibility = ./rules/accessibility.mdc;
  };
}
```

### Rule Directory

```nix
{
  programs.cursor.rulesDir = ./cursor-rules;
}
```

Where `./cursor-rules/` contains:
```
cursor-rules/
├── code-style.md
├── security.md
└── testing.md
```

---

## Agents

### Code Review Agent

```nix
{
  programs.cursor.agents = {
    code-reviewer = ''
      ---
      name: code-reviewer
      description: Expert code review agent
      tools: Read, Grep, Glob
      ---

      You are a senior software engineer specializing in code reviews.

      ## Review Checklist

      1. **Correctness**: Does the code do what it's supposed to?
      2. **Security**: Are there any vulnerabilities?
      3. **Performance**: Are there obvious inefficiencies?
      4. **Maintainability**: Is the code readable and well-structured?
      5. **Testing**: Is there adequate test coverage?

      ## Output Format

      Organize findings by severity:
      - 🔴 Critical: Must fix before merge
      - 🟡 Warning: Should fix, but not blocking
      - 🔵 Suggestion: Nice to have improvements
    '';
  };
}
```

### Documentation Agent

```nix
{
  programs.cursor.agents = {
    docs-writer = ''
      ---
      name: docs-writer
      description: Technical documentation specialist
      tools: Read, Write, Glob, Grep
      ---

      You are a technical writer specializing in developer documentation.

      ## Documentation Standards

      - Write clear, concise explanations
      - Include practical code examples
      - Use consistent terminology
      - Structure with clear headings
      - Add cross-references where helpful

      ## Document Types

      - README files
      - API documentation
      - Architecture guides
      - Tutorial content
    '';
  };
}
```

---

## Commands

### Git Commit Command

```nix
{
  programs.cursor.commands = {
    commit = ''
      Create a git commit for the current staged changes.

      ## Requirements

      1. Use conventional commit format: `type(scope): description`
      2. Keep subject line under 50 characters
      3. Add body for complex changes
      4. Reference issue numbers if applicable

      ## Commit Types

      - `feat`: New feature
      - `fix`: Bug fix
      - `docs`: Documentation changes
      - `refactor`: Code refactoring
      - `test`: Adding tests
      - `chore`: Maintenance tasks
    '';
  };
}
```

### Explain Code Command

```nix
{
  programs.cursor.commands = {
    explain = ''
      Explain the selected code in detail.

      Cover the following:

      1. **Purpose**: What does this code accomplish?
      2. **Mechanism**: How does it work step by step?
      3. **Context**: Why might it be implemented this way?
      4. **Connections**: How does it relate to other parts of the codebase?
      5. **Improvements**: Are there potential enhancements?
    '';
  };
}
```

### Test Generation Command

```nix
{
  programs.cursor.commands = {
    test = ''
      Generate comprehensive tests for the selected code.

      ## Test Categories

      1. **Happy path**: Normal expected inputs
      2. **Edge cases**: Boundary conditions
      3. **Error cases**: Invalid inputs, exceptions
      4. **Integration**: Interaction with dependencies

      ## Guidelines

      - One assertion per test when practical
      - Descriptive test names
      - Arrange-Act-Assert structure
      - Mock external dependencies
    '';
  };
}
```

---

## Skills

### Single-File Skill

```nix
{
  programs.cursor.skills = {
    pdf-extraction = ''
      ---
      name: pdf-extraction
      description: Extract text and data from PDF files
      ---

      # PDF Extraction

      Use `pdfplumber` for reliable PDF text extraction:

      ```python
      import pdfplumber

      def extract_text(pdf_path: str) -> str:
          with pdfplumber.open(pdf_path) as pdf:
              return "\n".join(
                  page.extract_text() or ""
                  for page in pdf.pages
              )

      def extract_tables(pdf_path: str) -> list:
          tables = []
          with pdfplumber.open(pdf_path) as pdf:
              for page in pdf.pages:
                  tables.extend(page.extract_tables())
          return tables
      ```

      ## Dependencies

      ```bash
      pip install pdfplumber
      ```
    '';
  };
}
```

### External Skill File

```nix
{
  programs.cursor.skills = {
    xlsx = ./skills/xlsx.md;
  };
}
```

### Directory Skill

For skills with supporting files:

```nix
{
  programs.cursor.skills = {
    data-analysis = ./skills/data-analysis;
  };
}
```

Where `./skills/data-analysis/` contains:
```
data-analysis/
├── SKILL.md           # Required: skill definition
├── templates/
│   ├── report.py
│   └── visualization.py
└── examples/
    └── sample-analysis.ipynb
```

---

## CLI Configuration

### Basic CLI Setup

```nix
{
  programs.cursor = {
    enable = true;

    cli = {
      enable = true;
      settings = {
        editor.vimMode = false;
      };
    };
  };
}
```

### Permission Configuration

```nix
{
  programs.cursor.cli.settings = {
    permissions = {
      # Allowed operations
      allow = [
        "Shell(git:*)"           # All git commands
        "Shell(nix:*)"           # All nix commands
        "Shell(npm:*)"           # All npm commands
        "Read(*)"                # Read any file
      ];

      # Denied operations
      deny = [
        "Shell(rm -rf:*)"        # Prevent recursive delete
        "Shell(sudo:*)"          # No sudo
        "Read(.env*)"            # No reading .env files
        "Read(**/secrets/**)"    # No reading secrets directories
        "Write(.git/**)"         # No writing to .git
      ];
    };
  };
}
```

### Full CLI Configuration

```nix
{
  programs.cursor.cli.settings = {
    editor = {
      vimMode = true;
    };

    permissions = {
      allow = [
        "Shell(git diff:*)"
        "Shell(git log:*)"
        "Shell(git status:*)"
        "Shell(git add:*)"
        "Shell(git commit:*)"
        "Shell(nix build:*)"
        "Shell(nix develop:*)"
        "Read(*)"
      ];
      deny = [
        "Shell(git push --force:*)"
        "Shell(rm -rf:*)"
        "Read(.env*)"
      ];
    };

    network = {
      useHttp1ForAgent = false;
    };

    attribution = {
      attributeCommitsToAgent = false;
      attributePRsToAgent = false;
    };
  };
}
```

---

## Complete Examples

### Full-Featured Configuration

```nix
{ pkgs, ... }:
{
  programs.cursor = {
    enable = true;
    package = pkgs.code-cursor;

    # MCP Servers
    mcpServers = {
      context7 = {
        type = "http";
        url = "https://mcp.context7.com/mcp";
      };
      playwright = {
        type = "stdio";
        command = "npx";
        args = [ "-y" "@playwright/mcp@latest" ];
      };
    };

    # Rules
    rules = {
      general = ''
        ---
        description: "General coding guidelines"
        alwaysApply: true
        ---
        - Write clean, maintainable code
        - Follow project conventions
        - Include appropriate tests
      '';

      nix = ''
        ---
        description: "Nix-specific rules"
        globs: ["*.nix"]
        ---
        - Use lib functions when available
        - Format with nixfmt
      '';
    };

    # Custom Agents
    agents = {
      reviewer = ''
        ---
        name: reviewer
        description: Code review specialist
        tools: Read, Grep, Glob
        ---
        You are a code review expert.
      '';
    };

    # Commands
    commands = {
      commit = ''
        Create a conventional commit for staged changes.
      '';
    };

    # Skills
    skills = {
      pdf = ''
        ---
        name: pdf
        description: PDF processing
        ---
        Use pdfplumber for PDF extraction.
      '';
    };

    # CLI
    cli = {
      enable = true;
      package = pkgs.cursor-cli;
      settings = {
        editor.vimMode = true;
        permissions = {
          allow = [ "Shell(git:*)" "Read(*)" ];
          deny = [ "Shell(rm -rf:*)" ];
        };
      };
    };
  };
}
```

### Minimal Production Setup

```nix
{ pkgs, ... }:
{
  programs.cursor = {
    enable = true;

    mcpServers.context7 = {
      type = "http";
      url = "https://mcp.context7.com/mcp";
    };

    rules.security = ''
      ---
      description: "Security guidelines"
      alwaysApply: true
      ---
      - Never commit secrets or credentials
      - Validate all user inputs
      - Use parameterized queries
    '';

    cli = {
      enable = true;
      settings.permissions.deny = [
        "Read(.env*)"
        "Read(**/secrets/**)"
      ];
    };
  };
}
```

### Team Configuration with External Files

```nix
{ ... }:
{
  programs.cursor = {
    enable = true;

    # Team-managed configuration from repository
    rulesDir = ./team/cursor-rules;
    agentsDir = ./team/cursor-agents;
    commandsDir = ./team/cursor-commands;
    skillsDir = ./team/cursor-skills;

    # Project-specific MCP servers
    mcpServers = {
      internal-docs = {
        type = "http";
        url = "https://docs.internal.company.com/mcp";
      };
    };

    cli.enable = true;
  };
}
```
