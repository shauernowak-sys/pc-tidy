param(
    [Parameter(Mandatory=$true)][string]$PlanPath,
    [string]$UndoManifestPath = "",
    [ValidateSet('Skip','Rename')][string]$ConflictPolicy = 'Rename',
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $PlanPath)) {
    throw "Plan file not found: $PlanPath"
}

$plan = Get-Content -LiteralPath $PlanPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($plan -isnot [System.Array]) { $plan = @($plan) }

if (-not $UndoManifestPath) {
    $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
    $UndoManifestPath = Join-Path (Split-Path -Parent ([System.IO.Path]::GetFullPath($PlanPath))) "undo-manifest-$ts.json"
}

$blocked = @($env:SystemRoot, ${env:ProgramFiles}, ${env:ProgramFiles(x86)}, $env:ProgramData, "$($env:SystemDrive)\Users", $env:USERPROFILE) | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') }
$undoLog = New-Object System.Collections.ArrayList

function Resolve-UniqueTarget {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $Path }
    $dir = Split-Path -Parent $Path
    $item = Get-Item -LiteralPath $Path -Force
    $base = if ($item.PSIsContainer) { Split-Path -Leaf $Path } else { [System.IO.Path]::GetFileNameWithoutExtension($Path) }
    $ext = if ($item.PSIsContainer) { '' } else { [System.IO.Path]::GetExtension($Path) }
    $i = 1
    while ($true) {
        $cand = Join-Path $dir "$base`_$i$ext"
        if (-not (Test-Path -LiteralPath $cand)) { return $cand }
        $i++
    }
}

foreach ($entry in $plan) {
    $src = [System.IO.Path]::GetFullPath($entry.Source).TrimEnd('\')
    $dst = [System.IO.Path]::GetFullPath($entry.Destination).TrimEnd('\')

    if ($src -match '^[A-Za-z]:$' -or ($blocked -contains $src)) {
        Write-Warning "SKIP protected source: $src"
        continue
    }
    if (-not (Test-Path -LiteralPath $src)) {
        Write-Warning "SKIP missing source: $src"
        continue
    }
    if ($src -eq $dst) {
        Write-Output "SKIP identical path: $src"
        continue
    }

    $srcItem = Get-Item -LiteralPath $src -Force
    $itemType = if ($srcItem.PSIsContainer) { 'Directory' } else { 'File' }

    if (Test-Path -LiteralPath $dst) {
        if ($ConflictPolicy -eq 'Skip') {
            Write-Warning "SKIP conflict (exists): $dst"
            continue
        }
        $dst = Resolve-UniqueTarget $dst
    }

    if ($WhatIf) {
        Write-Output "[WHATIF] Move ($itemType): $src -> $dst"
        continue
    }

    $dstParent = Split-Path -Parent $dst
    if (-not (Test-Path -LiteralPath $dstParent)) {
        New-Item -ItemType Directory -Path $dstParent -Force | Out-Null
    }

    Move-Item -LiteralPath $src -Destination $dst -Force
    Write-Output "MOVED: $src -> $dst"

    $null = $undoLog.Add([PSCustomObject]@{
        Timestamp   = (Get-Date).ToString('o')
        Source      = $src
        Destination = $dst
        Type        = $itemType
    })
}

if (-not $WhatIf) {
    if ($undoLog.Count -gt 0) {
        $undoLog | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $UndoManifestPath -Encoding UTF8
        Write-Output "Saved undo manifest ($($undoLog.Count) moves): $UndoManifestPath"
    } else {
        Write-Output "No moves executed; undo manifest not written."
    }
}
