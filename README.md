# pc-tidy

A Windows PC audit, safe cleanup, cross-drive migration, duplicate detection, and folder restructuring skill for AI coding agents (Antigravity, Codex, Claude Code, Cursor, etc.).

## Features

- **Four Modes**:
  - `quick`: Fast hygiene check on `Downloads`, `Desktop`, `Temp`, package caches, and Recycle Bin.
  - `organize`: Diagnose scattered files (local vs. OneDrive split, mixed `Downloads`, misnamed/duplicate projects) and restructure folders into a clean hierarchy with automatic rollback logging.
  - `deep`: Full-PC disk audit, 4-way installed-app cross-verification (Registry Uninstall, `Program Files`, `AppData/Local/Programs`, Store `Appx` + processes), cross-drive NTFS Junction migration, and folder restructuring.
  - `dedup`: Exact SHA256 + filename + size duplicate detection on a target directory.
- **Safety Guardrails**:
  - Read-only plan & user confirmation before any write/delete.
  - Reparse-point / Junction detection so symlinks are never blindly traversed.
  - Drive-root & system-root blocklist (`C:\`, `D:\`, `$env:SystemRoot`, `Program Files`, `$env:USERPROFILE`).
  - `robocopy /MIR` purging for `>260`-character Windows paths (`node_modules`, `.pnpm`).
  - Manifest-driven folder reorganization (`scripts/apply_move_plan.ps1`) + `scripts/undo_moves.ps1` for one-step rollback.

## Installation

```bash
npx skills add shauernowak-sys/pc-tidy -g -y
```

Or copy this directory into `~/.agents/skills/pc-tidy/` (or `~/.claude/skills/pc-tidy/`).

## Usage

Because `disable-model-invocation: true` is set to prevent accidental runs, invoke `pc-tidy` explicitly in chat:

- *"Use `pc-tidy` in `quick` mode to clean up Downloads and temp caches."*
- *"Use `pc-tidy` in `organize` mode to restructure my messy Downloads, Desktop, and scattered project folders."*
- *"Use `pc-tidy` in `deep` mode to audit my drives, uninstalled app leftovers, and folder structure."*
- *"Use `pc-tidy` in `dedup` mode to find duplicate files in `D:/Projects`."*

## Repository Structure

```text
pc-tidy/
├── SKILL.md
├── README.md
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
