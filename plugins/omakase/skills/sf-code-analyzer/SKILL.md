---
name: sf-code-analyzer
description: Use when running static analysis, linting, or security scanning on Salesforce code
allowed-tools: Read, Grep, Glob, Bash(sf code-analyzer *:*)
---

# SF Code Analyzer Commands

## Overview

Analyze Salesforce code for quality issues, security vulnerabilities, and best practice violations using configurable rule engines like ESLint and retire-js. Supports rule filtering, custom configuration, and multiple output formats.

## Commands by Workflow

### Running Analysis

| Command                | Purpose                             | Key Flags                                                                                          |
| ---------------------- | ----------------------------------- | -------------------------------------------------------------------------------------------------- |
| `sf code-analyzer run` | Analyze code against selected rules | --rule-selector, --workspace, --target, --severity-threshold, --output-file, --config-file, --view |

### Discovering Rules

| Command                  | Purpose                           | Key Flags                                                                    |
| ------------------------ | --------------------------------- | ---------------------------------------------------------------------------- |
| `sf code-analyzer rules` | List available rules with details | --rule-selector, --workspace, --target, --view, --output-file, --config-file |

### Managing Configuration

| Command                   | Purpose                                       | Key Flags                                                            |
| ------------------------- | --------------------------------------------- | -------------------------------------------------------------------- |
| `sf code-analyzer config` | Display or export current configuration state | --rule-selector, --workspace, --target, --config-file, --output-file |

## Common Patterns

```bash
# Run recommended rules against all files in the current workspace
sf code-analyzer run

# Run all eslint rules on a specific folder with detailed output
sf code-analyzer run --rule-selector eslint --target ./force-app --view detail

# Run analysis with severity threshold (fail on high+ violations), output to CSV
sf code-analyzer run --rule-selector Recommended --severity-threshold 2 --output-file results.csv

# List all available rules across all engines with full details
sf code-analyzer rules --rule-selector all --view detail

# Export current configuration to a YAML file for customization
sf code-analyzer config --output-file code-analyzer.yml

# Run security-tagged eslint rules and all retire-js rules, output as SARIF
sf code-analyzer run --rule-selector eslint:Security --rule-selector retire-js --output-file results.sarif
```

## Key Concepts

- **Rule selectors**: Filter rules by engine, tag, severity, or name using colon-separated criteria (e.g., `eslint:Security:2`). Use `all` for everything, `Recommended` for curated defaults.
- **Severity levels**: 1 (Critical), 2 (High), 3 (Moderate). Use `--severity-threshold` to fail the command on violations at or above a level.
- **Workspace vs Target**: `--workspace` defines the full codebase context; `--target` narrows analysis to specific files within it. Targets must be within the workspace.
- **Config file**: Auto-detected from `code-analyzer.yml` or `code-analyzer.yaml` in the current folder, or specify with `--config-file`.
- **Output formats**: Supported extensions for `--output-file` on `run`: `.csv`, `.html`, `.json`, `.sarif`, `.xml`. For `rules`: `.json` only.

## Quick Reference

| Command                   | Purpose                            | Required Flags                                    |
| ------------------------- | ---------------------------------- | ------------------------------------------------- |
| `sf code-analyzer run`    | Analyze code for violations        | None (defaults: Recommended rules, workspace `.`) |
| `sf code-analyzer rules`  | List and inspect available rules   | None (defaults: Recommended rules)                |
| `sf code-analyzer config` | View or export configuration state | None (defaults: all rules)                        |
