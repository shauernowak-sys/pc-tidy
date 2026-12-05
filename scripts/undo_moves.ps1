param(
    [Parameter(Mandatory=$true)][string]$ManifestPath,
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $ManifestPath)) {
    throw "Manifest not found: $ManifestPath"
}

$entries = Get-Content -LiteralPath $ManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
if ($entries -isnot [System.Array]) { $entries = @($entries) }

[array]::Reverse($entries)
foreach ($e in $entries) {
    $src = $e.Source
    $dst = $e.Destination
    if (-not (Test-Path -LiteralPath $dst)) {
        Write-Output "SKIP (missing destination): $dst"
        continue
    }
    if (Test-Path -LiteralPath $src) {
        Write-Output "SKIP (original path already occupied): $src"
        continue
    }
    if ($WhatIf) {
        Write-Output "[WHATIF] Restore: $dst -> $src"
        continue
    }
    $parent = Split-Path -Parent $src
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    Move-Item -LiteralPath $dst -Destination $src -Force
    Write-Output "RESTORED: $dst -> $src"
}
