param(
    [Parameter(Mandatory=$true)][string]$Source,
    [Parameter(Mandatory=$true)][string]$Destination,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

$blocked = @($env:SystemRoot, ${env:ProgramFiles}, ${env:ProgramFiles(x86)}, $env:ProgramData, "$($env:SystemDrive)\Users", $env:USERPROFILE) | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') }
$normSrc = [System.IO.Path]::GetFullPath($Source).TrimEnd('\')
if ($normSrc -match '^[A-Za-z]:$' -or ($blocked -contains $normSrc)) {
    throw "Refusing to move protected system/profile root: $normSrc"
}
if (-not (Test-Path -LiteralPath $normSrc)) { throw "Source not found: $normSrc" }

$srcItem = Get-Item -LiteralPath $normSrc -Force
if (-not $srcItem.PSIsContainer) { throw "Source must be a directory: $normSrc" }
if ($srcItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
    throw "Source is already a reparse point/junction: $normSrc"
}

$normDst = [System.IO.Path]::GetFullPath($Destination).TrimEnd('\')
if (Test-Path -LiteralPath $normDst) { throw "Destination already exists: $normDst" }

$escaped = [regex]::Escape($normSrc)
$lockingProcs = Get-Process | Where-Object { $_.Path -and ($_.Path -match "^$escaped\\") }
if ($lockingProcs) {
    $names = ($lockingProcs | Select-Object -ExpandProperty Name -Unique) -join ', '
    throw "Processes running from source directory ($names). Close them before moving."
}

$srcFiles = Get-ChildItem -LiteralPath $normSrc -Recurse -File -Force
$srcBytes = ($srcFiles | Measure-Object -Property Length -Sum).Sum
if (-not $srcBytes) { $srcBytes = 0 }

$dstDriveRoot = [System.IO.Path]::GetPathRoot($normDst)
$driveInfo = [System.IO.DriveInfo]::new($dstDriveRoot)
$requiredBytes = [int64]($srcBytes * 1.2)
if (-not $Force -and $driveInfo.AvailableFreeSpace -lt $requiredBytes) {
    throw "Insufficient space on $dstDriveRoot (need ~$([math]::Round($requiredBytes/1GB,2)) GB, free $([math]::Round($driveInfo.AvailableFreeSpace/1GB,2)) GB)."
}

New-Item -ItemType Directory -Path (Split-Path -Parent $normDst) -Force | Out-Null
Write-Output "Copying $normSrc -> $normDst ($([math]::Round($srcBytes/1GB, 2)) GB)..."
robocopy $normSrc $normDst /E /COPY:DAT /R:2 /W:2 /MT:8 /NP /NFL /NDL | Out-Null
if ($LASTEXITCODE -ge 8) { throw "robocopy failed with exit code $LASTEXITCODE" }

$dstFiles = Get-ChildItem -LiteralPath $normDst -Recurse -File -Force
$dstBytes = ($dstFiles | Measure-Object -Property Length -Sum).Sum
if (-not $dstBytes) { $dstBytes = 0 }
if ($dstFiles.Count -ne $srcFiles.Count -or $dstBytes -ne $srcBytes) {
    throw "Verification mismatch! Source: $($srcFiles.Count) files / $srcBytes B vs Dest: $($dstFiles.Count) files / $dstBytes B"
}

$backupName = "$(Split-Path -Leaf $normSrc)_old_backup_$(Get-Date -Format 'yyyyMMddHHmmss')"
$backupPath = Join-Path (Split-Path -Parent $normSrc) $backupName

Rename-Item -LiteralPath $normSrc -NewName $backupName
try {
    $j = New-Item -ItemType Junction -Path $normSrc -Target $normDst
    $resolved = Get-Item -LiteralPath $normSrc -Force
    if (-not ($resolved.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
        throw "Junction verification failed."
    }
    Write-Output "Junction created: $normSrc -> $normDst"
} catch {
    Rename-Item -LiteralPath $backupPath -NewName (Split-Path -Leaf $normSrc) -ErrorAction SilentlyContinue
    throw $_
}

$empty = Join-Path $env:TEMP "_empty_purge_$(Get-Random)"
New-Item -ItemType Directory -Path $empty -Force | Out-Null
robocopy $empty $backupPath /MIR /R:1 /W:1 /NP /NFL /NDL /NJH /NJS | Out-Null
Remove-Item -LiteralPath $backupPath -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $empty -Force -ErrorAction SilentlyContinue
Write-Output "Done! Freed $([math]::Round($srcBytes/1GB, 2)) GB from $normSrc."
