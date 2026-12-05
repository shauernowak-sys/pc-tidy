param(
    [Parameter(Mandatory=$true)][string]$TargetPath,
    [switch]$ConfirmDelete
)

$ErrorActionPreference = 'Stop'
$norm = [System.IO.Path]::GetFullPath($TargetPath).TrimEnd('\')

$blocked = @($env:SystemRoot, ${env:ProgramFiles}, ${env:ProgramFiles(x86)}, $env:ProgramData, "$($env:SystemDrive)\Users", $env:USERPROFILE) | Where-Object { $_ } | ForEach-Object { $_.TrimEnd('\') }
if ($norm -match '^[A-Za-z]:$' -or ($blocked -contains $norm)) {
    throw "Refusing to purge protected root: $norm"
}
if (-not (Test-Path -LiteralPath $norm)) {
    Write-Output "Path does not exist: $norm"
    exit 0
}

$item = Get-Item -LiteralPath $norm -Force
if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
    if (-not $ConfirmDelete) {
        Write-Output "[DRY-RUN] ReparsePoint/Junction detected: $norm (would unlink without touching target)."
        exit 0
    }
    cmd /c rmdir "`"$norm`""
    Write-Output "Unlinked Junction: $norm"
    exit 0
}

if (-not $ConfirmDelete) {
    $files = Get-ChildItem -LiteralPath $norm -Recurse -File -Force -ErrorAction SilentlyContinue
    $mb = [math]::Round((($files | Measure-Object Length -Sum).Sum) / 1MB, 2)
    Write-Output "[DRY-RUN] $norm -> $($files.Count) files, $mb MB. Pass -ConfirmDelete to purge."
    exit 0
}

$empty = Join-Path $env:TEMP "_empty_purge_$(Get-Random)"
New-Item -ItemType Directory -Path $empty -Force | Out-Null
try {
    robocopy $empty $norm /MIR /R:1 /W:1 /NP /NFL /NDL /NJH /NJS | Out-Null
    Remove-Item -LiteralPath $norm -Recurse -Force -ErrorAction SilentlyContinue
    Write-Output "Purged: $norm (exists=$(Test-Path -LiteralPath $norm))"
} finally {
    Remove-Item -LiteralPath $empty -Force -ErrorAction SilentlyContinue
}
