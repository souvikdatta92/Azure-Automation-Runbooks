<#
.SYNOPSIS
    Deletes files older than N days from a folder in an Azure file share.

.DESCRIPTION
    Intended for Azure Automation. Authenticates with the Automation account's
    managed identity, walks a folder in an Azure Files share recursively, and
    deletes files whose last-modified date is older than the retention period.
    Run with -WhatIf first to see what would be deleted.

.PARAMETER StorageAccountName
    Name of the storage account.

.PARAMETER ResourceGroupName
    Resource group that contains the storage account.

.PARAMETER ShareName
    Name of the Azure Files share.

.PARAMETER FolderPath
    Folder inside the share to clean. Defaults to "ProcessedImports".

.PARAMETER RetentionDays
    Files older than this many days are deleted. Defaults to 90.

.EXAMPLE
    .\Remove-OldFiles.ps1 -StorageAccountName "<storage-account>" -ResourceGroupName "<resource-group>" -ShareName "<file-share>" -WhatIf
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string] $StorageAccountName,
    [Parameter(Mandatory)] [string] $ResourceGroupName,
    [Parameter(Mandatory)] [string] $ShareName,
    [string] $FolderPath = "ProcessedImports",
    [ValidateRange(1, 3650)] [int] $RetentionDays = 90
)

$ErrorActionPreference = "Stop"

# Sign in with the Automation account's managed identity
Connect-AzAccount -Identity | Out-Null

# Build a storage context
$key = (Get-AzStorageAccountKey -ResourceGroupName $ResourceGroupName -Name $StorageAccountName)[0].Value
$ctx = New-AzStorageContext -StorageAccountName $StorageAccountName -StorageAccountKey $key

$cutoff   = (Get-Date).ToUniversalTime().AddDays(-$RetentionDays)
$deleted  = 0
$matched  = 0

function Get-FileLastModifiedUtc {
    param($Item)

    # Newer Az.Storage versions expose ShareFileClient; older ones expose CloudFile
    if ($Item.PSObject.Properties.Name -contains 'ShareFileClient' -and $Item.ShareFileClient) {
        return $Item.ShareFileClient.GetProperties().Value.LastModified.UtcDateTime
    }
    $Item.CloudFile.FetchAttributes()
    return $Item.CloudFile.Properties.LastModified.UtcDateTime
}

function Remove-OldFilesInFolder {
    param([string] $Path)

    $items = Get-AzStorageFile -ShareName $ShareName -Path $Path -Context $ctx |
             Get-AzStorageFile

    foreach ($item in $items) {
        $target = "$Path/$($item.Name)"

        # Recurse into sub-folders
        if ($item.GetType().Name -like "*Directory*") {
            Remove-OldFilesInFolder -Path $target
            continue
        }

        $modified = Get-FileLastModifiedUtc -Item $item

        if ($modified -lt $cutoff) {
            $script:matched++
            if ($PSCmdlet.ShouldProcess($target, "Delete (last modified $modified UTC)")) {
                Remove-AzStorageFile -ShareName $ShareName -Path $target -Context $ctx
                $script:deleted++
            }
        }
    }
}

Write-Output "Cutoff (UTC): $cutoff. Cleaning '$FolderPath' in share '$ShareName'."
Remove-OldFilesInFolder -Path $FolderPath
Write-Output "Done. Files older than $RetentionDays days: $matched. Files deleted: $deleted"