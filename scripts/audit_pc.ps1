param(
    [string]$TargetDir = "",
    [switch]$CheckDuplicates,
    [int]$TopFolders = 15
)

$ErrorActionPreference = 'SilentlyContinue'

function Get-SafeSizeMB {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $item = Get-Item -LiteralPath $Path -Force
    if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { return 0 }
    $sum = 0L
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Path)
    while ($stack.Count -gt 0) {
        $curr = $stack.Pop()
        try {
            foreach ($f in [System.IO.Directory]::EnumerateFiles($curr)) {
                try { $sum += ([System.IO.FileInfo]$f).Length } catch {}
            }
            foreach ($d in [System.IO.Directory]::EnumerateDirectories($curr)) {
                try {
                    $di = [System.IO.DirectoryInfo]$d
                    if (-not ($di.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
                        $stack.Push($d)
                    }
                } catch {}
            }
        } catch {}
    }
    return [math]::Round($sum / 1MB, 1)
}

Write-Output "=== 1. Drive Usage ==="
[System.IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady } | Select-Object Name, DriveFormat,
    @{N='TotalGB';E={[math]::Round($_.TotalSize/1GB, 2)}},
    @{N='FreeGB';E={[math]::Round($_.AvailableFreeSpace/1GB, 2)}},
    @{N='UsedGB';E={[math]::Round(($_.TotalSize - $_.AvailableFreeSpace)/1GB, 2)}} | Format-Table -AutoSize

Write-Output "=== 2. User Shell Folders & Profile Top Folders (MB) ==="
$userRoot = $env:USERPROFILE
$profileDirs = Get-ChildItem -LiteralPath $userRoot -Directory -Force | Where-Object {
    $_.Name -notin @('AppData','Application Data','Cookies','Local Settings','My Documents','NetHood','PrintHood','Recent','SendTo','Templates')
}
$pRes = foreach ($d in $profileDirs) {
    $isLink = [bool]($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint)
    $sz = if ($d.Name -eq 'OneDrive') { Get-SafeSizeMB $d.FullName } else { Get-SafeSizeMB $d.FullName }
    [PSCustomObject]@{ Name = $d.Name; SizeMB = $sz; Reparse = $isLink; LastWrite = $d.LastWriteTime }
}
$pRes | Sort-Object SizeMB -Descending | Select-Object -First $TopFolders | Format-Table -AutoSize

Write-Output "=== 3. AppData\Local Top $TopFolders Folders (MB) ==="
$appLocal = Join-Path $env:LOCALAPPDATA ''
$lRes = Get-ChildItem -LiteralPath $appLocal -Directory -Force | ForEach-Object {
    [PSCustomObject]@{ Name = $_.Name; SizeMB = (Get-SafeSizeMB $_.FullName); LastWrite = $_.LastWriteTime }
}
$lRes | Sort-Object SizeMB -Descending | Select-Object -First $TopFolders | Format-Table -AutoSize

Write-Output "=== 4. Installed Software Count (4-way snapshot) ==="
$regPaths = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$regApps = Get-ItemProperty $regPaths | Where-Object { $_.DisplayName } | Select-Object -ExpandProperty DisplayName -Unique
$appxApps = Get-AppxPackage | Select-Object -ExpandProperty Name -Unique
Write-Output "Registry Uninstall entries: $($regApps.Count) | Store Appx entries: $($appxApps.Count)"

if ($TargetDir -and (Test-Path -LiteralPath $TargetDir)) {
    Write-Output "=== 5. Target Directory Overview: $TargetDir ==="
    $items = Get-ChildItem -LiteralPath $TargetDir -Force
    $fileCnt = ($items | Where-Object { -not $_.PSIsContainer }).Count
    $dirCnt = ($items | Where-Object { $_.PSIsContainer }).Count
    Write-Output "Top-level -> Files: $fileCnt, Folders: $dirCnt"
    $items | Group-Object Extension | Sort-Object Count -Descending | Select-Object -First 15 Name, Count | Format-Table -AutoSize

    if ($CheckDuplicates) {
        Write-Output "=== 6. Duplicate Hash Scan (excl. .git/node_modules/.venv) ==="
        $allFiles = Get-ChildItem -LiteralPath $TargetDir -Recurse -File -Force | Where-Object {
            $_.Length -gt 0 -and $_.FullName -notmatch '\\(\.git|node_modules|\.venv|__pycache__)\\'
        }
        $bySize = $allFiles | Group-Object Length | Where-Object { $_.Count -gt 1 }
        $dups = @()
        foreach ($grp in $bySize) {
            $hashed = $grp.Group | ForEach-Object {
                [PSCustomObject]@{ Path = $_.FullName; SizeMB = [math]::Round($_.Length/1MB, 2); Hash = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
            }
            $hashed | Group-Object Hash | Where-Object { $_.Count -gt 1 } | ForEach-Object {
                $dups += $_.Group
            }
        }
        if ($dups.Count -gt 0) {
            $dups | Format-Table -AutoSize
        } else {
            Write-Output "No exact content duplicates found."
        }
    }
}
