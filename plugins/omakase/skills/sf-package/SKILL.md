---
name: sf-package
description: Use when creating, installing, promoting, or managing second-generation (2GP) Salesforce packages or package versions
allowed-tools: Read, Grep, Glob, Bash(sf package *:*)
---

# SF Package Commands

## Overview

Create, version, install, uninstall, and manage second-generation (2GP) managed and unlocked Salesforce packages across Dev Hub and target orgs.

## Commands by Workflow

### Package Lifecycle

| Command          | Purpose                                           | Key Flags                                                                    |
| ---------------- | ------------------------------------------------- | ---------------------------------------------------------------------------- |
| `package create` | Create a new managed or unlocked package          | --name*, --package-type* (Managed/Unlocked), --path*, --target-dev-hub*      |
| `package update` | Update package name, description, or settings     | --package*, --target-dev-hub*, --name, --description, --enable-app-analytics |
| `package delete` | Delete a package (versions must be deleted first) | --package*, --target-dev-hub*, --no-prompt                                   |
| `package list`   | List all packages in the Dev Hub org              | --target-dev-hub\*, --verbose                                                |

### Version Management

| Command                         | Purpose                                  | Key Flags                                                                                     |
| ------------------------------- | ---------------------------------------- | --------------------------------------------------------------------------------------------- |
| `package version create`        | Create a package version                 | --target-dev-hub\*, --installation-key, --path, --package, --code-coverage, --skip-validation |
| `package version create list`   | List version creation requests           | --target-dev-hub\*, --status, --created-last-days                                             |
| `package version create report` | Check status of a version create request | --package-create-request-id*, --target-dev-hub*                                               |
| `package version promote`       | Promote a version to released            | --package*, --target-dev-hub*, --no-prompt                                                    |
| `package version update`        | Update version metadata                  | --package*, --target-dev-hub*, --version-name, --tag, --branch                                |
| `package version delete`        | Delete a package version                 | --package*, --target-dev-hub*, --no-prompt                                                    |
| `package version list`          | List all package versions                | --target-dev-hub\*, --released, --packages, --branch, --verbose                               |
| `package version report`        | Get details about a package version      | --package*, --target-dev-hub*, --verbose                                                      |
| `package version retrieve`      | Download package version metadata        | --package*, --target-dev-hub*, --output-dir                                                   |

### Installation & Uninstallation

| Command                    | Purpose                              | Key Flags                                                                              |
| -------------------------- | ------------------------------------ | -------------------------------------------------------------------------------------- |
| `package install`          | Install or upgrade a package version | --package*, --target-org*, --installation-key, --upgrade-type, --wait, --security-type |
| `package install report`   | Check install request status         | --request-id*, --target-org*                                                           |
| `package installed list`   | List installed packages in an org    | --target-org\*                                                                         |
| `package uninstall`        | Uninstall a package from an org      | --package*, --target-org*, --wait                                                      |
| `package uninstall report` | Check uninstall request status       | --request-id*, --target-org*                                                           |

### Push Upgrades & Conversion

| Command                               | Purpose                                    | Key Flags                                                           |
| ------------------------------------- | ------------------------------------------ | ------------------------------------------------------------------- |
| `package push-upgrade schedule`       | Schedule a push upgrade to subscriber orgs | --package*, --target-dev-hub*, --org-file, --org-list, --start-time |
| `package push-upgrade list`           | List push upgrade requests                 | --package*, --target-dev-hub*, --status, --scheduled-last-days      |
| `package push-upgrade report`         | Get push upgrade request details           | --push-request-id*, --target-dev-hub*                               |
| `package push-upgrade abort`          | Cancel a scheduled push upgrade            | --push-request-id*, --target-dev-hub*                               |
| `package convert`                     | Convert 1GP managed package to 2GP         | --package*, --target-dev-hub*, --installation-key                   |
| `package version displayancestry`     | Show ancestry tree for a 2GP package       | --package*, --target-dev-hub*, --dot-code, --verbose                |
| `package version displaydependencies` | Show dependency graph                      | --package*, --target-dev-hub*, --edge-direction                     |

## Common Patterns

```bash
# Create an unlocked package
sf package create --name MyPackage --package-type Unlocked --path force-app --target-dev-hub devhub@example.com

# Create a validated package version with code coverage
sf package version create --package MyPackage --installation-key "s3cret!" --code-coverage --wait 20 --target-dev-hub devhub@example.com

# Promote a package version to released
sf package version promote --package 04t... --no-prompt --target-dev-hub devhub@example.com

# Install a package version into a target org
sf package install --package 04t... --target-org sandbox@example.com --wait 10 --installation-key "s3cret!"

# List released package versions
sf package version list --released --verbose --target-dev-hub devhub@example.com
```

## Quick Reference

| Command                               | Purpose                      | Required Flags                                   |
| ------------------------------------- | ---------------------------- | ------------------------------------------------ |
| `package create`                      | Create a package             | --name, --package-type, --path, --target-dev-hub |
| `package update`                      | Update package details       | --package, --target-dev-hub                      |
| `package delete`                      | Delete a package             | --package, --target-dev-hub                      |
| `package list`                        | List packages in Dev Hub     | --target-dev-hub                                 |
| `package convert`                     | Convert 1GP to 2GP           | --package, --target-dev-hub                      |
| `package install`                     | Install a package version    | --package, --target-org                          |
| `package install report`              | Check install status         | --request-id, --target-org                       |
| `package installed list`              | List installed packages      | --target-org                                     |
| `package uninstall`                   | Uninstall a package          | --package, --target-org                          |
| `package uninstall report`            | Check uninstall status       | --request-id, --target-org                       |
| `package version create`              | Create a package version     | --target-dev-hub                                 |
| `package version create list`         | List version create requests | --target-dev-hub                                 |
| `package version create report`       | Report on version create     | --package-create-request-id, --target-dev-hub    |
| `package version promote`             | Promote version to released  | --package, --target-dev-hub                      |
| `package version update`              | Update version metadata      | --package, --target-dev-hub                      |
| `package version delete`              | Delete a package version     | --package, --target-dev-hub                      |
| `package version list`                | List package versions        | --target-dev-hub                                 |
| `package version report`              | Report on a package version  | --package, --target-dev-hub                      |
| `package version retrieve`            | Download version metadata    | --package, --target-dev-hub                      |
| `package version displayancestry`     | Show ancestry tree           | --package, --target-dev-hub                      |
| `package version displaydependencies` | Show dependency graph        | --package, --target-dev-hub                      |
| `package push-upgrade schedule`       | Schedule push upgrade        | --package, --target-dev-hub                      |
| `package push-upgrade list`           | List push upgrades           | --package, --target-dev-hub                      |
| `package push-upgrade report`         | Report on push upgrade       | --push-request-id, --target-dev-hub              |
| `package push-upgrade abort`          | Abort push upgrade           | --push-request-id, --target-dev-hub              |
