# ANSYS 自动化接口一键配置 Wiki

欢迎使用 **ANSYS 自动化接口一键配置** Wiki。本 Wiki 是项目 [README](https://github.com/dududuriverfish-glitch/ansys-auto-setup-#readme) 的详细文档，介绍如何在 Windows 上快速部署 **ANSYS 2027 R1** 的 Workbench / Fluent / Python API 自动化环境。

> **早期版本声明**：本项目仍处于早期开发与试用阶段，**目前仅供参考**，仅在少数样本组实验场景中做过试用，尚未经过广泛测试与社区验证。脚本、生成的包装脚本、配置格式与文档均可能继续调整；使用前请自行审阅，并在备份/测试环境中先做 `-DryRun` 或小范围验证，不建议直接用于生产或关键任务。

- 仓库地址：<https://github.com/dududuriverfish-glitch/ansys-auto-setup->
- 问题反馈：<https://github.com/dududuriverfish-glitch/ansys-auto-setup-/issues>
- 许可证：[MIT License](https://github.com/dududuriverfish-glitch/ansys-auto-setup-/blob/main/LICENSE)

## 这是什么

把 **ANSYS 2027 R1** 的自动化环境做成“复制即用”的脚本包：在任意一台已安装 ANSYS 2027 R1 的 Windows 电脑上运行后，自动完成：

1. 探测本机 ANSYS 2027 R1（v271）的安装路径；**当前仅支持 2027 R1，2020–2026 等其它版本暂不支持**；
2. 写入用户级 `AWP_ROOT271` 与 `ANSYSLMD_LICENSE_FILE` 环境变量（无需管理员权限）；
3. 创建纯 ASCII 工作目录 `%USERPROFILE%\ansys-auto\` 与 `config.json`；
4. 生成便携包装脚本 `run_wb.ps1`（Workbench 批处理）、`run_fluent.ps1`（Fluent journal，支持批处理/GUI）、`ansys-env.ps1`（当前会话加载环境）；
5. 创建 Python 虚拟环境并安装/校验 `ansys-fluent-core`（PyFluent）、`ansys-mapdl-core`（PyMAPDL）、`ansys-workbench-core`（PyWorkbench）；
6. 可选运行一次最小 Workbench 批处理冒烟测试（`-SmokeTest`）。

> 适用于 Windows 10/11，PowerShell 5.1 及以上。脚本不会安装 ANSYS 本体，也不会生成许可证。

## 文档导航

| 页面 | 内容 |
|---|---|
| [快速开始](快速开始) | 前置条件、安装步骤、常用参数、脚本自动完成项、部署后用法 |
| [工作目录与生成文件](工作目录与生成文件) | `%USERPROFILE%\ansys-auto\` 结构、`config.json` 字段、各包装脚本细节 |
| [Python API](Python-API) | PyFluent / PyMAPDL / PyWorkbench 的安装、镜像、离线与版本兼容说明 |
| [许可证与组件判定](许可证与组件判定) | 报告提示“许可证未配置”或“MAPDL 未安装”时怎么处理 |
| [故障排查](故障排查) | 探测失败、冒烟失败、pip 失败等常见问题 |
| [已知限制与验证](已知限制与验证) | 使用限制、已验证环境（仅 ANSYS 2027 R1） |
| [配套 Agent Skill](配套-Skill) | `skills/ansys-fluent-modeling/` 的内容与使用方法 |

## 最短路径

```powershell
# 1. 获取仓库
git clone https://github.com/dududuriverfish-glitch/ansys-auto-setup-.git
cd .\ansys-auto-setup-

# 2. 运行配置（-License 按目标机实际情况填写；也可直接双击 Setup-AnsysAuto.bat）
powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-AnsysAuto.ps1 -License "1055@许可证服务器" -SmokeTest

# 3. 使用
. "$HOME\ansys-auto\ansys-env.ps1"
& "$HOME\ansys-auto\run_wb.ps1" -Script .\job.py -Version 2027R1
& "$HOME\ansys-auto\run_fluent.ps1" -Journal .\job.jou -Dimension 3ddp -Threads 4
& "$HOME\ansys-auto\venv\Scripts\python.exe" .\my_pyfluent_script.py
```

遇到问题先看 [故障排查](故障排查)；换电脑出现“许可证未配置 / MAPDL 未安装”提示时看 [许可证与组件判定](许可证与组件判定)。

## 仓库内容

| 文件/目录 | 作用 |
|---|---|
| `Setup-AnsysAuto.ps1` | 主配置脚本 |
| `Setup-AnsysAuto.bat` | 双击启动器（`-ExecutionPolicy Bypass`，结束暂停） |
| `skills/ansys-fluent-modeling/` | 可选 Agent Skill：ANSYS Fluent 建模与自动化接管指南 |
| `wiki/` | 本 Wiki 页面源文件（与线上 Wiki 同步维护） |
| `LICENSE` | MIT 许可证 |

## AI 生成声明与免责声明

本 Wiki 与仓库内容由 AI 编程助手在人工需求、环境信息和测试反馈下辅助生成，已尽力核对但不保证完全无误或适用于所有环境；本项目仍处于早期阶段，**仅供参考**，仅在少数样本组实验场景中做过试用，当前仅在 Windows + PowerShell 5.1 + **ANSYS 2027 R1（v271）** 上做过实际运行验证，其它 ANSYS 版本不支持。使用前请自行审阅，并先在目标环境用 `-DryRun` 或小范围测试。脚本会修改用户级环境变量并调用 ANSYS / Python 等外部程序，重要工作前请备份现有配置。

本项目与 Ansys, Inc. 无关联；ANSYS、Fluent、Workbench 等名称是其各自所有者的商标。本仓库不包含、不分发 ANSYS 软件本体或任何许可证文件，使用者需自行拥有合法授权。
