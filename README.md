# ANSYS 自动化接口一键配置（Windows，2020 R1 – 2027 R1）

把 ANSYS 的自动化环境做成“复制即用”的脚本包：在任意一台已安装 ANSYS 的 Windows 电脑上运行后，自动完成环境探测、环境变量配置、工作目录创建、Workbench / Fluent 便携包装脚本生成，以及 Python API（PyFluent / PyMAPDL / PyWorkbench）虚拟环境安装与校验。

> 适用于 Windows 10/11，PowerShell 5.1 及以上（系统自带即可）。无需管理员权限（只写当前用户级环境变量）。

**English:** A portable, one-click setup toolkit for ANSYS automation on Windows (ANSYS 2020 R1 – 2027 R1). It detects ANSYS installations, configures `AWP_ROOT###` and license environment variables, creates ASCII work directories and portable Workbench / Fluent wrappers, and prepares a Python virtual environment with PyFluent, PyMAPDL and PyWorkbench. An optional agent skill for ANSYS Fluent modeling and project handover is included under `skills/`.

## 核心特性

- **自动探测**：从 `AWP_ROOT###` 环境变量、注册表、卸载信息与常见磁盘路径定位 `v###` 安装目录，支持同机多版本并存。
- **零手工环境配置**：自动写入用户级 `AWP_ROOT###`、`ANSYSLMD_LICENSE_FILE`，无需管理员权限。
- **三个自动化入口全覆盖**：Workbench 批处理（`run_wb.ps1`）、Fluent journal（`run_fluent.ps1`，支持批处理/GUI）与 Python API（PyFluent / PyMAPDL / PyWorkbench）。
- **不写死路径**：生成的包装脚本从 `config.json` 读取版本与路径，用 `-Version 2024R1` 等参数切换版本。
- **自检报告**：可选 Workbench 冒烟测试（`-SmokeTest`），输出日志与 `config.json`，失败可追溯。
- **配套 Agent Skill**：`skills/ansys-fluent-modeling/` 提供 ANSYS Fluent 建模、求解、后处理、验收与避坑流程，方便 AI Coding Agent 快速接管（针对具体热工实验项目编写，可按需裁剪）。

## 仓库内容

| 文件/目录 | 作用 |
|---|---|
| `Setup-AnsysAuto.ps1` | 主配置脚本 |
| `Setup-AnsysAuto.bat` | 双击启动器（带上 `-ExecutionPolicy Bypass`，结束自动暂停显示结果） |
| `README.md` | 本说明 |
| `skills/ansys-fluent-modeling/` | 可选的 OpenCode/Agent Skill：ANSYS Fluent 建模与自动化接管指南（含自动化部署、已验证 Fluent TUI 命令、避坑清单和项目状态索引） |
| `.gitignore` | 忽略本地生成的日志、venv、work 等临时文件 |

## 快速开始

1. 把整个 `ANSYS_AutoSetup` 文件夹复制到目标电脑（路径尽量用 ASCII，不要放桌面中文目录也可以，脚本会处理，但 ASCII 更稳）。
2. 双击 **`Setup-AnsysAuto.bat`**，或在该目录打开 PowerShell 执行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-AnsysAuto.ps1
```

3. 如需指定许可证地址（最常见需要手工提供的一项）：

```powershell
.\Setup-AnsysAuto.bat -License 1055@localhost -SmokeTest
```

对应 PowerShell 写法：

```powershell
.\Setup-AnsysAuto.ps1 -License "1055@localhost" -SmokeTest
```

不传 `-License` 时，脚本会沿用系统已有的 `ANSYSLMD_LICENSE_FILE`（环境变量）。

## 常用参数

| 参数 | 说明 |
|---|---|
| `-License "<值>"` | 写入用户级 `ANSYSLMD_LICENSE_FILE`。支持 `port@host`（如 `1055@localhost`）或许可证文件路径 |
| `-Versions 241,271` | 只配置指定版本；也支持 `2024R1,2027R1` 写法。默认配置探测到的全部版本 |
| `-WorkRoot "<路径>"` | 工作目录，默认 `%USERPROFILE%\ansys-auto`（应使用 ASCII 路径） |
| `-BasePython "<python.exe>"` | 指定用于创建 venv 的 Python（默认自动寻找 ANSYS 自带 CPython 或系统 Python 3.9+） |
| `-PipIndexUrl "<url>"` | pip 镜像源，例如 `https://pypi.tuna.tsinghua.edu.cn/simple` |
| `-SkipPython` | 不做 Python API 环境（只配置 Workbench / Fluent） |
| `-SkipPip` | 只创建 venv，不执行 pip 安装与校验（适合离线或自行管理包） |
| `-SkipWrappers` | 不生成包装脚本 |
| `-SmokeTest` | 配置完成后用默认版本跑一个最小 Workbench 批处理冒烟测试（会占用一次许可证，约 15–30 秒） |
| `-DryRun` | 只探测并打印结果，不做任何修改 |

## 脚本会自动做什么

1. **探测 ANSYS 安装**（来源依次合并去重）：
   - 环境变量 `AWP_ROOT###`
   - 注册表 `HKLM/HKCU\SOFTWARE\ANSYS, Inc.`
   - 卸载信息中带 ANSYS 的条目
   - 磁盘常见路径：`X:\ANSYS Inc`、`X:\Program Files\ANSYS Inc`、`X:\*ANSYS*\ANSYS Inc`
   - 校验目录为 `v###` 且包含 `fluent.exe` 或 `RunWB2.exe`
2. **设置用户级环境变量**：
   - 每个探测到的版本：`AWP_ROOT<版本代码>`（如 2027 R1 → `AWP_ROOT271`）
   - `ANSYSLMD_LICENSE_FILE`（传了 `-License` 时）
   - 同时写入当前进程，当前窗口立即生效；新开的终端也会自动生效
3. **创建工作目录**（默认 `%USERPROFILE%\ansys-auto`）：

```text
ansys-auto/
├── config.json              # 探测结果、路径、许可证、默认版本
├── AnsysAuto.Common.ps1     # 公共函数（版本解析、环境注入）
├── run_wb.ps1               # Workbench / Mechanical 批处理包装
├── run_fluent.ps1           # Fluent journal 包装
├── ansys-env.ps1            # dot-source 后为当前会话加载环境
├── python_api_check.py      # Python 包安装校验脚本
├── QuickStart.txt           # 速查
├── logs/                    # 配置报告、pip 日志、冒烟测试日志
├── examples/                # 示例/冒烟测试脚本
├── work/wb, work/fluent/    # ASCII 临时工作目录
└── venv/                    # Python 虚拟环境（安装 PyFluent / PyMAPDL / PyWorkbench）
```

4. **生成包装脚本**，不再写死安装路径或版本。
5. **配置 Python API**：
   - 自动寻找 Python：优先 ANSYS 自带 CPython，其次系统 `py -3` / 已安装 Python 3.9+（自动排除 WindowsApps 占位符）
   - 创建 `venv`
   - `pip install ansys-fluent-core ansys-mapdl-core ansys-workbench-core`
   - 在 venv 中 import 三个包并打印版本；结果写入报告
   - pip 失败不会影响 Workbench / Fluent 包装脚本的使用；可稍后重跑或加 `-PipIndexUrl`
6. **可选冒烟测试**（`-SmokeTest`）：调用生成的 `run_wb.ps1` 跑一个只写 `ok` 文件的 Workbench Python 脚本，验证批处理链路和许可证可用。

## 配置后的日常用法

先打开一个新的 PowerShell 窗口；或在当前窗口执行：

```powershell
. "$HOME\ansys-auto\ansys-env.ps1"
```

`ansys-env.ps1` 会为当前会话设置所有版本的 `AWP_ROOT###`、`ANSYSLMD_LICENSE_FILE`、`ANSYS_AUTO_PYTHON`。

### 1. Workbench / Mechanical 批处理

```powershell
# 用默认版本（探测到的最高版本；也可在 config.json 中改 defaultVersion）
$env:USERPROFILE\ansys-auto\run_wb.ps1 -Script .\job.py

# 带工程、指定版本和日志
$env:USERPROFILE\ansys-auto\run_wb.ps1 -Script .\job.py -Project .\model.wbpj -Version 2024R1 -LogFile .\job.log
```

等价命令形式：`RunWB2.exe -B [-F 工程] -R 脚本`。
`-Version` 支持 `271`、`v271`、`27.1`、`2027R1`、`2027 R1`、`2024R2` 等。也可用环境变量 `ANSYS_AUTO_VERSION` 指定默认版本。

### 2. Fluent journal

```powershell
# 无头批处理（默认：3ddp -t1 -gu -driver null -i journal）
$env:USERPROFILE\ansys-auto\run_fluent.ps1 -Journal .\job.jou

# 2D、多线程、指定版本
$env:USERPROFILE\ansys-auto\run_fluent.ps1 -Journal .\job.jou -Dimension 2ddp -Threads 4 -Version 2024R1

# 交互 GUI（不等待退出，返回 PID）
$env:USERPROFILE\ansys-auto\run_fluent.ps1 -Journal .\job.jou -Mode gui

# 追加原生 Fluent 参数
$env:USERPROFILE\ansys-auto\run_fluent.ps1 -Journal .\job.jou -ExtraArgs '-p','4','-ssh'
```

说明：GUI journal 不要在 journal 末尾写 `/exit`，否则窗口一闪而过；无头批处理会在 journal 结束后退出。

### 3. Python API

```powershell
$py = "$env:USERPROFILE\ansys-auto\venv\Scripts\python.exe"

& $py "$env:USERPROFILE\ansys-auto\python_api_check.py"   # 校验安装
& $py .\my_pyfluent_script.py
```

- **PyFluent**（`ansys-fluent-core`，`import ansys.fluent.core`）：官方主要支持较新的 Fluent 版本；**2020–2021 等老版本可能无法通过 Python API 启动**，2022 R2 及以上更可靠。脚本仍会安装最新包，但能否连接取决于实际版本/许可证。
- **PyMAPDL**（`ansys-mapdl-core`）：仅对安装并配置了 Mechanical APDL 组件的版本有效；**`import ansys.mapdl.core` 成功只代表 Python 包装好了，不代表本机装了 MAPDL**（没有 `ansys\bin\winx64` 目录时不能求解）。启动时通常需要设置 `AWP_ROOT###`（包装/环境脚本已处理）。
- **PyWorkbench**（`ansys-workbench-core`）：需要较新的 Workbench 版本，老的 2020–2022 版本可能不兼容。
- 推荐 Python 3.10+；ANSYS 2025+ 自带 CPython 3.11/3.12/3.13 一般可直接使用。较老 ANSYS 自带的 CPython 可能是 3.7/3.8，最新版 PyFluent 可能无法安装，此时请安装系统 Python 3.10+ 后用 `-BasePython` 指定。

## 版本代码对照

| 版本 | 目录/变量代码 | AWP_ROOT 变量 |
|---|---|---|
| 2020 R1 / R2 | v201 / v202 | `AWP_ROOT201` / `AWP_ROOT202` |
| 2021 R1 / R2 | v211 / v212 | `AWP_ROOT211` / `AWP_ROOT212` |
| 2022 R1 / R2 | v221 / v222 | `AWP_ROOT221` / `AWP_ROOT222` |
| 2023 R1 / R2 | v231 / v232 | `AWP_ROOT231` / `AWP_ROOT232` |
| 2024 R1 / R2 | v241 / v242 | `AWP_ROOT241` / `AWP_ROOT242` |
| 2025 R1 / R2 | v251 / v252 | `AWP_ROOT251` / `AWP_ROOT252` |
| 2026 R1 / R2 | v261 / v262 | `AWP_ROOT261` / `AWP_ROOT262` |
| 2027 R1 | v271 | `AWP_ROOT271` |

同一台电脑装多个版本（如 v241 和 v271）会同时配置，互不覆盖；包装脚本按 `-Version` 选择。

## 已知限制与注意事项

- **不会安装 ANSYS 本身**：目标电脑必须已经装好对应版本；脚本只配置自动化环境。
- **许可证无法凭空生成**：脚本只负责把 `-License` 写入 `ANSYSLMD_LICENSE_FILE`，不会修改 License Server 或安装许可文件。`-License` 没传且系统没有 `ANSYSLMD_LICENSE_FILE` 时会告警但仍继续配置其它部分。
- **环境变量是用户级的**，不需要管理员权限；不会修改系统 PATH，也不会覆盖系统级设置（如果存在同名系统变量，新建终端通常以系统级优先，若多版本冲突请检查系统级 `AWP_ROOT###`）。
- **默认版本 = 探测到的最高版本**；如想固定默认版本，可修改 `config.json` 里的 `defaultVersion`，或临时设置 `$env:ANSYS_AUTO_VERSION = '241'`，或每次传 `-Version`。
- **中文路径**：脚本会警告但不阻止；自动化 journal、临时文件建议放在 `ansys-auto\work\*` 这类 ASCII 目录。
- **网络**：pip 安装需要能访问 PyPI（或 `-PipIndexUrl` 镜像）；离线环境请用 `-SkipPip`/`-SkipPython`，或在有网机器准备好 venv 后整体拷走（注意 venv 绑定本机路径，推荐使用 `pip download`/离线 wheel）。
- **注册表/磁盘探测**：一般 20 秒左右；如果安装在非标准盘符/目录且未被环境变量或注册表记录，可能探测不到，可先手动设置 `AWP_ROOT###` 再运行，或把安装路径写成 `v###` 结构（如默认安装示例 `C:\Program Files\ANSYS Inc\v271`）。
- **PowerShell 执行策略**：直接运行 `.ps1` 若被阻止，用 `Setup-AnsysAuto.bat`（内部已加 `-ExecutionPolicy Bypass`）或 `powershell -ExecutionPolicy Bypass -File ...`。
- **`-SmokeTest`** 会真正启动一次 Workbench 批处理并占用许可证；许可证服务不可用时该项会标为未通过，但不影响其它配置。
- **ANSYS 版本差异**：RunWB2 / Fluent 参数在 2020–2027 间可能有细节差异；本脚本只封装通用的 `-B -F -R` 与 Fluent journal 启动方式，具体命令仍以目标版本帮助/日志为准。

## 许可证配置与组件判定（其他电脑常见反馈）

在别的电脑上跑完部署后，报告里最常出现下面两条“尚未验证”，它们通常**不是脚本失败**：

### 1. “许可证未配置 / 未执行冒烟测试”

脚本无法生成或推断许可证，只能把已知地址写入 `ANSYSLMD_LICENSE_FILE`。`-SmokeTest` 只有在许可证可用时才会通过。

**找许可证地址：**

```powershell
# 在能正常打开 ANSYS 的电脑上查 Machine / User / Process 级环境变量
[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','Machine')
[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','User')
$env:ANSYSLMD_LICENSE_FILE
```

- 常见取值：`1055@许可证服务器主机名或IP`、`1055@localhost`（仅当许可证管理器装在本机并运行）、或 `.lic` 许可证文件路径。
- **不要把某台机器的 `1055@localhost` 直接套到别的电脑**，除非那台机器的本机也运行了许可证管理器；同时确保到许可证服务器的 1055 端口可达（同局域网/VPN、防火墙放行）。
- 如果那台电脑本来就没有任何许可证，则 ANSYS 无法启动，这不是脚本能解决的；部署出的 venv/包装脚本仍可用，但运行 Workbench/Fluent 求解前必须先解决授权。

**拿到地址后重新配置并验证：**

```powershell
.\Setup-AnsysAuto.bat -License "1055@许可证服务器地址" -SmokeTest
```

或临时验证（不写入用户级环境变量）：

```powershell
$env:ANSYSLMD_LICENSE_FILE = '1055@许可证服务器地址'
& "$HOME\ansys-auto\run_wb.ps1" -Script "$HOME\ansys-auto\examples\wb_smoke_271.py" `
  -LogFile "$HOME\ansys-auto\logs\wb_smoke_271.log" -Version 271
```

成功标准：`[run_wb] ExitCode=0`，且生成 `logs\wb_smoke_<code>.txt`（内容为 `ok`）。失败时看 `logs\wb_smoke_<code>.log` 和脚本旁的 `.log`。

### 2. “MAPDL 未安装 / PyMAPDL 不能用于本机求解”

- `ansys-mapdl-core` 只是 Python 客户端包；**`import OK` ≠ 本机安装了 MAPDL**。
- 脚本探测报告里的 `mapdlDir` 为空，说明安装目录下没有 `ansys\bin\winx64`；脚本不会安装 ANSYS 组件。
- 如果只用 **Fluent / Workbench**：直接忽略这条，不影响 `run_wb.ps1`、`run_fluent.ps1`、PyFluent、PyWorkbench。
- 确实需要 MAPDL：在 ANSYS 安装器里补装 **Mechanical APDL** 组件（并确认许可证包含 MAPDL 授权），再重新运行部署脚本确认 `mapdlDir` 被识别。

## 故障排查

| 现象 | 处理 |
|---|---|
| 提示“未找到可用的 ANSYS 安装” | 确认已安装且目录形如 `...\ANSYS Inc\v241`，包含 `fluent\ntbin\win64\fluent.exe` 或 `Framework\bin\Win64\RunWB2.exe`；也可先 `-DryRun` 看探测结果 |
| 配置完成但新终端环境变量没生效 | 新开一个终端；或执行 `. $env:USERPROFILE\ansys-auto\ansys-env.ps1` |
| 报告显示“许可证未配置 / 跳过冒烟测试” | 按上方“许可证配置与组件判定”查到地址后，用 `-License "地址" -SmokeTest` 重跑或做临时验证 |
| 报告显示“MAPDL 未安装”但 PyMAPDL 能 import | 正常现象；只用 Fluent/Workbench 可忽略，需要 MAPDL 时补装 Mechanical APDL 组件 |
| Workbench 冒烟/批处理失败 | 查看 `%USERPROFILE%\ansys-auto\logs\wb_smoke_*.log` 和脚本旁的 `.log`；常见是许可证服务未启动或端口不对 |
| pip 安装失败 | 看 `logs\pip-install.log`；用 `-PipIndexUrl` 换镜像源；或安装 Python 3.10+ 后 `-BasePython "C:\...\python.exe"` 重跑 |
| 想重新配置 | 直接再次运行 `Setup-AnsysAuto.bat`；脚本会复用已存在的 venv 并更新配置 |

## 已验证

- 本机环境：Windows、PowerShell 5.1、ANSYS 2027 R1（v271，安装位置因机器而异）
- 已实际验证：自动探测、`AWP_ROOT271` 设置、包装脚本生成、Workbench 批处理冒烟测试通过、ANSYS 自带 CPython 3.13 创建 venv、pip 安装 `ansys-fluent-core 0.45.1` / `ansys-mapdl-core 0.74.1` / `ansys-workbench-core 0.15.0` 并 import 通过。
- 2020–2026 版本未在本机实装，仅按通用路径/变量规则编写；如遇差异请查看探测结果和日志。

## AI 生成声明

本仓库的脚本、文档及配套 Skill（包括 `Setup-AnsysAuto.ps1`、`README.md` 与 `skills/ansys-fluent-modeling/` 下的内容）是在人工提出需求、提供环境信息并参与测试反馈的过程中，由 **AI 编程助手辅助生成**的，可能同时包含人工修改。

- 生成内容已尽力核对，并在 Windows + PowerShell 5.1 + ANSYS 2027 R1 环境中做过实际运行验证，但**不保证完全无误、完整或适用于所有环境**；使用前请自行审阅代码与文档，并在目标环境先做 `-DryRun` 或小范围测试。
- 2020–2026 版本的探测与命令按通用规则编写，未逐一实机验证；不同 ANSYS 版本的命令细节可能有差异。
- 脚本会修改当前用户级环境变量并调用 ANSYS / Python 等外部程序；请在了解其行为后使用，重要工作前备份现有配置。
- 因使用本仓库内容造成的任何直接或间接损失，作者不承担责任；ANSYS 软件与许可证等第三方授权由使用者自行负责。
- 发现错误或有改进建议，欢迎提交 Issue 或 Pull Request。

## 许可证

本项目采用 [MIT License](LICENSE) 开源，详见仓库根目录的 `LICENSE` 文件。

## 声明

- 本项目与 Ansys, Inc. 无关联；ANSYS、Fluent、Workbench 等名称是其各自所有者的商标。
- 本仓库只包含自动化配置脚本与文档，**不包含、不分发** ANSYS 软件本体或任何许可证文件；使用者需自行拥有合法的 ANSYS 安装与授权。
- `skills/ansys-fluent-modeling/` 中的项目索引与示例针对具体的热工综合实验项目编写，路径/组别/数据仅作参考，复用到其他项目时请按实际环境调整。
