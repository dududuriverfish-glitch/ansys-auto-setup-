# ANSYS 自动化接口一键配置

[![GitHub stars](https://img.shields.io/github/stars/dududuriverfish-glitch/ansys-auto-setup-?style=flat&labelColor=444444&color=eac54f)](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/stargazers)
[![GitHub issues](https://img.shields.io/github/issues/dududuriverfish-glitch/ansys-auto-setup-?style=flat&labelColor=444444&color=1F883D)](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/issues)
[![License](https://img.shields.io/github/license/dududuriverfish-glitch/ansys-auto-setup-?style=flat&labelColor=444444&color=blue)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Windows-0078D6?style=flat&logo=windows&labelColor=444444)](#)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=flat&logo=powershell&labelColor=444444)](#)
[![ANSYS](https://img.shields.io/badge/ANSYS-2027%20R1-FFB71B?style=flat&labelColor=444444)](#)
[![Status](https://img.shields.io/badge/Status-early%20stage%20%C2%B7%20reference%20only-orange?style=flat&labelColor=444444)](#)

把 **ANSYS 2027 R1** 的自动化环境做成可复制使用的脚本包：在已安装 ANSYS 2027 R1 的 Windows 电脑上运行后，自动完成环境探测、环境变量配置、工作目录创建、Workbench / Fluent 便携包装脚本生成，以及 Python API（PyFluent / PyMAPDL / PyWorkbench）虚拟环境安装与 import 校验。

当前仅支持并验证 **ANSYS 2027 R1（v271）**；2020–2026 等其它 ANSYS 版本暂不支持，也不承诺兼容。

> **早期版本声明**：本项目仍处于早期开发与试用阶段，**目前仅供参考**，仅在少数样本组实验场景中做过试用，尚未经过广泛测试与社区验证。脚本、生成的包装脚本、配置格式与文档均可能继续调整或出现不兼容变更；使用前请自行审阅，先在备份/测试环境中用 `-DryRun` 或小范围测试验证，不建议直接用于生产或关键任务。

适用于 Windows 10/11，PowerShell 5.1 及以上（系统自带即可）。无需管理员权限（只写当前用户级环境变量）。

**English:** A portable setup toolkit for ANSYS 2027 R1 automation on Windows. It detects ANSYS 2027 R1 (v271), configures `AWP_ROOT271` and license environment variables, creates ASCII work directories and portable Workbench / Fluent wrappers, and prepares a Python virtual environment with PyFluent, PyMAPDL and PyWorkbench. Only ANSYS 2027 R1 (v271) is supported and verified; other ANSYS versions are not supported. **Early-stage project: provided for reference only and tested only on a small number of sample-group experiments; use with caution, review the scripts, and validate in a test environment before relying on it.**

## 核心特性

- **自动探测**：从 `AWP_ROOT271` 环境变量、注册表、卸载信息与常见磁盘路径定位 `v271` 安装目录；检测到其它 ANSYS 版本时会忽略并提示。
- **零手工环境配置**：自动写入用户级 `AWP_ROOT271`、`ANSYSLMD_LICENSE_FILE`，无需管理员权限。
- **三个自动化入口全覆盖**：Workbench 批处理（`run_wb.ps1`）、Fluent journal（`run_fluent.ps1`，支持批处理/GUI）与 Python API（PyFluent / PyMAPDL / PyWorkbench）。
- **不写死路径**：生成的包装脚本从 `config.json` 读取安装路径与许可证；`-Version` 仅接受 2027 R1 的写法（`271`、`v271`、`27.1`、`2027R1`、`2027 R1` 等）。
- **自检报告**：可选 Workbench 冒烟测试（`-SmokeTest`），输出日志与 `config.json`，失败可追溯。
- **配套 Agent Skill**：`skills/ansys-fluent-modeling/` 提供 ANSYS Fluent 建模、求解、后处理、验收与避坑流程，方便 AI Coding Agent 快速接管（针对具体热工实验项目编写，可按需裁剪）。

## 快速开始

```powershell
# 1. 获取仓库（或直接下载 ZIP 解压）
git clone https://github.com/dududuriverfish-glitch/ansys-auto-setup-.git
cd .\ansys-auto-setup-

# 2. 双击 Setup-AnsysAuto.bat；或在 PowerShell 中运行（-License 按目标机实际情况填写）
powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-AnsysAuto.ps1 -License "1055@许可证服务器" -SmokeTest
```

不传 `-License` 时会沿用系统已有的 `ANSYSLMD_LICENSE_FILE`。部署完成后在 `%USERPROFILE%\ansys-auto\` 生成环境，直接使用：

```powershell
. "$HOME\ansys-auto\ansys-env.ps1"
& "$HOME\ansys-auto\run_wb.ps1" -Script .\job.py -Version 2027R1
& "$HOME\ansys-auto\run_fluent.ps1" -Journal .\job.jou -Dimension 3ddp -Threads 4
& "$HOME\ansys-auto\venv\Scripts\python.exe" .\my_pyfluent_script.py
```

更详细的参数、部署产物、Python API、许可证与排错请见 **[Wiki](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki)**。

## 文档（Wiki）

| 页面 | 内容 |
|---|---|
| [快速开始](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/快速开始) | 前置条件、常用参数、脚本自动完成项、部署后用法 |
| [工作目录与生成文件](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/工作目录与生成文件) | `%USERPROFILE%\ansys-auto\` 结构、`config.json`、包装脚本细节 |
| [Python API](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/Python-API) | PyFluent / PyMAPDL / PyWorkbench 安装、镜像、离线与版本兼容说明 |
| [许可证与组件判定](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/许可证与组件判定) | 找不到许可证？MAPDL 未安装？其他电脑常见反馈处理 |
| [故障排查](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/故障排查) | 探测失败、冒烟失败、pip 失败等常见问题 |
| [已知限制与验证](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/已知限制与验证) | 使用限制、已验证环境（仅 ANSYS 2027 R1） |
| [配套 Agent Skill](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/配套-Skill) | `skills/ansys-fluent-modeling/` 的内容与使用方法 |

## 仓库内容

| 文件/目录 | 作用 |
|---|---|
| `Setup-AnsysAuto.ps1` | 主配置脚本 |
| `Setup-AnsysAuto.bat` | 双击启动器（带上 `-ExecutionPolicy Bypass`，结束自动暂停显示结果） |
| `skills/ansys-fluent-modeling/` | 可选的 OpenCode/Agent Skill：ANSYS Fluent 建模与自动化接管指南 |
| `wiki/` | GitHub Wiki 页面源文件（与线上 Wiki 同步维护） |
| `LICENSE` | MIT 许可证 |
| `.gitignore` | 忽略本地生成的日志、venv、work 等临时文件 |

## AI 生成声明

本仓库的脚本、文档及配套 Skill（包括 `Setup-AnsysAuto.ps1`、`README.md`、`wiki/` 与 `skills/ansys-fluent-modeling/` 下的内容）是在人工提出需求、提供环境信息并参与测试反馈的过程中，由 **AI 编程助手辅助生成**的，可能同时包含人工修改。

- 生成内容已尽力核对，并在 Windows + PowerShell 5.1 + ANSYS 2027 R1（v271）环境中做过实际运行验证，但**不保证完全无误、完整或适用于所有环境**；使用前请自行审阅代码与文档，并在目标环境先做 `-DryRun` 或小范围测试。
- 本项目当前**处于早期阶段、仅供参考**，仅在少数样本组实验场景中做过试用，尚未经过大规模或多环境验证；脚本、文档与生成的包装脚本可能继续变更，不构成生产级工具或稳定性承诺。
- 本项目当前**只面向 ANSYS 2027 R1（v271）**；2020–2026 等其它 ANSYS 版本未验证、不支持，也不承诺兼容。
- Python API 环境仅做了包安装与 import 校验，未验证与 Fluent / Workbench 的连接；详见 Wiki 的 [Python API](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/Python-API) 与 [已知限制与验证](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/wiki/已知限制与验证)。
- 脚本会修改当前用户级环境变量并调用 ANSYS / Python 等外部程序；请在了解其行为后使用，重要工作前备份现有配置。
- 因使用本仓库内容造成的任何直接或间接损失，作者不承担责任；ANSYS 软件与许可证等第三方授权由使用者自行负责。
- 发现错误或有改进建议，欢迎提交 Issue 或 Pull Request。

## 许可证与声明

本项目采用 [MIT License](LICENSE) 开源。

- 本项目与 Ansys, Inc. 无关联；ANSYS、Fluent、Workbench 等名称是其各自所有者的商标。
- 本仓库只包含自动化配置脚本与文档，**不包含、不分发** ANSYS 软件本体或任何许可证文件；使用者需自行拥有合法的 ANSYS 安装与授权。
- `skills/ansys-fluent-modeling/` 中的项目索引与示例针对具体的热工综合实验项目编写，路径/组别/数据仅作参考，复用到其他项目时请按实际环境调整。
