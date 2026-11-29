# NixOS 配置文件结构说明

> [!IMPORTANT]
> 本仓库的结构、约定与修改方式以根目录 **[AGENTS.md](../AGENTS.md)** 为唯一权威文档。
> 为避免三份文档相互腐化，这里不再重复维护结构说明，新增/修改模块、主机、角色时请直接参考 AGENTS.md。

## 文档分工

| 文档 | 职责 |
| --- | --- |
| `AGENTS.md` | 仓库结构、Snowveil 约定、模块/主机/角色修改方式、secrets 规则、检查流程（**唯一权威**） |
| `README.md` | 面向访客的项目介绍：桌面组件、镜像仓库、徽章 |
| `docs/STRUCTURE.md` | 本文件：文档分工说明与历史迁移记录索引 |
| `docs/nixvim.md` | nixvim（Neovim）使用手册：键位、插件、LSP、典型工作流 |
| `docs/workflow-guide.md` | 工作流使用手册：kitty + herdr + pi + nvim + elio 的上手与场景配方 |
| `docs/*-design.md` | 特定子系统的设计文档（anime-archive、nix-cache 等） |

## 修正记录

历史上本文档单独维护完整结构说明，已与 AGENTS.md 合并。需要注意的既有事实更正：

- `yc-hk-1` / `hd-sg-1` 的磁盘配置文件为 `disk.nix`（不是 `disko-config.nix`）。
- 主题不使用 Stylix；Dracula 由 `modules/desktop/theme/` 手写实现。
- 存在第四台主机 `hd-sg-1`（BIOS 虚拟机，最小 server 角色）与 `iso` 镜像主机。
- 根目录一次性脚本已归入 `scripts/`；`vm.nix` 位于 `apps/vm/vm.nix`。
