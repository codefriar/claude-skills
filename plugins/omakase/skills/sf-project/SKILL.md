---
name: sf-project
description: Use when deploying, retrieving, validating, or converting Salesforce metadata, or managing source tracking
allowed-tools: Read, Grep, Glob, Bash(sf project *:*)
---

# SF Project Commands

## Overview

Deploy, retrieve, validate, and convert Salesforce metadata between orgs and local projects. Manage source tracking, generate manifests, and handle destructive changes.

## Commands by Workflow

### Deploy Metadata

| Command                   | Purpose                               | Key Flags                                                                                         |
| ------------------------- | ------------------------------------- | ------------------------------------------------------------------------------------------------- |
| `project deploy start`    | Deploy metadata to an org             | --target-org\*, --source-dir, --metadata, --manifest, --test-level, --dry-run, --ignore-conflicts |
| `project deploy validate` | Validate deployment without executing | --target-org\*, --source-dir, --metadata, --manifest, --test-level                                |
| `project deploy quick`    | Quick deploy a validated deployment   | --job-id, --use-most-recent                                                                       |
| `project deploy preview`  | Preview what will deploy              | --target-org\*, --source-dir, --metadata, --manifest                                              |
| `project deploy cancel`   | Cancel a deploy operation             | --job-id, --use-most-recent                                                                       |
| `project deploy report`   | Check deploy status                   | --job-id, --use-most-recent, --wait                                                               |
| `project deploy resume`   | Resume watching a deploy              | --job-id, --use-most-recent                                                                       |

### Retrieve Metadata

| Command                    | Purpose                        | Key Flags                                                                                |
| -------------------------- | ------------------------------ | ---------------------------------------------------------------------------------------- |
| `project retrieve start`   | Retrieve metadata from org     | --target-org\*, --source-dir, --metadata, --manifest, --package-name, --ignore-conflicts |
| `project retrieve preview` | Preview what will be retrieved | --target-org\*, --ignore-conflicts                                                       |

### Convert Metadata

| Command                           | Purpose                                  | Key Flags                                          |
| --------------------------------- | ---------------------------------------- | -------------------------------------------------- |
| `project convert mdapi`           | Convert metadata format to source format | --root-dir\*, --output-dir, --manifest, --metadata |
| `project convert source`          | Convert source format to metadata format | --root-dir, --output-dir, --package-name           |
| `project convert source-behavior` | Enable decomposition behaviors           | --behavior\*                                       |

### Source Tracking & Management

| Command                     | Purpose                            | Key Flags                                             |
| --------------------------- | ---------------------------------- | ----------------------------------------------------- |
| `project delete source`     | Delete source from project and org | --target-org\*, --metadata, --source-dir, --no-prompt |
| `project delete tracking`   | Delete all local source tracking   | --target-org\*, --no-prompt                           |
| `project reset tracking`    | Reset local and remote tracking    | --target-org\*, --revision, --no-prompt               |
| `project generate manifest` | Create package.xml manifest        | --metadata, --source-dir, --from-org, --type, --name  |
| `project list ignored`      | List forceignored files            | --source-dir                                          |

### Pipeline Deploy (DevOps Center - Beta)

| Command                            | Purpose                         | Key Flags                                                                 |
| ---------------------------------- | ------------------------------- | ------------------------------------------------------------------------- |
| `project deploy pipeline start`    | Deploy via pipeline             | --devops-center-username*, --devops-center-project-name*, --branch-name\* |
| `project deploy pipeline validate` | Validate pipeline deploy        | --devops-center-username*, --devops-center-project-name*, --branch-name\* |
| `project deploy pipeline quick`    | Quick deploy validated pipeline | --devops-center-username\*, --job-id                                      |
| `project deploy pipeline report`   | Check pipeline deploy status    | --devops-center-username\*, --job-id                                      |
| `project deploy pipeline resume`   | Resume pipeline deploy          | --devops-center-username\*, --job-id                                      |

## Common Patterns

```bash
# Deploy all source in force-app to default org
sf project deploy start --source-dir force-app

# Deploy specific metadata types with tests
sf project deploy start --metadata ApexClass CustomObject --test-level RunLocalTests --target-org my-org

# Validate deployment to production then quick deploy
sf project deploy validate --source-dir force-app --target-org prod-org --test-level RunLocalTests
sf project deploy quick --use-most-recent --target-org prod-org

# Retrieve all Apex classes from an org
sf project retrieve start --metadata ApexClass --target-org my-scratch

# Generate a package.xml from local source
sf project generate manifest --source-dir force-app --name package.xml

# Enable permission set decomposition
sf project convert source-behavior --behavior decomposePermissionSetBeta
```

## Quick Reference

| Command                   | Purpose                    | Required Flags                  |
| ------------------------- | -------------------------- | ------------------------------- |
| `deploy start`            | Deploy metadata to org     | --target-org                    |
| `deploy validate`         | Validate without deploying | --target-org                    |
| `deploy quick`            | Quick deploy validated job | (--job-id or --use-most-recent) |
| `deploy preview`          | Preview deployment         | --target-org                    |
| `deploy cancel`           | Cancel deploy              | (--job-id or --use-most-recent) |
| `deploy report`           | Check deploy status        | (--job-id or --use-most-recent) |
| `deploy resume`           | Resume watching deploy     | (--job-id or --use-most-recent) |
| `retrieve start`          | Retrieve from org          | --target-org                    |
| `retrieve preview`        | Preview retrieval          | --target-org                    |
| `convert mdapi`           | Metadata→source format     | --root-dir                      |
| `convert source`          | Source→metadata format     | (none)                          |
| `convert source-behavior` | Enable decomposition       | --behavior                      |
| `delete source`           | Delete from project+org    | --target-org                    |
| `delete tracking`         | Clear local tracking       | --target-org                    |
| `reset tracking`          | Reset source tracking      | --target-org                    |
| `generate manifest`       | Create package.xml         | (none)                          |
| `list ignored`            | Show forceignored files    | (none)                          |
