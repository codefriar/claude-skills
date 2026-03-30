---
name: sf-package1
description: Use when working with first-generation (1GP) Salesforce packages or package versions
allowed-tools: Read, Grep, Glob, Bash(sf package1 *:*)
---

# SF Package1 Commands

## Overview

Manage first-generation (1GP) Salesforce package versions — create new versions, check creation status, list existing versions, and display version details against a release org.

## Commands by Workflow

### Creating Package Versions

| Command                       | Purpose                                    | Key Flags                                                                                                                                                                                                                       |
| ----------------------------- | ------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `package1:version:create`     | Create a new 1GP package version           | `--package-id`_ `-i`, `--name`_ `-n`, `--target-org`\* `-o`, `--version` `-v`, `--managed-released` `-m`, `--description` `-d`, `--installation-key` `-k`, `--wait` `-w`, `--release-notes-url` `-r`, `--post-install-url` `-p` |
| `package1:version:create:get` | Check status of a version creation request | `--request-id`_ `-i`, `--target-org`_ `-o`                                                                                                                                                                                      |

### Listing and Inspecting Versions

| Command                    | Purpose                                           | Key Flags                                          |
| -------------------------- | ------------------------------------------------- | -------------------------------------------------- |
| `package1:version:list`    | List package versions for a package or entire org | `--target-org`\* `-o`, `--package-id` `-i`         |
| `package1:version:display` | Display details of a specific package version     | `--package-version-id`_ `-i`, `--target-org`_ `-o` |

## Common Patterns

```bash
# Create an unmanaged first-generation package version
sf package1:version:create --package-id 033xxxxxxxxxxxx --name "Release 2.1" --version 2.1 --target-org myorg@example.com

# Create a managed-released package version with installation key and wait up to 30 minutes
sf package1:version:create --package-id 033xxxxxxxxxxxx --name "GA Release 3.0" --version 3.0 --managed-released --installation-key s3cretKey --wait 30 --target-org myorg@example.com

# Check the status of a package version creation request
sf package1:version:create:get --request-id 0HDxxxxxxxxxxxx --target-org myorg@example.com

# List all first-generation package versions in an org
sf package1:version:list --target-org myorg@example.com

# List versions for a specific package
sf package1:version:list --package-id 033xxxxxxxxxxxx --target-org myorg@example.com

# Display details about a specific package version (JSON output)
sf package1:version:display --package-version-id 04txxxxxxxxxxxx --target-org myorg@example.com --json
```

## Quick Reference

| Command                       | Purpose                                                      | Required Flags                           |
| ----------------------------- | ------------------------------------------------------------ | ---------------------------------------- |
| `package1:version:create`     | Create a first-generation package version in the release org | `--package-id`, `--name`, `--target-org` |
| `package1:version:create:get` | Retrieve status of a package version creation request        | `--request-id`, `--target-org`           |
| `package1:version:display`    | Display details about a first-generation package version     | `--package-version-id`, `--target-org`   |
| `package1:version:list`       | List package versions for a package or the entire org        | `--target-org`                           |
