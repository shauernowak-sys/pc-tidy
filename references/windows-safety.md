# Windows Safety Rules & Generic Directory Template

## 1. Generic Folder Architecture Template

Adapt names to the user's language, keeping work, personal docs, projects, and media cleanly separated on a secondary data drive (e.g., `D:/`) when available:

```text
<DataDrive>/
├── 01_Personal_IDs/        # IDs, diplomas, certificates, permanent personal records
├── 02_Career_Study/        # Resumes, job applications, exam prep, study materials
├── 03_Work_School_Docs/    # Active work/school docs (+ .lnk shortcut to OneDrive/cloud docs)
├── 04_Projects/            # All code & AI workspaces (one canonical folder per project)
│   └── _Archive/           # Old versions, backups, training zips, retired experiments
└── 05_Media_Tools/         # Portable tools, drivers, audio/video assets, ebooks
```

### Find-Ability Diagnosis Checklist (`organize` / `deep`)
When users say they cannot find files, explicitly check for:
1. **Local vs. Cloud split**: Standard `Documents`/`Pictures` vs. `OneDrive` folders holding different subsets of personal files.
2. **Mixed `Downloads`**: High-value personal records/resumes buried among `.exe`/`.msi` installers and random archives.
3. **Scattered & misnamed projects**: Code directories placed on `Desktop`, `Documents`, and drive roots, or folders named `Project (2)` that are actually unrelated projects.
4. **Active vs. backup overlap**: Multiple copies (`*-master`, `*-backup-*`, `.zip`) sitting beside the working tree instead of in `_Archive/`.

### Cloud-Sync Boundary Rule
- Do **not** pull actively synced `OneDrive` folders out of cloud sync unless the user asks to stop syncing them.
- Instead, organize loose root files inside `OneDrive/Documents` in-place and create a `.lnk` shortcut inside `03_Work_School_Docs/`.

---

## 2. Four-Way Installed-App Verification

Never treat an `AppData` or `C:/Users/<User>` folder as uninstalled based on a single check. Verify **all four** before flagging as a leftover:
1. **Registry Uninstall keys**: `HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*`, `HKLM:\Software\WOW6432Node\...\Uninstall\*`, `HKCU:\Software\...\Uninstall\*`
2. **Program directories**: `C:\Program Files`, `C:\Program Files (x86)`, `$env:LOCALAPPDATA\Programs`
3. **Store / MSIX packages**: `Get-AppxPackage`
4. **Running processes & Windows services**: `Get-Process` and `Get-Service`

### Watch Out For Non-Standard App Locations
- Some portable tools, language runtimes, and CLIs install directly under `$env:USERPROFILE` (e.g., portable utilities, Python/Conda runtimes, or `~/<tool>/bin/`). Always list executables (`*.exe`) inside a directory before deleting it.
- Always preserve plugin, creative-suite, and IDE preset/config folders (e.g., `Documents/<PluginVendor>`, `.vscode`, `.ssh`, `.gitconfig`) if the parent host app is installed.

---

## 3. Protected Blocklist (Never Delete or Move)

- OS & system: `Windows`, `Program Files`, `Program Files (x86)`, `ProgramData`, `System Volume Information`, `$RECYCLE.BIN`, `Recovery`, `hiberfil.sys`, `pagefile.sys`, `swapfile.sys`
- User profile core: `NTUSER.DAT*`, `ntuser.ini`, `AppData` root, Windows shell junctions (`Application Data`, `Cookies`, `Local Settings`, `My Documents`, `My Pictures`, `My Videos`, `My Music`, `NetHood`, `PrintHood`, `Recent`, `SendTo`, `Templates`)
- Active agent & dev credentials: `.ssh`, `.gitconfig`, `.env`, IDE/agent config directories, and API credential files unless explicitly requested.

---

## 4. Windows PowerShell 5.1 Pitfalls & Post-Move Checks

1. **`-LiteralPath` + wildcards**: `-LiteralPath "dir/*.png"` does not expand `*`. Pipe `Get-ChildItem -LiteralPath $dir -Filter '*.png' | Copy-Item` instead.
2. **Bracket/space filenames**: Filenames like `file (1).pdf` or `report [draft].docx` fail with `-Path` because `[` and `]` are wildcard characters. Always pass full single-file paths via `-LiteralPath`.
3. **Paths >260 characters (`node_modules`, `.pnpm`)**: `Remove-Item -Recurse` fails on deep trees. Use `scripts/purge_longpath.ps1` (`robocopy <empty> <target> /MIR`).
4. **ReparsePoints / Junctions**: `Remove-Item -Recurse` on an NTFS Junction can traverse or fail depending on PS version. Check `$item.Attributes -band [IO.FileAttributes]::ReparsePoint` and remove junctions with `cmd /c rmdir "<junction>"`.
5. **ExecutionPolicy blocking `.ps1` shims**: Use `npm.cmd` / `npx.cmd` instead of `npm` / `npx` when PowerShell blocks `.ps1` scripts.
6. **Locked service binaries**: If a `LocalSystem` service blocks moving an app's root folder, migrate its large `vms` / `cache` / `data` subdirectories via `scripts/move_with_junction.ps1` instead.
7. **Post-move `.venv` & `.lnk` check**: Moving a Python project breaks hardcoded paths inside `.venv/Scripts/*.exe` launchers (`python -m ...` still works; recreate `.venv` if needed). Scan Desktop `.lnk` targets after moving folders:
   ```powershell
   $sh = New-Object -ComObject WScript.Shell
   Get-ChildItem "$env:USERPROFILE\Desktop\*.lnk" | ForEach-Object {
     $t = $sh.CreateShortcut($_.FullName).TargetPath
     if ($t -and -not (Test-Path -LiteralPath $t)) { Write-Warning "Broken shortcut: $($_.Name) -> $t" }
   }
   ```
