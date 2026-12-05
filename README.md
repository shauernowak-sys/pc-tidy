# pc-tidy

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/Platform-Windows%20(PowerShell%205.1%2B)-0078D6.svg)
![Agents](https://img.shields.io/badge/Agents-Antigravity%20%C2%B7%20Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Cursor-black.svg)

**English** | [简体中文](README_CN.md)

A safe, audit-first Windows Agent Skill that solves two everyday headaches: **`C:` drive bloat** and **scattered files you can no longer find** — without breaking installed apps, cloud sync, or personal data.

## Modes at a Glance

| Mode | Best For | What It Covers | Safety & Rollback |
| :--- | :--- | :--- | :--- |
| **`quick`** | Weekly hygiene | `Downloads`, `Desktop`, `Temp`, `pip`/`npm`/`pnpm` caches, Recycle Bin | Read-only plan & approval first |
| **`organize`** | Messy or hard-to-find files | Diagnoses local/cloud splits, restructures folders, creates OneDrive `.lnk` | `-WhatIf` preview + `undo-manifest-*.json` |
| **`deep`** | Full-PC cleanup & reclaim | Full disk audit, 4-way uninstalled-app cleanup, NTFS Junction migration, folder restructuring | System blocklist + backup-verified Junctions |
| **`dedup`** | Duplicate bloat in a folder | Exact `SHA256` + filename + byte-size duplicate scan on target directory | Reports candidates before any deletion |

## Before & After Example

```text
BEFORE (Scattered & Bloated)                    AFTER (Structured & Recoverable)
C:\Users\<User>\Downloads\                      <DataDrive>\
├── resume_v2.pdf                               ├── 01_Personal_IDs\
├── setup_installer_1.4.exe  (redundant)        ├── 02_Career_Study\          <- resume_v2.pdf
├── project-backup.zip                          ├── 03_Work_School_Docs\
C:\Users\<User>\Desktop\                        │   └── CloudDocs.lnk       -> OneDrive\Documents (organized in-place)
├── AppProj (2)\             (misnamed repo)    ├── 04_Projects\
C:\LargeApp\data\            (45 GB on C:\)     │   ├── finance-app\        <- renamed from AppProj (2)
D:\OldStuff\                 (stale copies)     │   └── _Archive\           <- project-backup.zip
                                                └── 05_Media_Tools\
                                                C:\LargeApp\data\ <== Junction ==> D:\LargeApp\data\  (45 GB offloaded)
                                                + undo-manifest-20261206.json (one-step rollback)
```

## Safety Guardrails

- **Read-only plan first**: Never deletes, moves, or renames anything before showing an audit plan and getting explicit user confirmation.
- **Explicit trigger only**: Sets `disable-model-invocation: true` in [SKILL.md](SKILL.md) to prevent accidental background activation.
- **4-way app verification**: Cross-checks Registry Uninstall keys, `Program Files` / `Local\Programs`, Store `Appx`, and running processes/services before flagging leftovers (see [windows-safety.md](references/windows-safety.md)).
- **Blocklist & reparse-point safety**: Blocks `C:\`, `D:\`, `$env:SystemRoot`, `Program Files`, and `$env:USERPROFILE`; detects NTFS Junctions/symlinks so links are never blindly deleted recursively.
- **Long-path & conflict safe**: Uses `robocopy /MIR` for `>260`-character `node_modules` / `.pnpm` trees and `-LiteralPath` for bracketed or non-ASCII filenames.
- **Reversible moves**: Batch moves run through [apply_move_plan.ps1](scripts/apply_move_plan.ps1) and can be reversed in one command via [undo_moves.ps1](scripts/undo_moves.ps1).

## Installation

```bash
npx skills add shauernowak-sys/pc-tidy -g -y
```

Or copy this repository into `~/.agents/skills/pc-tidy/` (Antigravity / Codex) or `~/.claude/skills/pc-tidy/` (Claude Code).

## Usage

Invoke `pc-tidy` explicitly in your agent chat:

- *"Use `pc-tidy` in `quick` mode to clean up Downloads and temp caches."*
- *"Use `pc-tidy` in `organize` mode to fix my messy Downloads, Desktop, and scattered project folders."*
- *"Use `pc-tidy` in `deep` mode to audit my drives, clean uninstalled app leftovers, and migrate large folders off C:."*
- *"Use `pc-tidy` in `dedup` mode to find duplicate files in `D:/Work`."*

Tip: Pair `quick` + `organize` in a weekly scheduled automation (auto-cleaning safe temp/package caches while requiring approval before moving or deleting files).

To roll back a batch reorganization:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/undo_moves.ps1" -ManifestPath "undo-manifest-<timestamp>.json"
```

## Repository Structure

```text
pc-tidy/
├── SKILL.md
├── README.md
├── README_CN.md
├── LICENSE
├── references/
│   └── windows-safety.md
└── scripts/
    ├── audit_pc.ps1
    ├── apply_move_plan.ps1
    ├── move_with_junction.ps1
    ├── purge_longpath.ps1
    └── undo_moves.ps1
```

## License

[MIT](LICENSE)
