# Azure Automation Runbooks

PowerShell runbooks for Azure Automation: scheduled storage housekeeping, environment refresh and maintenance jobs. All scripts are generic, use placeholders for environment-specific values, and support a dry-run mode.

## Runbooks

| Folder | What it does |
|---|---|
| [storage-housekeeping](storage-housekeeping) | Deletes files older than N days from a folder in an Azure file share, with `-WhatIf` dry run |

## Conventions

- Authenticate with a managed identity, never stored credentials
- Every destructive runbook supports `-WhatIf`
- Test against a non-production resource first
