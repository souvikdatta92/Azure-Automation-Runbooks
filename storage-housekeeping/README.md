# Storage housekeeping runbook

Azure file shares used for file imports tend to fill up with processed files nobody needs after a few weeks. This runbook deletes files older than a set number of days from a chosen folder, on a schedule, so the share doesn't grow without limit.

## Prerequisites

- An Azure Automation account with a system-assigned managed identity
- The Az.Accounts and Az.Storage modules imported into the Automation account
- The managed identity needs the "Storage Account Key Operator Service Role" on the storage account, and rights to read and delete files on the share

## Usage

Dry run first:

    .\Remove-OldFiles.ps1 -StorageAccountName "<storage-account>" -ResourceGroupName "<resource-group>" -ShareName "<file-share>" -FolderPath "ProcessedImports" -RetentionDays 90 -WhatIf

Real run: the same command without `-WhatIf`. In Azure Automation, import it as a PowerShell runbook, then attach a schedule.

## How it works

1. Signs in with the managed identity
2. Gets a storage context
3. Walks the folder recursively
4. Deletes files whose last-modified time is older than the cutoff
5. Prints how many files were older than the cutoff and how many were deleted

## Notes

- Always run with `-WhatIf` before the first real run
- Test against a non-production share
- Deletion is permanent unless soft delete is enabled on the share, so check that setting
- Keep the retention period longer than your longest reprocessing window

## Testing

Tested against a throwaway storage account with sample files: a dry run with `-WhatIf` listed the expected files, and a real run deleted them, including files in sub-folders. Empty folders are left in place.
