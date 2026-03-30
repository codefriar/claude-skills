---
name: sf-org
description: Use when creating, authorizing, or managing Salesforce orgs, scratch orgs, sandboxes, org users, org settings, or org limits
allowed-tools: Read, Grep, Glob, Bash(sf org *:*)
---

# SF Org Commands

## Overview

Create, authenticate, manage, and inspect Salesforce orgs including scratch orgs, sandboxes, org shapes, snapshots, users, and permissions.

## Commands by Workflow

### Authentication & Login

| Command                  | Purpose                              | Key Flags                                                                             |
| ------------------------ | ------------------------------------ | ------------------------------------------------------------------------------------- |
| `org login web`          | Log in via browser (web server flow) | --instance-url, --set-default, --set-default-dev-hub, --alias, --browser, --client-id |
| `org login jwt`          | Log in via JWT (CI/CD)               | --username*, --jwt-key-file*, --client-id\*, --instance-url, --set-default, --alias   |
| `org login sfdx-url`     | Log in via SFDX auth URL             | --sfdx-url-file, --sfdx-url-stdin, --set-default, --alias                             |
| `org login access-token` | Log in via existing access token     | --instance-url\*, --alias, --no-prompt                                                |
| `org logout`             | Log out of orgs                      | --target-org, --all, --no-prompt                                                      |

### Scratch Org Lifecycle

| Command               | Purpose                                | Key Flags                                                                                         |
| --------------------- | -------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `org create scratch`  | Create a scratch org                   | --target-dev-hub\*, --edition, --definition-file, --alias, --set-default, --duration-days, --wait |
| `org resume scratch`  | Resume incomplete scratch org creation | --job-id, --use-most-recent, --wait                                                               |
| `org delete scratch`  | Delete a scratch org                   | --target-org\*, --no-prompt                                                                       |
| `org create snapshot` | Create a snapshot of a scratch org     | --source-org*, --name*, --target-dev-hub\*, --description                                         |
| `org get snapshot`    | Get snapshot details                   | --snapshot*, --target-dev-hub*                                                                    |
| `org list snapshot`   | List all snapshots                     | --target-dev-hub\*                                                                                |
| `org delete snapshot` | Delete a snapshot                      | --snapshot*, --target-dev-hub*                                                                    |

### Sandbox Lifecycle

| Command               | Purpose                       | Key Flags                                                                                         |
| --------------------- | ----------------------------- | ------------------------------------------------------------------------------------------------- |
| `org create sandbox`  | Create or clone a sandbox     | --target-org\*, --definition-file, --name, --license-type, --alias, --wait, --source-sandbox-name |
| `org refresh sandbox` | Refresh an existing sandbox   | --target-org\*, --name, --definition-file, --wait, --async                                        |
| `org resume sandbox`  | Check sandbox creation status | --name, --job-id, --use-most-recent, --target-org                                                 |
| `org delete sandbox`  | Delete a sandbox              | --target-org\*, --no-prompt                                                                       |

### Org Info, Users & Permissions

| Command                     | Purpose                          | Key Flags                                                    |
| --------------------------- | -------------------------------- | ------------------------------------------------------------ |
| `org display`               | Display org details              | --target-org\*, --verbose                                    |
| `org open`                  | Open org in browser              | --target-org\*, --path, --source-file, --browser, --url-only |
| `org list`                  | List all authenticated orgs      | --all, --clean, --skip-connection-status                     |
| `org list auth`             | List auth info (cached, fast)    |                                                              |
| `org create user`           | Create scratch org user          | --target-org\*, --definition-file, --set-alias               |
| `org display user`          | Display user info                | --target-org\*                                               |
| `org list users`            | List locally-authenticated users | --target-org\*                                               |
| `org assign permset`        | Assign permission sets           | --name*, --target-org*, --on-behalf-of                       |
| `org assign permsetlicense` | Assign permission set licenses   | --name*, --target-org*, --on-behalf-of                       |
| `org generate password`     | Generate user password           | --target-org\*, --on-behalf-of, --length, --complexity       |

### Org Metadata & Limits

| Command                          | Purpose                          | Key Flags                                                |
| -------------------------------- | -------------------------------- | -------------------------------------------------------- |
| `org list limits`                | Display API limits               | --target-org\*                                           |
| `org list metadata`              | List metadata components by type | --metadata-type*, --target-org*, --folder, --output-file |
| `org list metadata-types`        | Describe all metadata types      | --target-org\*, --output-file                            |
| `org list sobject record-counts` | Display record counts            | --target-org\*, --sobject                                |
| `org create shape`               | Create org shape                 | --target-org\*                                           |
| `org delete shape`               | Delete org shapes                | --target-org\*, --no-prompt                              |
| `org list shape`                 | List org shapes                  |                                                          |
| `org enable tracking`            | Enable source tracking           | --target-org\*                                           |
| `org disable tracking`           | Disable source tracking          | --target-org\*                                           |

## Common Patterns

```bash
# Log in to Dev Hub and set as default
sf org login web --set-default-dev-hub --alias DevHub

# Create a scratch org from definition file with 7-day expiration
sf org create scratch --target-dev-hub DevHub --definition-file config/project-scratch-def.json --alias MyScratch --set-default --duration-days 7

# Create a Developer sandbox from production org
sf org create sandbox --name devSbx --license-type Developer --target-org prodOrg --alias DevSandbox --set-default

# Assign permission sets to a scratch org user
sf org assign permset --name DreamHouse --name CloudHouse --target-org MyScratch

# Open org to a specific Lightning page
sf org open --target-org MyScratch --path lightning/o/Account/list
```

## Quick Reference

| Command                          | Purpose                  | Required Flags                          |
| -------------------------------- | ------------------------ | --------------------------------------- |
| `org login web`                  | Browser login            |                                         |
| `org login jwt`                  | JWT login                | --username, --jwt-key-file, --client-id |
| `org login sfdx-url`             | Auth URL login           |                                         |
| `org login access-token`         | Access token login       | --instance-url                          |
| `org logout`                     | Log out                  |                                         |
| `org create scratch`             | Create scratch org       | --target-dev-hub                        |
| `org resume scratch`             | Resume scratch creation  |                                         |
| `org delete scratch`             | Delete scratch org       | --target-org                            |
| `org create sandbox`             | Create sandbox           | --target-org                            |
| `org refresh sandbox`            | Refresh sandbox          | --target-org                            |
| `org resume sandbox`             | Resume sandbox creation  |                                         |
| `org delete sandbox`             | Delete sandbox           | --target-org                            |
| `org display`                    | Show org info            | --target-org                            |
| `org open`                       | Open org in browser      | --target-org                            |
| `org list`                       | List all orgs            |                                         |
| `org list auth`                  | List auth info           |                                         |
| `org create user`                | Create scratch org user  | --target-org                            |
| `org display user`               | Show user info           | --target-org                            |
| `org list users`                 | List org users           | --target-org                            |
| `org assign permset`             | Assign perm sets         | --name, --target-org                    |
| `org assign permsetlicense`      | Assign PSLs              | --name, --target-org                    |
| `org generate password`          | Generate password        | --target-org                            |
| `org list limits`                | Show API limits          | --target-org                            |
| `org list metadata`              | List metadata components | --metadata-type, --target-org           |
| `org list metadata-types`        | Describe metadata types  | --target-org                            |
| `org list sobject record-counts` | Show record counts       | --target-org                            |
| `org create shape`               | Create org shape         | --target-org                            |
| `org delete shape`               | Delete org shapes        | --target-org                            |
| `org list shape`                 | List org shapes          |                                         |
| `org create snapshot`            | Create snapshot          | --source-org, --name, --target-dev-hub  |
| `org get snapshot`               | Get snapshot details     | --snapshot, --target-dev-hub            |
| `org list snapshot`              | List snapshots           | --target-dev-hub                        |
| `org delete snapshot`            | Delete snapshot          | --snapshot, --target-dev-hub            |
| `org enable tracking`            | Enable source tracking   | --target-org                            |
| `org disable tracking`           |
