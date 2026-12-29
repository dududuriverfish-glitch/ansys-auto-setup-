# 配套 Agent Skill

> 返回 [Wiki 首页](Home)

仓库内的 `skills/ansys-fluent-modeling/` 是一个可选的 Agent Skill（面向 OpenCode 等支持 `SKILL.md` 的 AI Coding Agent），用于让后续 Agent 快速接管 ANSYS Fluent/Workbench 工作。

## 内容

| 文件 | 说明 |
|---|---|
| `SKILL.md` | 主入口：三条铁律、接手必读顺序、自动化接口部署步骤、Fluent 建模/求解/验收/后处理/交付流程、项目地图、高频避坑、10 步接管清单 |
| `references/automation-deployment.md` | 部署脚本参数、探测逻辑、生成文件、Python API 安装、许可证查找与组件判定、跨电脑清单与排错 |
| `references/fluent-tui.md` | Fluent journal 模板、收敛补步、报告/云图/导出/相机/XY/Excel/GUI 命令、Workbench/DM/Mechanical/gmsh 要点与坑位表 |
| `references/project-index.md` | 某个热工综合实验项目各仿真组的交付目录、有效/作废工作目录、关键数值、已完成/未完成边界、模板脚本索引 |

## 安装与使用

把 `skills\ansys-fluent-modeling` 文件夹复制到项目的 Agent 技能目录（例如 OpenCode 项目的 `.opencode\skills\ansys-fluent-modeling\` 或用户级 `~/.config/opencode/skills/`），Agent 会自动发现；也可以在对话中显式引用 `@ansys-fluent-modeling`。

技能是否自动生效取决于你使用的 Agent 平台；不安装 Skill 完全不影响部署脚本的使用。

## 注意：项目相关内容

Skill 中涉及的热工实验目录、脚本路径与关键数值针对作者的具体实验项目编写，**本仓库不包含那些仿真资料**，仅保留方法论与模板索引：

- 文档里的 `<project-root>` 指原实验项目根目录；
- `%USERPROFILE%` / `$HOME` 指当前用户目录；
- `C:\Program Files\ANSYS Inc\v271` 是默认安装路径示例，实际以部署脚本探测结果为准；
- 复用到其他项目时，请替换为你的项目路径、组别参数与模板脚本。

## 相关

- [快速开始](快速开始)
- [已知限制与验证](已知限制与验证)
