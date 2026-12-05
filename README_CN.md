# pc-tidy

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Platform: Windows](https://img.shields.io/badge/Platform-Windows%20(PowerShell%205.1%2B)-0078D6.svg)
![Agents](https://img.shields.io/badge/Agents-Antigravity%20%C2%B7%20Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Cursor-black.svg)

[English](README.md) | **简体中文**

一个**安全优先、先审计后执行**的 Windows Agent Skill，专治两大常见痛点：**C 盘空间莫名爆满**，以及**文件散落在桌面、下载和网盘里找不到**——全过程不破坏已安装软件、云同步与个人数据。

## 四种模式一览

| 模式 | 适用场景 | 处理范围 | 安全与回滚机制 |
| :--- | :--- | :--- | :--- |
| **`quick`** | 日常轻量维护 | `Downloads`、`Desktop`、`Temp`、`pip`/`npm`/`pnpm` 缓存、回收站 | 先出只读方案，确认后执行 |
| **`organize`** | 文件乱、找不到 | 诊断本地/云端割裂，重构目录层级，保留 OneDrive 原位整理并建 `.lnk` | `-WhatIf` 预览 + `undo-manifest-*.json` |
| **`deep`** | 全盘大扫除与扩容 | 全盘审计、4 路校验卸载残留、NTFS Junction 跨盘无损搬家、目录重构 | 系统黑名单 + 校验后删源目录 |
| **`dedup`** | 清理重复文件 | 对指定目录做 `SHA256` + 文件名 + 大小精确查重 | 仅列出重复候选，审批后再删 |

## 整理前后对比示例

```text
整理前（杂乱且占用 C 盘）                       整理后（清晰且可一键回滚）
C:\Users\<User>\Downloads\                      <DataDrive>\
├── 简历_v2.pdf                                 ├── 01_Personal_IDs\          （个人证件）
├── 安装包_1.4.exe            （已装冗余）       ├── 02_Career_Study\          <- 简历_v2.pdf
├── project-backup.zip                          ├── 03_Work_School_Docs\
C:\Users\<User>\Desktop\                        │   └── CloudDocs.lnk       -> OneDrive\Documents（原位整理）
├── AppProj (2)\              （误导命名）       ├── 04_Projects\
C:\LargeApp\data\             （占 C 盘 45 GB）  │   ├── finance-app\        <- 从 AppProj (2) 重命名
D:\OldStuff\                  （散落旧拷贝）     │   └── _Archive\           <- project-backup.zip
                                                └── 05_Media_Tools\
                                                C:\LargeApp\data\ <== Junction ==> D:\LargeApp\data\ （无损迁出 45 GB）
                                                + undo-manifest-20261206.json（支持一键撤销）
```

## 安全护栏

- **只读方案先行**：任何删除、移动或重命名前，必须先给出清理/整理方案并获得你的明确确认。
- **防误触发开关**：[SKILL.md](SKILL.md) 默认开启 `disable-model-invocation: true`，仅在你主动点名时运行。
- **4 路交叉验证残留**：联合核对注册表卸载项、`Program Files` / `Local\Programs`、微软商店 `Appx` 与运行中进程/服务（详见 [windows-safety.md](references/windows-safety.md)）。
- **目录黑名单与符号链接保护**：内置 `C:\`、`D:\`、系统盘与用户根目录保护；删除前先识别 NTFS Junction，绝不顺着软链误删目标数据。
- **超长路径与特殊文件名兼容**：用 `robocopy /MIR` 清理 `>260` 字符的 `node_modules` / `.pnpm`，并用 `-LiteralPath` 安全处理中文、空格与方括号文件名。
- **清单驱动、可一键反悔**：批量目录整理通过 [apply_move_plan.ps1](scripts/apply_move_plan.ps1) 执行，不满意可用 [undo_moves.ps1](scripts/undo_moves.ps1) 一键还原。

## 安装方法

```bash
npx skills add shauernowak-sys/pc-tidy -g -y
```

也可直接将本仓库复制到 `~/.agents/skills/pc-tidy/`（Antigravity / Codex）或 `~/.claude/skills/pc-tidy/`（Claude Code）。

## 使用示例

在对话中直接点名调用 `pc-tidy`：

- *“用 `pc-tidy` 的 `quick` 模式清理 Downloads 和临时缓存。”*
- *“用 `pc-tidy` 的 `organize` 模式把桌面、下载和散落的项目文件夹理顺。”*
- *“用 `pc-tidy` 的 `deep` 模式扫描全盘空间、卸载残留并把大目录无损迁到 D 盘。”*
- *“用 `pc-tidy` 的 `dedup` 模式找出 `D:/Work` 里的重复文件。”*

小技巧：可搭配每周定时任务运行 `quick + organize`（自动清安全缓存，涉及移动或删除用户文件前仍停下等你审批）。

如需回滚最近一次批量整理：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "scripts/undo_moves.ps1" -ManifestPath "undo-manifest-<timestamp>.json"
```

## 仓库结构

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

## 开源协议

[MIT](LICENSE)
