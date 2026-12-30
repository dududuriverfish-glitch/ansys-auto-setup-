# ANSYS 自动化接口部署参考（ANSYS_AutoSetup）

部署包位置：本仓库根目录（`ANSYS_AutoSetup\`）

| 文件 | 说明 |
|---|---|
| `Setup-AnsysAuto.ps1` | 主脚本，约 1000 行，UTF-8 with BOM（PowerShell 5.1 必需） |
| `Setup-AnsysAuto.bat` | 双击启动器，调用 `powershell -NoProfile -ExecutionPolicy Bypass -File ...`，结束暂停 |
| `README.md` | 面向用户的说明（参数、步骤、限制、排错） |

## 1. 设计目标与范围

- 目标：把一台已安装 ANSYS 2027 R1 的 Windows 电脑自动配置成可脚本/命令行自动化状态，覆盖 **Workbench 批处理、Fluent journal、Python API（PyFluent / PyMAPDL / PyWorkbench）**。
- 支持版本口径：**仅 ANSYS 2027 R1（v271）**；2020–2026 等其它版本暂不支持、未验证。检测到其它版本会忽略并提示。
- 需要 Windows 10/11，自带 PowerShell 3.0+（5.1 实测）。无需管理员权限：只写用户级环境变量（`[Environment]::SetEnvironmentVariable(..., 'User')`）并同步当前进程。
- 不安装 ANSYS 本体、不生成/修改许可证服务器；`-License` 只是设置 `ANSYSLMD_LICENSE_FILE`。

## 2. 命令与参数

```powershell
# 只探测，不做修改（先看能否找到 ANSYS）
powershell -NoProfile -ExecutionPolicy Bypass -File .\Setup-AnsysAuto.ps1 -DryRun

# 完整配置 + 写许可证 + Workbench 冒烟测试
.\Setup-AnsysAuto.bat -License "1055@localhost" -SmokeTest
# 或
.\Setup-AnsysAuto.ps1 -License "1055@localhost" -SmokeTest

# 显式指定 2027 R1，并使用国内 pip 镜像
.\Setup-AnsysAuto.ps1 -Versions 2027R1 -PipIndexUrl "https://pypi.tuna.tsinghua.edu.cn/simple"

# 离线/不装 Python API
.\Setup-AnsysAuto.ps1 -SkipPython
.\Setup-AnsysAuto.ps1 -SkipPip
```

| 参数 | 默认 | 说明 |
|---|---|---|
| `-License <值>` | 空 | 写入用户级 `ANSYSLMD_LICENSE_FILE`（`port@host` 或许可证文件路径）；不传则沿用已有 Process/User/Machine 环境变量；都没有时告警但继续 |
| `-Versions <列表>` | 探测到的 2027 R1 | 可选；当前仅支持 `271`（`-Versions 271` / `"2027R1"`）；传入其它版本会报错；按 `,` 或 `;` 分割 |
| `-WorkRoot <路径>` | `%USERPROFILE%\ansys-auto` | 工作目录，建议纯 ASCII；非 ASCII 会警告但继续 |
| `-BasePython <python.exe>` | 自动寻找 | 指定建 venv 的 Python（必须真实 exe 路径） |
| `-PipIndexUrl <url>` | 空（PyPI） | pip `-i` 镜像 |
| `-SkipPython` | 关 | 完全跳过 venv/pip |
| `-SkipPip` | 关 | 建 venv（若不存在）但不 pip 安装/校验 |
| `-SkipWrappers` | 关 | 不写包装脚本（仍写 config、QuickStart、python_api_check.py） |
| `-SmokeTest` | 关 | 配置完后用默认版本跑一次最小 Workbench 批处理（占一次许可证，约 15–30 s） |
| `-DryRun` | 关 | 只打印探测结果，不建目录、不写 env、不写文件 |

退出码：0 成功（pip 失败仅为 WARN，不改变退出码；但 `-SmokeTest` 失败也记 WARN 不使退出码非 0）；1 表示失败（未找到受支持的 ANSYS 2027 R1、版本过滤为空、脚本异常）。**注意看报告里的 WARN 行。**

## 3. 探测逻辑（按顺序合并、按 code 去重）

1. 环境变量 `AWP_ROOT###`（`AWP_ROOT` + 3 位数字）。
2. 注册表 `HKLM/HKCU\SOFTWARE\ANSYS, Inc.` 及 `WOW6432Node` 下所有字符串值，用正则提取 `X:\...\v###` 路径（最多扫 2000 个子键）。
3. 卸载表 `HKLM/HKCU\...\Uninstall\*` 中 DisplayName/Publisher/PSChildName 含 `ANSYS` 的条目，从 InstallLocation/UninstallString/DisplayIcon/InstallSource 提取 `v###` 路径。
4. 固定磁盘（`Get-PSDrive -PSProvider FileSystem` 的 `X:\`）扫描：
   - `X:\ANSYS Inc`、`X:\Program Files\ANSYS Inc`、`X:\Program Files (x86)\ANSYS Inc`
   - 盘符根下名称含 `ANSYS` 的目录（如 `X:\ANSYS2027`、`C:\Program Files\ANSYS Inc`）本身及其下 `ANSYS Inc`
   - 在这些目录下寻找 `v###` 子目录
5. 校验候选：目录叶子必须匹配 `^v(\d{3})$`，并且至少存在以下之一：
   - `fluent\ntbin\win64\fluent.exe`
   - `Framework\bin\Win64\RunWB2.exe`
   另查：
   - CPython：`commonfiles\CPython` 或 `CommonFiles\CPython` 下递归找 `python.exe`，排除 `Scripts\Lib\venv\site-packages` 路径，取路径最短（目录层级最少）的一个
   - MAPDL 目录：`ansys\bin\winx64` 是否存在（仅记录 `mapdlDir`，不验证 exe）
6. 同一 code 多个候选：按评分保留更高者（有 fluent +2、有 RunWB2 +2、有 cpython +1），同分保留先出现的（环境变量优先）。

版本代码 → 显示名规则：`20` + code 前两位为年，最后一位 1/2 为 R1/R2（例如 `271`→`2027 R1`）。当前只保留 `271`；检测到的其它版本会打印 WARN 并忽略，未找到 `v271` 时脚本报错退出。

探测一般约 20 秒（注册表递归 + 多盘扫描是主要耗时）。

## 4. 生成的工作目录

默认 `%USERPROFILE%\ansys-auto\`：

| 路径 | 内容 |
|---|---|
| `config.json` | `schema/generator/generatedAt/host/workRoot/license/defaultVersion/versions[]/wrappers/pythonApi/notes`。`versions[]`：`code,label,awpRootVar,root,fluent,runwb2,cpython,mapdlDir,source`。JSON 为 UTF-8 无 BOM |
| `AnsysAuto.Common.ps1` | `Get-AnsysAutoConfig`、`ConvertTo-AnsysVersionCode`、`Resolve-AnsysVersion`；Resolve 会把选中版本 `AWP_ROOT###`、`ANSYSLMD_LICENSE_FILE`、`ANSYS_AUTO_PYTHON` 注入**当前进程** |
| `run_wb.ps1` | 包装 `RunWB2.exe -B [-F 工程] -R 脚本 > 日志 2>&1`，默认日志 = 脚本同名 `.log`；退出码 = RunWB2 退出码 |
| `run_fluent.ps1` | 包装 `fluent.exe <Dim> -t<N> [-gu -driver null] -i <journal> > 日志 2>&1`；`-Mode gui` 用 Start-Process 返回 PID；`-ExtraArgs` 追加原生参数 |
| `ansys-env.ps1` | dot-source 后把 `AWP_ROOT271`、license、venvPython 注入当前会话 |
| `python_api_check.py` | 在 venv 里逐包 `importlib.metadata.version` + `importlib.import_module`，退出码 0=全部通过、2=有缺失/导入失败 |
| `QuickStart.txt` | 速查 |
| `logs\` | `setup-report-<时间>.log`、`venv-create.log`、`pip-install.log`、`wb_smoke_<code>.log/.txt` |
| `work\wb\`、`work\fluent\` | ASCII 临时工作目录 |
| `examples\` | 冒烟测试 `wb_smoke_<code>.py`（`SetScriptVersion` + 写 `ok` 文件） |
| `venv\` | Python 虚拟环境（若执行了 Python 配置） |

`config.json` 的 `defaultVersion` 固定为 `271`（当前唯一支持的版本）。包装脚本里 `-Version` 省略时的优先级：`-Version` 参数 > `$env:ANSYS_AUTO_VERSION` > `config.defaultVersion`。

## 5. 包装脚本的版本解析

`ConvertTo-AnsysVersionCode` 解析规则（不区分大小写、忽略空白），但当前只配置/支持 code `271`：

| 输入 | 结果 code |
|---|---|
| `271` / `v271` | 271 |
| `27.1` / `27-1` / `27_1` / `27r1` | 271 |
| `2027R1` / `2027 R1` / `2027r1` | 271 |
| 其他版本（如 `2024R2`、`20.1`） | 解析后因非 271 被拒绝 |
| 无法识别 | 抛错并提示可用写法 |

`ansys-env.ps1` 与 `Resolve-AnsysVersion` 都会设置 `ANSYS_AUTO_PYTHON`（指向 `pythonApi.venvPython`），便于脚本定位 Python API 解释器。

## 6. Python API 配置细节

- 候选 Python：
  1. `-BasePython` 指定值（无效则 WARN，回退自动寻找）
  2. 各选中版本的 `cpython`（ANSYS 自带 CPython）
  3. `py -3 -c "import sys; print(sys.executable)"` 得到的解释器
  4. `%LOCALAPPDATA%\Programs\Python\Python3*\python.exe`、`%ProgramFiles%\Python3*\python.exe`、`%ProgramFiles(x86)%\Python3*\python.exe`、`C:\Python3*\python.exe`
  5. PATH 中 `python.exe`（排除 `WindowsApps` 占位符）
- 过滤：必须能运行且版本为 3.9+（major=3, minor≥9）；排序优先 minor≥10，再按 minor/version 降序。
- 若 venv 已存在且 `Scripts\python.exe` 可运行，则直接复用（`basePython` 记为 `已有 venv (Python x.y.z)`）；若损坏则删除重建。
- 逐个候选尝试 `python -m venv <workroot>\venv`，失败会清理 venv 目录再试下一个，日志 `logs\venv-create.log`。
- pip：`venv\Scripts\python.exe -m pip install --disable-pip-version-check --no-input [-i <url>] ansys-fluent-core ansys-mapdl-core ansys-workbench-core`，输出全量写入 `logs\pip-install.log`；失败显示最后 15 行并 WARN。
- 安装完后用 venv 运行 `python_api_check.py`，打印各包版本与 `import OK/FAILED`；全部通过 `pythonApi.verified=true`。

**兼容性提醒**：
- 当前仅验证 ANSYS 2027 R1（v271）；其它 ANSYS 版本不支持、未验证，也不承诺兼容。
- 部署脚本不锁定 `ansys-fluent-core` / `ansys-mapdl-core` / `ansys-workbench-core` 版本，`pip install` 会安装当前 Python 下最新可用版本；`python_api_check.py` 只做 import 校验，不代表能与 Fluent/Workbench 建立连接。首次使用请实际启动一次会话验证。
- PyMAPDL 仅对安装了 Mechanical APDL 组件的环境有效。
- 离线：`-SkipPip`/`-SkipPython`；或自行准备 wheel；venv 绑定本机路径，拷贝 venv 不可靠。

## 7. 实测记录（2027 R1，Windows 10/11，PowerShell 5.1）

- 探测：`<ANSYS_ROOT>\v271`（示例路径，实际安装位置因机器而异），来源 `env AWP_ROOT271`；Fluent/RunWB2/CPython 3.13.15/mapdlDir 均找到。
- `AWP_ROOT271` 用户级写入成功；沿用进程已有许可证 `1055@localhost`。
- `-SmokeTest`：`RunWB2.exe -B -R examples\wb_smoke_271.py` 退出码 0，约 15.3 s，输出文件生成。
- ANSYS CPython 3.13.15 成功创建 venv；pip 安装（默认 PyPI，约 3 分 17 秒）并 import 通过：
  - `ansys-fluent-core 0.45.1`
  - `ansys-mapdl-core 0.74.1`
  - `ansys-workbench-core 0.15.0`
- 版本解析、包装脚本错误路径（脚本/journal 不存在、未配置版本）均返回合理错误并退出 1。
- 当前仅支持 ANSYS 2027 R1（v271）；2020–2026 等其它版本未验证、不支持。

## 8. 跨电脑部署检查清单与排错

1. 复制整个 `ANSYS_AutoSetup` 文件夹到目标机（不需要目标机有 OpenCode/本 skill）。
2. 先 `-DryRun` 确认探测到的版本、root、cpython。
3. 运行带 `-License`（按目标机实际）的完整命令；查看控制台和 `logs\setup-report-*.log` 的 WARN。
4. 开新 PowerShell 窗口验证：
   ```powershell
   $env:AWP_ROOT271; $env:ANSYSLMD_LICENSE_FILE
   . "$HOME\ansys-auto\ansys-env.ps1"
   & "$HOME\ansys-auto\run_wb.ps1" -Script "$HOME\ansys-auto\examples\wb_smoke_271.py" -LogFile "$HOME\ansys-auto\logs\wb_smoke_271.log" -Version 271
   # 或在部署时加 -SmokeTest 由 Setup-AnsysAuto.ps1 自动跑冒烟测试
   ```
5. 需要 Python API 时用 `venv\Scripts\python.exe python_api_check.py` 确认 `import OK`。

| 问题 | 处理 |
|---|---|
| “未找到可用的 ANSYS 安装”或“未找到受支持的 ANSYS 2027 R1 (v271)” | 当前仅支持 ANSYS 2027 R1（v271）；确认安装目录为 `...\v271` 且含 `fluent.exe` 或 `RunWB2.exe`；手动设置 `AWP_ROOT271` 再运行；非标准路径可把目录整理成 `...\ANSYS Inc\v271` |
| 检测到其它 ANSYS 版本/多个副本 | 正常：非 271 会被忽略并提示；`config.json` 查看 `source`；`-DryRun` 确认 v271；环境变量优先，清理错误 `AWP_ROOT271` |
| 新终端 `AWP_ROOT###` 不存在 | 检查是否被系统级同名变量覆盖（本脚本只写用户级）；直接用 `ansys-env.ps1` 注入当前会话 |
| 报告“许可证未配置 / 未执行冒烟测试” | 脚本不能生成许可证。按 §9 查找 `ANSYSLMD_LICENSE_FILE`，用 `-License "地址" -SmokeTest` 重跑或临时验证 |
| 报告“MAPDL 未安装”但 PyMAPDL `import OK` | 正常：Python 包 ≠ MAPDL 组件。只用 Fluent/Workbench 可忽略；需要 MAPDL 则补装 Mechanical APDL 组件 |
| 批处理/冒烟失败 | 看 `logs\wb_smoke_*.log`、脚本旁 `.log`；常见是许可证服务（地址不对/未启动/端口不可达）或工程被占用 |
| `-Version` 报未配置/不支持 | 当前仅支持 ANSYS 2027 R1（271）；确认 `v271` 已探测到，`-DryRun` 看探测结果；传入 `2024R1` 等其它版本会报不支持 |
| pip 失败 | 看 `logs\pip-install.log`；网络/镜像；`-BasePython` 换 Python 3.10+；或 `-SkipPip` |
| PowerShell 报解析错误/乱码 | 不要把 `.ps1` 另存为 ANSI/无 BOM；保留 UTF-8 BOM 或用 `.bat` 启动 |
| 运行中改了 config 但包装仍用旧版本 | 包装每次启动读取 `config.json`；确认改的是同一 `WorkRoot` |

## 9. 许可证查找与组件判定（外部机器常见反馈）

在其他电脑上跑完部署后，报告里最常见的两条“尚未验证”是“许可证未配置”和“MAPDL 未安装”。它们通常不是部署失败，而是那台机器的环境限制。

### 9.1 许可证未配置 / 未执行 Workbench 冒烟测试

脚本只把已知地址写入 `ANSYSLMD_LICENSE_FILE`，不会推测服务器地址，也不能生成授权。没有可用地址时跳过 `-SmokeTest`（避免无意义地启动 Workbench）是正常做法。拿到地址后必须重跑或临时验证。

**查找地址**（在能正常启动 ANSYS 的电脑上执行）：

```powershell
[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','Machine')
[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','User')
[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','Process')
$env:ANSYSLMD_LICENSE_FILE
```

- 常见格式：
  - `1055@许可证服务器主机名或IP`（最常见）
  - `1055@localhost`（仅当许可证管理器装在本机并正在运行；**不要盲目套到别的电脑**）
  - 许可证文件路径，例如 `C:\Program Files\ANSYS Inc\Shared Files\Licensing\license.lic`
- 目标机需能访问许可证服务器的 1055 端口（同一局域网/VPN、防火墙放行）；主机名解析不了时改用 IP。
- 若目标机没有任何许可证，则 ANSYS 本身无法启动；部署出的 venv 和包装脚本仍可用，但 Workbench/Fluent 求解前必须先解决授权。

**重新配置并验证：**

```powershell
.\Setup-AnsysAuto.bat -License "1055@许可证服务器地址" -SmokeTest
```

或临时验证（不写用户级环境变量）：

```powershell
$env:ANSYSLMD_LICENSE_FILE = '1055@许可证服务器地址'
& "$HOME\ansys-auto\run_wb.ps1" -Script "$HOME\ansys-auto\examples\wb_smoke_<code>.py" `
  -LogFile "$HOME\ansys-auto\logs\wb_smoke_<code>.log" -Version <code>
```

- `<code>` 当前固定为 `271`（ANSYS 2027 R1）。
- 成功标准：`[run_wb] ExitCode=0`，且 `logs\wb_smoke_<code>.txt` 生成、内容为 `ok`。
- 失败时查看 `logs\wb_smoke_<code>.log` 和脚本旁的 `.log`；常见是许可证地址错误、服务未启动、端口不可达或工程被占用。

### 9.2 MAPDL 未安装 / PyMAPDL 不能用于本机求解

- `ansys-mapdl-core` 只是 Python 客户端；**`import ansys.mapdl.core` 成功 ≠ 本机安装了 MAPDL**。
- 查看 `config.json` 的 `mapdlDir`：为空表示探测到的安装目录下没有 `ansys\bin\winx64`，脚本不会安装 ANSYS 组件。
- 只使用 **Fluent / Workbench**：直接忽略这条，不影响 `run_wb.ps1`、`run_fluent.ps1`、PyFluent、PyWorkbench；不必为 PyMAPDL 做额外验证。
- 确实需要 MAPDL：在 ANSYS 安装器中补装 **Mechanical APDL** 组件并确认许可证包含 MAPDL 授权，然后重新运行部署脚本确认 `mapdlDir` 被识别。

## 10. 手动兜底（不依赖脚本时）

```powershell
$env:ANSYSLMD_LICENSE_FILE = '1055@localhost'          # 换成目标机许可证
$env:AWP_ROOT271 = 'C:\Program Files\ANSYS Inc\v271'   # 按实际版本/安装路径修改
$fl = "$env:AWP_ROOT271\fluent\ntbin\win64\fluent.exe"
$wb = "$env:AWP_ROOT271\Framework\bin\Win64\RunWB2.exe"
$py = "$env:AWP_ROOT271\commonfiles\CPython\3_13\winx64\Release\python\python.exe"

# Workbench 批处理
& $wb -B -R "C:\...\job.py" *> "C:\...\job.log"
# Fluent 批处理（2D/3D 按模型）
& $fl 2ddp -gu -t4 -driver null -i "C:\...\job.jou" *> "C:\...\job.log"
```

在目标机上先 `Test-Path` 确认这三个 exe；旧机器的 CPython 版本目录名可能是 `3_7`/`3_8` 等，递归搜索 `commonfiles\CPython\*\winx64\Release\python\python.exe`。
