---
name: pc-tidy
description: Audit Windows disk usage, clean verified uninstalled-app leftovers and caches, migrate large data directories across drives via NTFS junctions, detect duplicates, and reorganize scattered folder structures with rollback logging. Use when the user asks to clean up their PC, free disk space, reorganize messy folders, fix scattered files they cannot find, or clean Downloads/Desktop/Documents.
disable-model-invocation: true
---

# PC Cleanup & Organization (Windows)

Audit disk usage, eliminate safe redundancy, and reorganize scattered files/folders into a clear structure on Windows without breaking installed apps, cloud sync, or personal data.

## Modes

Choose the lightest mode matching the request:
- **Quick (`quick`)**: Fast cleanup of `Downloads`, `Desktop`, `Temp`, package caches, and Recycle Bin.
- **Organize (`organize`)**: Diagnose why files are hard to find and restructure messy folders (`Downloads`, `Desktop`, `Documents`, `Pictures`, `OneDrive`, scattered project roots) into a clean hierarchy with rollback logging.
- **Deep (`deep`)**: Full-PC audit + uninstalled-app cleanup + cross-drive junction migration + folder restructuring (`quick` + `organize` + system-wide cleanup).
- **Dedup (`dedup`)**: Hash + name + size duplicate scan on a specific directory.

## Core Safety Rules

1. **Read-only first**: Never delete, move, or rename anything before presenting the audit/structure plan and receiving explicit user approval.
2. **Never blindly trust folder names**: Sample contents and timestamps before calling a folder a duplicate or archiving it (e.g., `Project (2)` may be a completely separate project).
3. **Verify before deleting app folders**: Cross-check all four installation sources (`Uninstall` registry, `Program Files`, `AppData/Local/Programs`, Store `Appx`) plus running processes. See [windows-safety.md](references/windows-safety.md).
4. **Check reparse points before touching**: Never recurse-delete through an NTFS Junction or symlink (`LinkType` / `ReparsePoint`); unlink the junction itself first.
5. **Manifest-driven moves & rollback**: Always execute batch folder restructuring via [apply_move_plan.ps1](scripts/apply_move_plan.ps1) so every move/rename is logged to `undo-manifest-*.json` and reversible via [undo_moves.ps1](scripts/undo_moves.ps1).
6. **Tiered deletion**: Prefer moving questionable items to `_Archive` or the Recycle Bin; reserve permanent deletion for verified caches, OS ISOs, or `>260`-char `node_modules` after user confirmation.

## Workflow

### Step 1: Understand Scope
Confirm mode (`quick` / `organize` / `deep` / `dedup`), target drives or folders, whether the user wants a custom folder layout or the generic template in [windows-safety.md](references/windows-safety.md), and any directories to leave untouched.

### Step 2: Read-Only Audit & Structure Diagnosis
Run `scripts/audit_pc.ps1` (resolve relative to this skill's directory) to inspect drives, folder sizes, installed apps, and optional duplicates:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/audit_pc.ps1"
# With duplicate hash scan on a target directory:
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/audit_pc.ps1" -TargetDir "D:/Work" -CheckDuplicates
```
For protected folders (`Desktop`, `Documents`, `Downloads`, `AppData/Roaming`), run outside the sandbox only when read access is denied.

When running `organize` or `deep`, also diagnose **find-ability root causes** (see [windows-safety.md](references/windows-safety.md)):
- **Local vs. cloud split**: e.g., important files in `OneDrive/Documents` while local `Documents` holds app/chat data.
- **Mixed `Downloads` dumping ground**: personal IDs/resumes/docs mixed with one-time `.exe`/`.msi` installers.
- **Scattered projects & misleading names**: code spread across `Desktop`, `Documents`, drive roots, and multiple `*-backup` / `(2)` copies.
- **Active vs. stale clutter**: unfinished drafts or old versions not separated into `_Archive/`.

### Step 3: Classify Findings & Design Target Tree
1. **Cleanup candidates** (for `quick` / `deep`):
   - Safe temp & `*-updater` caches; verified uninstalled-app leftovers; installed `.exe`/`.msi` installers & exact SHA256 duplicates; optional large app caches (reported separately, never cleared without explicit consent).
   - Cross-drive migration candidates (`>5 GB` unlocked folders or `vms`/`cache` subdirs if locked by a service).
2. **Folder restructuring mapping** (for `organize` / `deep`):
   - Map every scattered file/folder to a clean target hierarchy (generic template: `01_Personal_IDs`, `02_Career_Study`, `03_Work_School_Docs`, `04_Projects` + `_Archive`, `05_Media_Tools`, or user's preferred layout).
   - Keep cloud-synced folders (`OneDrive`) organized **in-place** and place a `.lnk` shortcut in the local main directory instead of breaking sync.
   - Rename misleading folders (after checking contents) and consolidate active vs. backup project copies (`_Archive/`).

### Step 4: Present Plan & Wait for Approval
Present a concise plan before writing anything:
```markdown
# Cleanup & Organization Plan

## Current State & Root Causes
- Drives / Target: [summary]
- Why files are hard to find / bloated: [findings]

## Proposed Actions
1. **Cross-drive migrations (Junction)**: [source -> target, size]
2. **Safe deletions**: [verified leftovers, duplicates, caches — total GB]
3. **Folder restructuring**:
   - Target tree diagram
   - Key move/rename mappings (`Current -> Target`)

## Items Needing Your Decision
- [Optional large caches, ambiguous backups/projects, unsure files]

Proceed? (yes / modify)
```

### Step 5: Execute Safely
- **Migrate large dirs across drives**: Run [move_with_junction.ps1](scripts/move_with_junction.ps1) (verifies `1.2x` free space, `robocopy` counts/bytes, creates Junction, then removes backup).
- **Delete deep/long-path (`>260`-char) folders**: Run [purge_longpath.ps1](scripts/purge_longpath.ps1) with `-ConfirmDelete`.
- **Reorganize & rename folders**: Write a JSON move plan `[{"Source":"...","Destination":"..."}]`, preview with `-WhatIf`, then execute via [apply_move_plan.ps1](scripts/apply_move_plan.ps1):
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/apply_move_plan.ps1" -PlanPath "move-plan.json" -WhatIf
  powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/apply_move_plan.ps1" -PlanPath "move-plan.json"
  ```
  This automatically handles filename conflicts (`Rename` or `Skip`), uses `-LiteralPath` safely, and outputs `undo-manifest-<timestamp>.json`.

### Step 6: Verify & Hand Back
1. Confirm moved projects/files exist at destinations and check Desktop `.lnk` shortcuts for broken targets (see [windows-safety.md](references/windows-safety.md)).
2. Report before/after drive free space, restructured folder map, and the path to `undo-manifest-*.json`.
3. Suggest a lightweight `quick` or `organize` cadence to keep `Downloads` clean.

## Additional Resources
- For the generic folder template, find-ability checklist, protected blocklist, shortcut checks, and PowerShell 5.1 pitfalls, see [windows-safety.md](references/windows-safety.md).
