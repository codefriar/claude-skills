---
name: sf-data
description: Use when querying, importing, exporting, upserting, deleting, or bulk-loading Salesforce records or files
allowed-tools: Read, Grep, Glob, Bash(sf data *:*)
---

# SF Data Commands

## Overview

Query, create, update, delete, and bulk-load Salesforce object records. Supports single-record CRUD, SOQL/SOSL queries, tree-based import/export, file uploads, and Bulk API 2.0 operations for millions of records.

## Commands by Workflow

### Querying & Searching

| Command       | Purpose                    | Key Flags                                                                                        |
| ------------- | -------------------------- | ------------------------------------------------------------------------------------------------ |
| `data query`  | Execute a SOQL query       | --query or --file, --target-org\*, --result-format, --use-tooling-api, --output-file, --all-rows |
| `data search` | Execute a SOSL text search | --query or --file, --target-org\*, --result-format                                               |

### Single Record CRUD

| Command              | Purpose             | Key Flags                                                                        |
| -------------------- | ------------------- | -------------------------------------------------------------------------------- |
| `data create record` | Insert one record   | --sobject*, --values*, --target-org\*, --use-tooling-api                         |
| `data get record`    | Retrieve one record | --sobject*, --record-id or --where, --target-org*, --use-tooling-api             |
| `data update record` | Update one record   | --sobject*, --values*, --record-id or --where, --target-org\*, --use-tooling-api |
| `data delete record` | Delete one record   | --sobject*, --record-id or --where, --target-org*, --use-tooling-api             |

### Bulk Operations (Bulk API 2.0)

| Command             | Purpose                   | Key Flags                                                                                     |
| ------------------- | ------------------------- | --------------------------------------------------------------------------------------------- |
| `data import bulk`  | Bulk insert from CSV      | --file*, --sobject*, --target-org\*, --wait, --line-ending, --column-delimiter                |
| `data update bulk`  | Bulk update from CSV      | --file*, --sobject*, --target-org\*, --wait                                                   |
| `data upsert bulk`  | Bulk upsert from CSV      | --file*, --sobject*, --external-id*, --target-org*, --wait                                    |
| `data delete bulk`  | Bulk delete from CSV      | --file*, --sobject*, --target-org\*, --wait, --hard-delete                                    |
| `data export bulk`  | Bulk export via SOQL      | --query or --query-file, --output-file*, --target-org*, --result-format\*, --wait, --all-rows |
| `data bulk results` | Get completed job results | --job-id*, --target-org*                                                                      |

### Resume Bulk Jobs

| Command              | Purpose                    | Key Flags                             |
| -------------------- | -------------------------- | ------------------------------------- |
| `data import resume` | Resume bulk import         | --job-id or --use-most-recent, --wait |
| `data update resume` | Resume bulk update         | --job-id or --use-most-recent, --wait |
| `data upsert resume` | Resume bulk upsert         | --job-id or --use-most-recent, --wait |
| `data delete resume` | Resume bulk delete         | --job-id or --use-most-recent, --wait |
| `data export resume` | Resume bulk export         | --job-id or --use-most-recent         |
| `data resume`        | View bulk job/batch status | --job-id*, --target-org*, --batch-id  |

### Tree Import/Export & Files

| Command            | Purpose                            | Key Flags                                               |
| ------------------ | ---------------------------------- | ------------------------------------------------------- |
| `data export tree` | Export data to JSON (sObject tree) | --query*, --target-org*, --plan, --prefix, --output-dir |
| `data import tree` | Import JSON tree files             | --files or --plan, --target-org\*                       |
| `data create file` | Upload a file to org               | --file*, --target-org*, --title, --parent-id            |

## Common Patterns

```bash
# Query contacts and output as CSV
sf data query --query "SELECT Id, Name, Email FROM Contact LIMIT 100" --result-format csv --output-file contacts.csv

# Create an Account record
sf data create record --sobject Account --values "Name='Acme Corp' Website=www.acme.com" --target-org my-scratch

# Bulk upsert contacts from CSV using external ID
sf data upsert bulk --sobject Contact --file contacts.csv --external-id External_Id__c --wait 10 --target-org my-scratch

# Bulk export all accounts to JSON
sf data export bulk --query "SELECT Id, Name, Industry FROM Account" --output-file accounts.json --result-format json --wait 15

# Export tree data with plan for re-import
sf data export tree --query "SELECT Id, Name, (SELECT Id, LastName FROM Contacts) FROM Account" --plan --output-dir ./data
```

## Quick Reference

| Command              | Purpose           | Required Flags                                 |
| -------------------- | ----------------- | ---------------------------------------------- |
| `data query`         | Run SOQL query    | --target-org, --query or --file                |
| `data search`        | Run SOSL search   | --target-org, --query or --file                |
| `data create record` | Insert one record | --sobject, --values, --target-org              |
| `data get record`    | Fetch one record  | --sobject, --target-org                        |
| `data update record` | Update one record | --sobject, --values, --target-org              |
| `data delete record` | Delete one record | --sobject, --target-org                        |
| `data import bulk`   | Bulk insert CSV   | --file, --sobject, --target-org                |
| `data update bulk`   | Bulk update CSV   | --file, --sobject, --target-org                |
| `data upsert bulk`   | Bulk upsert CSV   | --file, --sobject, --external-id, --target-org |
| `data delete bulk`   | Bulk delete CSV   | --file, --sobject, --target-org                |
| `data export bulk`   | Bulk export query | --output-file, --target-org                    |
| `data bulk results`  | Get job results   | --job-id, --target-org                         |
| `data export tree`   | Export JSON tree  | --query, --target-org                          |
| `data import tree`   | Import JSON tree  | --target-org                                   |
| `data create file`   | Upload file       | --file, --target-org                           |
| `data resume`        | Check job status  | --job-id, --target-org                         |
