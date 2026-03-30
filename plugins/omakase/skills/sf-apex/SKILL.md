---
name: sf-apex
description: Use when running Apex code, executing anonymous Apex, running Apex tests, or reading Apex debug logs
allowed-tools: Read, Grep, Glob, Bash(sf apex *:*)
---

# SF Apex Commands

## Overview

Execute anonymous Apex code, run and report on Apex tests, and manage debug logs in Salesforce orgs.

## Commands by Workflow

### Execute Anonymous Apex

| Command       | Purpose                                   | Key Flags                   |
| ------------- | ----------------------------------------- | --------------------------- |
| `sf apex run` | Execute anonymous Apex from file or stdin | --target-org\*, --file (-f) |

### Run and Report Apex Tests

| Command            | Purpose                                       | Key Flags                                                                                                                                                                                                                    |
| ------------------ | --------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `sf apex run test` | Invoke Apex tests in an org                   | --target-org\*, --class-names (-n), --suite-names (-s), --tests (-t), --test-level (-l), --code-coverage (-c), --detailed-coverage (-v), --result-format (-r), --output-dir (-d), --synchronous (-y), --wait (-w), --concise |
| `sf apex get test` | Display results for a specific async test run | --target-org*, --test-run-id* (-i), --code-coverage (-c), --detailed-coverage, --result-format (-r), --output-dir (-d), --concise                                                                                            |

### Manage Debug Logs

| Command            | Purpose                                    | Key Flags                                                                |
| ------------------ | ------------------------------------------ | ------------------------------------------------------------------------ |
| `sf apex list log` | List debug log IDs and info                | --target-org\*                                                           |
| `sf apex get log`  | Fetch specific or recent logs              | --target-org\*, --log-id (-i), --number (-n), --output-dir (-d)          |
| `sf apex tail log` | Stream debug logs to terminal in real time | --target-org\*, --color (-c), --debug-level (-d), --skip-trace-flag (-s) |

## Common Patterns

```bash
# Execute anonymous Apex from a file
sf apex run --file ./scripts/apex/seed-data.apex --target-org myOrg

# Run all local tests with code coverage in human-readable format
sf apex run test --test-level RunLocalTests --code-coverage --result-format human --target-org myOrg

# Run specific test classes with detailed coverage and save results
sf apex run test --class-names MyClassTest --class-names MyOtherClassTest --code-coverage --detailed-coverage --result-format junit --output-dir ./test-results

# Run specific test methods
sf apex run test --tests MyClassTest.testCoolFeature --tests AnotherClassTest --result-format human

# Get async test results by run ID with code coverage as JSON
sf apex get test --test-run-id 707xx0000000001 --code-coverage --json

# List debug logs then fetch the two most recent
sf apex list log
sf apex get log --number 2 --output-dir ./logs

# Stream live debug logs with color highlighting
sf apex tail log --color --debug-level MyDebugLevel
```

## Quick Reference

| Command            | Purpose                        | Required Flags              |
| ------------------ | ------------------------------ | --------------------------- |
| `sf apex run`      | Execute anonymous Apex code    | --target-org                |
| `sf apex run test` | Invoke Apex tests              | --target-org                |
| `sf apex get test` | Display async test run results | --target-org, --test-run-id |
| `sf apex list log` | List debug log IDs             | --target-org                |
| `sf apex get log`  | Fetch debug logs               | --target-org                |
| `sf apex tail log` | Stream debug logs in real time | --target-org                |
