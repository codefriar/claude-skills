---
name: sf-agent
description: Use when creating, testing, previewing, publishing, or managing Agentforce agents or agent specs
allowed-tools: Read, Grep, Glob, Bash(sf agent *:*)
---

# SF Agent Commands

## Overview

Create, preview, test, publish, and manage Agentforce agents using agent specs, authoring bundles with Agent Script files, and automated test workflows.

## Commands by Workflow

### Agent Spec & Authoring

| Command                           | Purpose                                                           | Key Flags                                                                                      |
| --------------------------------- | ----------------------------------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `agent generate agent-spec`       | Generate a YAML agent spec describing the agent's role and topics | --type, --role, --company-name, --company-description, --output-file, --spec, --full-interview |
| `agent generate authoring-bundle` | Generate an authoring bundle (Agent Script) from a spec file      | --spec, --name, --api-name, --no-spec, --output-dir                                            |
| `agent validate authoring-bundle` | Validate that an Agent Script file compiles                       | --api-name                                                                                     |
| `agent publish authoring-bundle`  | Publish an authoring bundle to create/update an agent in the org  | --api-name, --skip-retrieve                                                                    |
| `agent create`                    | Create an agent directly from a spec file (not recommended)       | --name, --spec, --api-name, --preview                                                          |

### Agent Lifecycle

| Command            | Purpose                                         | Key Flags                  |
| ------------------ | ----------------------------------------------- | -------------------------- |
| `agent activate`   | Activate an agent to make it available to users | --api-name, --target-org\* |
| `agent deactivate` | Deactivate an agent for editing                 | --api-name, --target-org\* |

### Preview & Interaction

| Command                  | Purpose                                            | Key Flags                                                                      |
| ------------------------ | -------------------------------------------------- | ------------------------------------------------------------------------------ |
| `agent preview`          | Interactive conversation with an agent             | --api-name, --authoring-bundle, --use-live-actions, --apex-debug, --output-dir |
| `agent preview start`    | Start a programmatic preview session (beta)        | --api-name, --authoring-bundle, --use-live-actions                             |
| `agent preview send`     | Send a message to an active preview session (beta) | --utterance\*, --api-name, --session-id                                        |
| `agent preview end`      | End a preview session (beta)                       | --api-name, --authoring-bundle, --session-id                                   |
| `agent preview sessions` | List all cached preview sessions (beta)            | —                                                                              |

### Testing

| Command                    | Purpose                                          | Key Flags                                            |
| -------------------------- | ------------------------------------------------ | ---------------------------------------------------- |
| `agent generate test-spec` | Generate a test spec YAML file interactively     | --output-file, --from-definition                     |
| `agent test create`        | Create an agent test in the org from a test spec | --spec, --api-name, --preview, --force-overwrite     |
| `agent test list`          | List available agent tests in the org            | --target-org\*                                       |
| `agent test run`           | Start an agent test run                          | --api-name, --wait, --result-format, --output-dir    |
| `agent test results`       | Get results of a completed test run              | --job-id\*, --result-format, --output-dir, --verbose |
| `agent test resume`        | Resume a test run and view results               | --job-id, --use-most-recent, --wait, --result-format |

### Packaging

| Command                   | Purpose                                      | Key Flags                       |
| ------------------------- | -------------------------------------------- | ------------------------------- |
| `agent generate template` | Generate a BotTemplate for managed packaging | --agent-file*, --agent-version* |

## Common Patterns

```bash
# Generate an agent spec with role and company info
sf agent generate agent-spec --type customer --role "Handle customer complaints" --company-name "Coral Cloud" --company-description "Destination resort services" --output-file specs/agentSpec.yaml

# Generate an authoring bundle from the spec
sf agent generate authoring-bundle --spec specs/agentSpec.yaml --name "Resort Manager"

# Validate, publish, and activate an agent
sf agent validate authoring-bundle --api-name Resort_Manager
sf agent publish authoring-bundle --api-name Resort_Manager
sf agent activate --api-name Resort_Manager --target-org my-org

# Preview an agent interactively with live actions
sf agent preview --authoring-bundle Resort_Manager --use-live-actions

# Run agent tests and get results
sf agent test run --api-name Resort_Manager_Test --wait 10 --result-format json --output-dir ./test-results
```

## Quick Reference

| Command                           | Purpose                             | Required Flags                |
| --------------------------------- | ----------------------------------- | ----------------------------- |
| `agent generate agent-spec`       | Generate agent spec YAML            | --target-org                  |
| `agent generate authoring-bundle` | Generate authoring bundle from spec | --target-org                  |
| `agent generate test-spec`        | Generate test spec YAML             | —                             |
| `agent generate template`         | Generate BotTemplate for packaging  | --agent-file, --agent-version |
| `agent validate authoring-bundle` | Validate Agent Script compilation   | --target-org                  |
| `agent publish authoring-bundle`  | Publish bundle to org               | --target-org                  |
| `agent create`                    | Create agent from spec (legacy)     | --target-org                  |
| `agent activate`                  | Activate agent                      | --target-org                  |
| `agent deactivate`                | Deactivate agent                    | --target-org                  |
| `agent preview`                   | Interactive agent preview           | --target-org                  |
| `agent preview start`             | Start programmatic preview          | --target-org                  |
| `agent preview send`              | Send message to preview             | --utterance, --target-org     |
| `agent preview end`               | End preview session                 | --target-org                  |
| `agent preview sessions`          | List preview sessions               | —                             |
| `agent test create`               | Create test from spec               | --target-org                  |
| `agent test list`                 | List org tests                      | --target-org                  |
| `agent test run`                  | Run agent test                      | --target-org                  |
| `agent test results`              | Get test results                    | --job-id, --target-org        |
| `agent test resume`               | Resume test run                     | --target-org                  |
