---
name: ANSYS Fluent 建模与自动化接管
description: 在热工综合实验项目中用 ANSYS Fluent/Workbench 做建模、网格、求解、后处理与自动化接管。包含 ANSYS 自动化接口一键部署（ANSYS_AutoSetup）、Fluent TUI 已验证命令、收敛验收与避坑清单、四个仿真实验/各组的当前状态索引。任务涉及 ANSYS、Fluent、Workbench、DesignModeler、Mechanical、仿真一/二/三/四项、网格、case/data、云图、换热/压降分析或部署 ANSYS 自动化环境时使用。
---

# ANSYS Fluent 建模与自动化接管

本 skill 是热工综合实验项目的操作入口。目标：让新的 Agent 在几分钟内判断当前环境、部署或复用自动化接口、找到正确的既有脚本/算例，并按已验证流程建模、求解、验收、后处理与交付。

> 基准环境：ANSYS 2027 R1（默认安装形如 `C:\Program Files\ANSYS Inc\v271`，按实际安装路径调整），Windows + PowerShell 5.1。  
> 已有成果覆盖 ANSYS 2020 R1–2027 R1（v201–v271）的通用部署脚本；实际手工验证主要在 2027 R1。  
> 路径占位符：`<project-root>` = 原热工实验项目资料根目录（手册、四个仿真目录等，本仓库不包含这些资料的副本）；`%USERPROFILE%` / `$HOME` = 当前用户目录；`C:\Program Files\ANSYS Inc\v271` = 默认安装路径示例。

## 0. 三条铁律（先记住）

1. **先确认实验/组别/工况/尺寸/单位**，再动 ANSYS。不同组参数不同；指导书照片是要求，不是完成证明。
2. **不覆盖唯一原件**：自动化目录用纯 ASCII 路径；先复制再算；Fluent 批处理保存永远写**新文件名**（覆盖已存在文件会静默失败）。
3. **残差 `solution is converged` ≠ 物理收敛**：必须核对质量/能量守恒和报告量；不满足就用 Scheme 单步循环补迭代（见 §3.4）。

---

## 1. 接手第一时间读什么

按顺序读（均在项目根目录 `<project-root>\` 下）：

1. `ANSYS_使用方法与项目交接总手册.md` —— 总环境、项目索引、Fluent TUI、Workbench 要点、易错状态纠正。
2. `四项仿真实验背景要求与ANSYS工作思路.md` —— 四项实验的指导书参数、公式、单位换算、待确认事项。
3. 对应实验的接管手册：
   - 仿真一：`仿真一\第九组分析结果\第九组数据分析报告.md`、`WorkbenchProject\Workbench工程说明.md`
   - 仿真二：`仿真二\仿真二_ANSYS操作总结与Agent接管手册.md`
   - 仿真三：`仿真三\ANSYS操作总结与Agent接管手册_仿真三.md`
   - 仿真四：`仿真四\ANSYS流程与避坑总结_.md`（**注意：`仿真三\ANSYS流程与避坑总结_.md` 实际内容也是仿真四，不是仿真三**）
4. 对应交付目录的 `README_*.md` / `结果说明_*.md` / `*分析*.md`。
5. 最后核对磁盘上的真实文件与日志时间戳；不要相信文档里的旧 PID、旧“正在打开/待完成”状态。

如果用户没有明确说组别/工况，**先问**，不要默认沿用旧目录参数。

---

## 2. 自动化接口部署（ANSYS_AutoSetup）

部署脚本已写好并测试过：`<project-root>\ANSYS_AutoSetup\`。

| 文件 | 用途 |
|---|---|
| `Setup-AnsysAuto.ps1` | 主配置脚本（探测、环境变量、包装脚本、Python API） |
| `Setup-AnsysAuto.bat` | 双击启动器（内部 `-ExecutionPolicy Bypass`，结束暂停） |
| `README.md` | 详细参数、限制与排错 |

适用范围：Windows 10/11、PowerShell 3.0+（5.1 即可）、ANSYS 2020 R1–2027 R1（v201–v271，同一台机器多版本可并存）；只写**用户级**环境变量，无需管理员权限。

### 2.1 部署命令

```powershell
# 推荐：双击 Setup-AnsysAuto.bat；或：
powershell -NoProfile -ExecutionPolicy Bypass -File "<project-root>\ANSYS_AutoSetup\Setup-AnsysAuto.ps1" -License "1055@localhost" -SmokeTest
```

- 本机/实验室常用许可证：`1055@localhost`。**换电脑时**许可证地址可能不同：传该机器的 `-License`，或不传而沿用已有的 `ANSYSLMD_LICENSE_FILE`。
- **本机已实际部署完成**（2026-12-29）：`%USERPROFILE%\ansys-auto\` 已存在，`AWP_ROOT271` 与 `ANSYSLMD_LICENSE_FILE=1055@localhost` 已写入用户级环境变量，`venv` 已安装并校验 `ansys-fluent-core 0.45.1 / ansys-mapdl-core 0.74.1 / ansys-workbench-core 0.15.0`，Workbench 冒烟测试通过。直接使用 §2.3 的命令即可；**其它电脑仍需重新运行部署脚本**。
- 只配部分版本：`-Versions 241,271` 或 `-Versions "2024R1","2027R1"`。
- 常用开关：`-DryRun`（只探测不改）、`-WorkRoot "<ASCII路径>"`（默认 `%USERPROFILE%\ansys-auto`）、`-SkipPython`、`-SkipPip`、`-SkipWrappers`、`-SmokeTest`（真正启动一次 Workbench 批处理，约 15–30 s，占一次许可证）、`-PipIndexUrl "<镜像>"`、`-BasePython "<python.exe>"`。

### 2.2 脚本自动完成什么

1. **探测 ANSYS**：环境变量 `AWP_ROOT###` → 注册表 `HKLM/HKCU\SOFTWARE\ANSYS, Inc.` → 卸载注册表 → 固定磁盘常见位置（`X:\ANSYS Inc`、`Program Files\ANSYS Inc`、`X:\*ANSYS*\ANSYS Inc`）；校验目录名为 `v###` 且含 `fluent.exe` 或 `RunWB2.exe`。约 20 秒。
2. **写用户级 + 当前进程环境变量**：每个版本一个 `AWP_ROOT<代码>`；传了 `-License` 时写 `ANSYSLMD_LICENSE_FILE`。
3. **创建工作目录**（默认 `%USERPROFILE%\ansys-auto\`）：

```text
ansys-auto/
├── config.json              # 版本、路径、许可证、默认版本、pythonApi
├── AnsysAuto.Common.ps1     # 版本解析 + 环境注入
├── run_wb.ps1               # Workbench/Mechanical 批处理包装
├── run_fluent.ps1           # Fluent journal 包装
├── ansys-env.ps1            # dot-source 为当前会话加载环境
├── python_api_check.py      # 校验 PyFluent/PyMAPDL/PyWorkbench
├── QuickStart.txt, logs/, work/{wb,fluent}/, examples/, venv/
```

4. **生成包装脚本**，不再写死安装路径（如 `C:\Program Files\ANSYS Inc\v271`）或版本。
5. **配置 Python API**：优先用 ANSYS 自带 CPython，其次系统 Python 3.9+（排除 WindowsApps 占位符）→ 建 `venv` → `pip install ansys-fluent-core ansys-mapdl-core ansys-workbench-core` → import 校验并写报告。`-SkipPip` 只建 venv；pip 失败不影响 Workbench/Fluent 包装脚本。
6. **可选冒烟测试**（`-SmokeTest`）：用默认版本跑一个最小的 Workbench Python 批处理确认许可证与链路。

### 2.3 部署后怎么用

```powershell
# 加载环境到当前 PowerShell 会话（可选；新开终端已自动有用户级环境变量）
. "$HOME\ansys-auto\ansys-env.ps1"

# Workbench / Mechanical 批处理（默认版本 = config.json 中 defaultVersion）
& "$HOME\ansys-auto\run_wb.ps1" -Script "C:\path\job.py" [-Project "C:\path\model.wbpj"] [-Version 2024R1] [-LogFile "C:\path\job.log"]

# Fluent journal
& "$HOME\ansys-auto\run_fluent.ps1" -Journal "C:\path\job.jou" [-Mode batch|gui] [-Dimension 3ddp|2ddp|3d|2d] [-Threads 4] [-Version 2027R1] [-LogFile "C:\path\job.log"]

# Python API 解释器
& "$HOME\ansys-auto\venv\Scripts\python.exe" "C:\path\script.py"
```

- `-Version` 支持 `271`、`v271`、`27.1`、`2027R1`、`2027 R1`、`2024R2`、`20.1` 等写法；也可用 `$env:ANSYS_AUTO_VERSION='241'` 指定默认版本。
- `run_fluent.ps1` 的 `-Mode batch`（默认）实际调用 `fluent.exe <Dimension> -t<N> -gu -driver null -i <journal>` 并等待；`-Mode gui` 用 `Start-Process` 启动并立即返回 PID（GUI journal 末尾不要 `/exit`）。
- `config.json` 里可查每个版本的 `root/fluent/runwb2/cpython/mapdlDir`、`defaultVersion`（默认=探测到的最高版本）、`license`、`venvPython`。

### 2.4 版本代码与边界

| 版本 | 代码 / `AWP_ROOT` | 版本 | 代码 / `AWP_ROOT` |
|---|---|---|---|
| 2020 R1 / R2 | 201 / 202 | 2024 R1 / R2 | 241 / 242 |
| 2021 R1 / R2 | 211 / 212 | 2025 R1 / R2 | 251 / 252 |
| 2022 R1 / R2 | 221 / 222 | 2026 R1 / R2 | 261 / 262 |
| 2023 R1 / R2 | 231 / 232 | 2027 R1 | 271 |

- 脚本**不会安装 ANSYS**，也**无法生成许可证**；`-License` 只是设置 `ANSYSLMD_LICENSE_FILE`。
- 老版本 ANSYS（2020–2021）自带 CPython 可能是 3.7/3.8，最新 PyFluent/PyWorkbench 可能装不上或无法连接；此时用系统 Python 3.10+ 配合 `-BasePython`，并注意 PyFluent 主要支持较新的 Fluent、PyWorkbench 主要支持较新的 Workbench。PyMAPDL 仅对装了 MAPDL 的版本有效。
- 探测不到时：先 `-DryRun`；确认安装目录形如 `...\ANSYS Inc\v241`；也可手动建 `AWP_ROOT241` 后重跑。
- 本机旧包装 `%USERPROFILE%\ansys-wb-auto\run_wb.ps1` 仍写死 2027 路径；跨电脑优先用 `%USERPROFILE%\ansys-auto\` 下的新包装。
- **手工兜底（本机 2027 R1 实测值）**：

```powershell
$env:ANSYSLMD_LICENSE_FILE = '1055@localhost'
$ansysRoot = 'C:\Program Files\ANSYS Inc\v271'   # 按实际安装路径修改
$env:AWP_ROOT271 = $ansysRoot
$fl = "$ansysRoot\fluent\ntbin\win64\fluent.exe"
$wb = "$ansysRoot\Framework\bin\Win64\RunWB2.exe"
$py = "$ansysRoot\commonfiles\CPython\3_13\winx64\Release\python\python.exe"
```

本机 CPython 3.13 自带 numpy/scipy/matplotlib/PIL/gmsh 5.0.0，**没有 openpyxl/xlsxwriter**（Excel 用 PowerShell COM 或 WPS 生成，见 `references/fluent-tui.md`）。Mechanical 内嵌为 IronPython 2.7.4（**不支持 f-string**）。Fluent 日志通常为 **UTF-16**（Python 用 `raw.decode("utf-16")`）。PowerShell 5.1 含中文的 `.ps1` 必须存 **UTF-8 with BOM**。

### 2.5 许可证与组件判定（外部电脑常见反馈）

部署后报告出现“许可证未配置 / 未执行 Workbench 冒烟测试”或“MAPDL 未安装”时，按下面处理，**不要误判为部署失败**：

- **许可证未配置**：脚本只负责把地址写入 `ANSYSLMD_LICENSE_FILE`，不能生成或推断许可证；没有可用地址时不做 `-SmokeTest` 是正常做法。
  - 在能正常打开 ANSYS 的电脑上查找：`[Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE','Machine')`、`'User'`，以及当前进程的 `$env:ANSYSLMD_LICENSE_FILE`。
  - 常见取值：`1055@许可证服务器主机名或IP`、`1055@localhost`（仅当许可证管理器装在本机并运行）、或 `.lic` 许可证文件路径。**不要把某台机器的 `1055@localhost` 直接套到别的电脑**；确认目标机到服务器 1055 端口可达（同局域网/VPN、防火墙）。
  - 拿到地址后重跑：`.\Setup-AnsysAuto.bat -License "1055@许可证服务器" -SmokeTest`。或仅临时验证：设 `$env:ANSYSLMD_LICENSE_FILE='1055@许可证服务器'` 后调用 `run_wb.ps1 -Script "$HOME\ansys-auto\examples\wb_smoke_<code>.py" -Version <code> -LogFile "$HOME\ansys-auto\logs\wb_smoke_<code>.log"`。
  - 成功标准：`[run_wb] ExitCode=0` 且 `logs\wb_smoke_<code>.txt` 生成（内容 `ok`）；失败查看 `logs\wb_smoke_<code>.log` 和脚本旁 `.log`。
  - 目标机没有任何许可证时 ANSYS 本身无法启动，必须先解决授权；部署出的 venv/包装脚本仍然可用。
- **MAPDL 未安装**：`ansys-mapdl-core` 的 `import OK` 只说明 Python 客户端包可用，**不代表本机装了 MAPDL**。检查 `config.json` 的 `mapdlDir` 是否为空（无 `ansys\bin\winx64`）。
  - 只做 Fluent / Workbench：直接忽略此条，不影响 `run_wb.ps1`、`run_fluent.ps1`、PyFluent、PyWorkbench，不必为 PyMAPDL 额外验证。
  - 需要 MAPDL：在 ANSYS 安装器补装 **Mechanical APDL** 组件并确认许可证包含 MAPDL 授权，再重跑部署脚本确认 `mapdlDir` 被识别。

更细的部署/排错见 `references/automation-deployment.md`。

---

## 3. Fluent 建模、求解、后处理标准流程

### 3.1 开工与目录

1. 确认组别/结构编号/入口温度/热流密度/速度工况/是否复用已有算例；所有参数从指导书与用户确认，不混用组别。
2. 核对单位：`5 W/cm² = 50 000 W/m²`、`20 W/cm² = 200 000 W/m²`；体积热源是 `W/m³`，不是壁面 `W/m²`；温度报告多为 K（`°C = K − 273.15`）。
3. **自动化工作目录用纯 ASCII**（如 `%USERPROFILE%\ansys-auto\work\fluent\<case>\` 或既有的 `%USERPROFILE%\ansys-fluent-auto\<case>\`）；算完再复制到中文交付目录。保留原始 `.cas/.dat/.wbpj`，不要直接覆盖。
4. 新算例先建新目录或加后缀，不覆盖旧算例；写 journal/含中文脚本用 `write`/`edit` 工具或显式 UTF-8（`.ps1` 带 BOM），不要用 PS 5.1 默认 `Get-Content/Set-Content` 改中文文件。

### 3.2 网格路线（两条，均已验证）

**路线 A（推荐）：Python 脚本直接生成 Fluent ASCII `.msh`**

- 2D gmsh 三角形网格 + 自写 Fluent ASCII 2D 转换器：模板
  - `<project-root>\仿真二\仿真二_第九组_二维速度云图\make_mesh_g9_2d.py`
  - 带出口延长段/光管：`...\出口温度随流速_工况二\make_mesh_ext.py`、`make_mesh_plain.py`
  - 关键坑：gmsh 5.0 的 `Curvature` 场没有 `CurvesList` 选项，用 `Distance` + `Threshold` 场；三角形节点 CCW，内部面 `c0/c1` 方向按文档；跑完检查 `MESH_DONE`。
- 3D 共形六面体解析网格：模板
  - `<project-root>\仿真三\第九组_结构9_基准工况\脚本与网格\make_fin_mesh_g9.py`
  - `<project-root>\仿真四\仿真四_第十组_结构与温度云图\日志与脚本\generate_mesh.py`
  - `.msh` 用 `(12 ...)` 定义 cell zone、`(45 ...)` 声明 fluid/solid 名称；内部界面 wall 两侧均有 cell 时 Fluent 读入会自动拆分并生成 `wall-N-shadow` 名称，**必须先读入确认实际 zone/shadow 名**再写边界设置。
- 用 ANSYS CPython 运行网格脚本（或部署后的 `venv` 里带 gmsh 的解释器，按实际环境确认）。

**路线 B：Workbench + DesignModeler/Mechanical（交付几何/网格/命名选择时）**

```powershell
& "$HOME\ansys-auto\run_wb.ps1" -Script "C:\path\build_dm_geometry.py" -LogFile "C:\path\build_wb.log"
```

- Workbench 脚本骨架：`SetScriptVersion(Version="27.1")`（随版本改，如 24.1）→ `Reset()`（**只在确定新建时用**）→ `GetTemplate(TemplateName="Fluid Flow")`（**不要带 `Solver="FLUENT"`**）或 `GetTemplate(TemplateName="Steady-State Thermal", Solver="ANSYS")` → `CreateSystem()` → `Save(FilePath=..., Overwrite=True)`（参数名是 `FilePath`）。
- DesignModeler 必须交互式打开再发 JScript：`geo.Edit(Interactive=True)` → `Start-Sleep 4` → `geo.SendCommand(Command=JS)` → `geo.Exit()`；纯批处理下 `ag.gui` 可能为 null。`agb.FormNewPartFromAllBodies()` 组成同一 Part 共享拓扑；日志出现 `GEOMETRY_DONE` 才算成功。`ag.fm.Body(i).Volume` 可能返回 -1，以 Mechanical 检查为准。
- Mechanical：`model.Edit(Interactive=False)` → `model.SendCommand(Language="Python", Command='execfile(r"...\script.py")')` → `model.Exit()` → `Save(...)`。FFF 模板用 `GetSystem(Name="FFF")` + `GetContainer("Mesh")`（不是 `"Model"`）；先 `Refresh()` Geometry/Mesh。改名前用 `body.GetGeoBody()` 获取几何实体；命名选择用 `SelectionManager.CreateSelectionInfo(...)` + `model.AddNamedSelection()`。`Solve(True)` 才是等待求解。
- **本机限制**：Mechanical 的 `mesh.InternalObject.WriteFluentInputFile(...)` 返回 `COMException E_FAIL`（无界面环境）。因此 Fluent 用的 `.msh` 是脚本按同一拓扑生成（节点数/单元数已核对与 Mechanical 一致），交付 README 必须如实说明；Workbench 工程只有几何/网格/命名选择，未赋材料/边界/求解，不能称“已求解”。
- `.wbpj` 必须与其 `*_files\` 目录同级同放。

### 3.3 Fluent 设置与求解（journal 模板）

批处理启动（一个 case 一个 Fluent 进程）：

```powershell
& $fl 3ddp -gu -t4 -driver null -i "C:\...\solve.jou" *> "C:\...\solve.log"
```

用部署包装脚本等价于：`& "$HOME\ansys-auto\run_fluent.ps1" -Journal "C:\...\solve.jou" -Dimension 3ddp -Threads 4`。

已验证的 journal 核心模式（按项目/版本调整区域名与数值）：

```scheme
(ti-menu-load-string "/file/read-case \"C:/.../case.msh\"")
(ti-menu-load-string "/mesh/check")
(ti-menu-load-string "/define/models/energy yes no no no no")
(ti-menu-load-string "/define/models/viscous/ke-realizable yes")     ; 圆柱挡板用 Realizable；标准 k-ε 曾发散
;; 层流：/define/models/viscous/laminar yes
(ti-menu-load-string "/define/materials/copy fluid water-liquid")
(ti-menu-load-string "/define/materials/change-create water-liquid water_g9 yes constant 998.2 yes constant 4182 yes constant 0.599 yes constant 0.001002 no no no")
(ti-menu-load-string "/define/boundary-conditions/set/fluid fluid () material yes water_g9 q")
(ti-menu-load-string "/define/boundary-conditions/zone-type inlet velocity-inlet")
(ti-menu-load-string "/define/boundary-conditions/zone-type outlet pressure-outlet")
(ti-menu-load-string "/define/boundary-conditions/set/velocity-inlet inlet () vmag no 0.2 quit")
(ti-menu-load-string "/define/boundary-conditions/set/velocity-inlet inlet () temperature no 293.15 quit")
(ti-menu-load-string "/define/boundary-conditions/set/pressure-outlet outlet () gauge-pressure no 0 quit")
(ti-menu-load-string "/define/boundary-conditions/set/wall heated_walls () thermal-bc yes heat-flux q")
(ti-menu-load-string "/define/boundary-conditions/set/wall heated_walls () heat-flux no 150000 q")
(ti-menu-load-string "/define/boundary-conditions/set/wall wall-10 () thermal-bc yes coupled q")
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () material yes aluminum q")
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () sources? yes q")
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () source-terms 1 yes 560000 q")
(ti-menu-load-string "/solve/initialize/hyb-initialization")
(ti-menu-load-string "/solve/iterate 100")
(ti-menu-load-string "/file/write-case-data \"C:/.../新文件名.cas.h5\"")   ; 新文件名！
(ti-menu-load-string "/exit yes")
```

- 固体材料/体积热源/耦合壁面示例见仿真三手册；微通道水/铝常物性设置见仿真四避坑文档。
- 不要在一个进程里连续多次 `read-case-data`（第二/三次可能静默不重读）；每档工况单独进程并检查日志 `Reading from ...dat.h5`。
- 不要用 `/report/fluxes/...`（语法/交互式问题）：质量流量用 `/report/surface-integrals/mass-flow-rate`，换热量用 `ṁcpΔT` 自算。

### 3.4 收敛验收（必须做）

1. 跑完初算后算守恒：
   - 流体/共轭传热：`Q_fluid = ṁ · cp · (T_out,mass-weighted − T_in)` 对 `Q_in = q·A`（或体积热源 `q'''·V`）；不平衡率 `|Q_in−Q_fluid|/Q_in×100%`，**>0.1% 就继续补迭代**。
   - 纯固体导热（仿真一）：热端/冷端面积加权热流绝对值比较，建议不平衡 ≤1%，并与串联热阻理论值核对。
   - 质量守恒：入口/出口 `mass-flow-rate` 相对偏差（一般应 <0.01%–0.1% 量级，按模型记录）。
2. 补迭代必须用 **Scheme 单步循环**（对已收敛解再 `/solve/iterate N` 可能只走 1 步就停）：

```scheme
(do ((i 0 (+ i 1))) ((= i 400)) (ti-menu-load-string "/solve/iterate 1"))
```

3. 补迭代后必须写**新 case 文件名**，再检查：日志有 `Writing to ...`、输出文件时间戳/大小变化、进出口质量流量都更新、报告量（Tout、Tw、Δp）已稳定；最后再用文件系统替换交付文件。
4. 残差只作辅助：如仿真四初始默认判据 `converged` 但能量不平衡约 8%；补 400 步后能量不平衡约 2×10⁻⁵ %。仿真二圆柱算例补 300 步后残差仍可能 ~1e-3 波动，但积分量稳定，需如实记录。

### 3.5 后处理与报告口径

- 温度显示/云图：`/define/units temperature C`。但 **`/file/export/ascii` 导出的温度仍是 K**，绘图/报告要 `−273.15`。
- 常用报告（实测可用）：

```scheme
/report/surface-integrals/mass-flow-rate inlet () no
/report/surface-integrals/mass-flow-rate outlet () no
/report/surface-integrals/area-weighted-avg inlet () pressure no
/report/surface-integrals/area-weighted-avg outlet () pressure no
/report/surface-integrals/mass-weighted-avg outlet () temperature no
/report/surface-integrals/area-weighted-avg heated_walls () temperature no
/report/surface-integrals/facet-max heated_walls () temperature no
/report/surface-integrals/integral heated_walls () heat-flux no
```

- **口径固定**：`T_out`（混合温度/第（6）项/能量校核）= **质量加权**出口静温；受热壁/基底/界面平均温度 = **面积加权**；`Δp` = 入口与出口（或指定截面如 x=0.7 m 线面）**面积加权静压**之差；最高温可用 `facet-max`（面节点最大）、`vertex-max` 或 `volume-integrals/max`，定义不同，必须注明。
- 线面/平面：`/surface/line-surface x700 0.7 0.0 0.7 0.0364`（2D 直线）；`/surface/plane-surface` 是**交互式多行**（名称 / `yz-plane` 或 `zx-plane` 或 `xy-plane` / 坐标 各占一行），不能拼一行。读入的 case 已含同名线面时不要重复创建（会中断 journal）。
- 云图对象：`/display/objects/create contour vel_g9 field velocity-magnitude surfaces-list () node-values? yes filled? yes coloring smooth q`；`surfaces-list ()` 留空由 Fluent 自动生成 zone surface（写 `(fluid)` 会报 `unbound variable fluid`）。对象名用小写无连字符。`node-values? no` + 默认 smooth 会触发交互提示，改用 `node-values? yes` 或按 `coloring banded q range-option auto-range-off minimum X maximum Y q q` 补完 `q`；自定义温度范围的单位跟随当前显示单位（°C 时写 °C 数值）。
- 相机顺序（避免只显示一条线）：`target` → `up-vector` → `position` → `projection orthographic` → `auto-scale`，再 `save-picture`。PNG 设置：`/display/set/picture/driver png`、`x-resolution 1600`、`y-resolution 1000`、`color-mode color`。
- 导出节点值（云图重绘推荐）：`/file/export/ascii "C:/.../out.csv" (interior) yes velocity-magnitude x-velocity y-velocity () no`（参数顺序：文件 面列表 yes 物理量… () no；温度导出后仍是 K）。Fluent 原生 PNG 在 `-driver null` 下留白大/覆盖可能失败；最终图常用 matplotlib 重绘（模板：仿真二 `plot_velocity_contour.py` / `plot_temperature_contour.py`；中文 `Microsoft YaHei`）。带对象结果另存为新的 `.cas.h5/.dat.h5`。
- Fluent `.xy` 文件可用 `/plot/file "<xy路径>"` 在 GUI 显示；参数曲线 CSV/XY/PNG 可用 ANSYS CPython（matplotlib）。
- GUI 展示：`Start-Process $fl -ArgumentList '2ddp','-t1','-i','<ASCII journal>'`（journal 末尾无 `/exit`）；等 30–40 s 让 `cx2710` 窗口出现，再确认标题含 case 名；**不要 SendKeys 操控 GUI**，关不掉就杀掉自己启动的 `cx2710` 重开；关闭/复制文件前确认没有进程占用。截图前若窗口焦点被抢，可请用户点任务栏或用 PrintWindow。
- Excel：ANSYS CPython 无 openpyxl/xlsxwriter；用 PowerShell Excel COM（模板：`仿真二\...\相关参数表_工况二\make_excel_g9.ps1`、`仿真四\...\make_excel_g10.ps1`）。`WrapText` 设在 Range 上、`Worksheets.Add(Missing, $afterSheet)` 追加、保存 `SaveAs($out, 51)`、结束 `Quit()`/释放 COM 并清理隐藏 `EXCEL.EXE`；WPS 打开会锁文件，先复制再打开。

### 3.6 交付与汇报

- ASCII 目录验证后再复制到中文交付目录；`.wbpj` 与 `_files\` 一起；`.cas.h5` 与 `.dat.h5` 成对；`README_*.md` + 关键数值表 + 口径/单位/位置/平均方式 + 局限性（未做网格无关性就写未做，不把 Workbench 几何/网格工程写成已求解）。
- 汇报前检查：PNG 色标/单位/数值与全收敛数据一致；CSV/XY/Excel 已同步；case 可重开含云图对象；输出文件时间戳新；日志含 `Writing to` 与完成标志。

---

## 4. 项目地图与当前状态（快速定位）

| 位置 | 内容/状态 | 关键参考 |
|---|---|---|
| `ANSYS_AutoSetup\` | 新增便携自动化部署脚本；本机已实际部署到 `%USERPROFILE%\ansys-auto\`（2027 R1，探测/env/包装/WB 冒烟/venv+pip 全通过）；换机先运行它 | `ANSYS_AutoSetup\README.md`、`references\automation-deployment.md` |
| `仿真一\第九组分析结果\` | 实验一第九组 Al–Fe–Cu 30–15–15 mm，二维纯固体稳态导热，80/100/120 °C 三工况已完成；Fluent 与 Workbench 几何网格分开；第一组 20–20–20 在 `<project-root>\..\第一组_铝铁铜_20-20-20\` | `第九组数据分析报告.md`、总手册 |
| `仿真二\仿真二_第九组_二维速度云图\` | 实验二第九组（结构3 圆柱挡流板 + 材质3 铝管）真二维 gmsh+Fluent 2D（Realizable k-ε）；速度/温度云图、出口温度-流速/热流曲线、参数表 Excel 已完成；纯流体、未建铝壁、未做网格无关性；有效工作目录 `%USERPROFILE%\ansys-fluent-auto\sim2_g9_2d\`；旧 `sim2_g9`、`sim2_g9_wb` **作废** | `仿真二\仿真二_ANSYS操作总结与Agent接管手册.md`、各子目录 README |
| `仿真三\第九组_结构9_基准工况\`、`第十组_结构10_基准工况\` | 实验三翅片散热器：第九组结构9 已完成 DM 真实建模、脚本共形六面体网格（238,896 单元）、Fluent 共轭传热基准 + 0.2/0.3/0.4/0.5 m/s 四档、云图与 h–V 曲线；第十组为只读参考（其参考脚本用 3 mm 基板+27 mm 翅，第九组按指导书用 2+30）；q 其他工况/其他结构未算；无网格无关性 | `仿真三\ANSYS操作总结与Agent接管手册_仿真三.md`、`结果说明_结构9_基准工况.md` |
| `仿真四\仿真四_第九组_结构与温度云图\` | 实验四第九组 = 结构9（0.87×0.58×14 mm），DM+Mechanical 扫掠六面体 32,000 Hex8；Fluent 0.08 m/s 共轭传热全收敛（补 400 步）、速度/温度云图与带对象 case 已完成；0.06/0.10 m/s 与参数表未做 | `README_第九组_说明.md`、`仿真四\ANSYS流程与避坑总结_.md` |
| `仿真四\仿真四_第十组_结构与温度云图\` | 实验四第十组 = 结构10（1.00×0.67×16 mm），三档 0.06/0.08/0.10 m/s 全收敛、云图、压降-流速/基底温度-流速图、Excel 参数表已完成；仅此组三档，其他组未算；无网格无关性 | `README_第十组_说明.md`、`ANSYS流程与避坑总结_第十组.md` |
| `肋片导入\` | 肋片导入样例（`leipian.x_t`、`leipian.wbpj` + `_files`），属导入/建模草稿，未见求解结果，使用前核实 | 目录本身 |
| 根目录 `fluent-*.trn`、`cleanup-fluent-*.bat` | Fluent 自动生成的 trace/清理脚本与运行日志，不是交付物；不要当结果依据，清理前确认 | — |

更细的状态、关键数值、既有工作目录与脚本清单见 `references/project-index.md`。

---

## 5. 高频避坑速查

| 现象 | 原因 | 正确做法 |
|---|---|---|
| 日志 `solution is converged` 但能量不平衡 ~8% | 默认残差判据提前停止 | Scheme 单步循环补 300–400 步；用 `ṁcpΔT` 与 `qA` 验收；<0.1% 才用 |
| 改边界后 `/solve/iterate 300` 只走 1 步 | 已满足残差判据，先停 | 用单步循环；检查迭代号、进出口质量流量是否都更新 |
| 写 case/data 或 PNG 返回成功但文件没变 | 批处理覆盖已有文件静默失败 | 永远写新文件名；确认日志 `Writing to` / 时间戳；再 `Move-Item -Force` |
| 同进程第二/三次 `read-case-data` 结果与第一档相同 | Fluent 批处理不真正重读 | 一档工况一个进程；检查日志 `Reading from ...dat.h5` |
| `/report/fluxes/heat-transfer` 报 `Please answer y[es] or n[o]` 并中断 | 交互式/语法不对 | 用 `surface-integrals/mass-flow-rate`；热量 `ṁcpΔT` 自算 |
| `/display/objects/create contour ... surfaces-list (fluid)` 报 unbound variable | `fluid` 不是 surface 名 | 写 `surfaces-list ()`，让 Fluent 自动建 zone surface |
| `/file/export/ascii` 报 `Please answer y[es] or n[o]` | 参数顺序错 | `"file" (interior) yes 量1 量2 () no` |
| 读入 case 续算报 `Surface ... already exists`，后续命令全没跑 | case 已含 `x700` 等线面 | 续算 journal 删掉重复创建行；写新文件名；检查结尾 `Writing to` |
| 平面云图只显示一条线 | 相机 `position` 先于 `target` 触发警告 | 顺序 `target→up-vector→position→orthographic→auto-scale` |
| journal 后半段报 `invalid command "objects"` | `node-values? no` 触发 smooth→banded 交互提示 | 用 `node-values? yes ... smooth q`，或按 banded 写法补完 `q` |
| 中文 .py 被 PS 改坏、matplotlib 缺字形 | PS 5.1 默认 ANSI 读写 UTF-8 | 用 `edit`/`write` 工具或 `[IO.File]::ReadAllText(..., UTF8)`；`.ps1` 存 UTF-8 BOM |
| Fluent 日志正则全不匹配 | 日志是 UTF-16 | `raw.decode("utf-16")` |
| Mechanical 导出 `.msh` 报 COM E_FAIL | 本机无界面环境限制 | 用 `generate_mesh.py` 等价脚本网格并在 README 声明 |
| DM `SendCommand` 后几何无效 | 没交互式打开 DesignModeler | `geo.Edit(Interactive=True)` + sleep 4 s |
| 改速度/重读后续算结果没变 / 覆盖失败 | 多种：静默不重读、覆盖失败、提前停 | 每档单独进程、新文件名、Scheme 补步、核对质量流量 |
| GUI 窗口标题一直空白或命令敲错窗口 | 启动慢 30–40 s；SendKeys 焦点被抢 | 等待并确认标题；禁止 SendKeys，杀自己启动的 `cx2710` 后用新 journal 重开 |

完整命令模板与更多坑位见 `references/fluent-tui.md`。

---

## 6. 新 Agent 接手 10 步清单

1. 读 §1 的文档；确认用户要哪个实验/组别/工况，或明确要新建什么模型。
2. 如本机尚未部署自动化环境：运行 `ANSYS_AutoSetup\Setup-AnsysAuto.ps1`（或 `.bat`），检查报告 `logs\setup-report-*.log` 与 `config.json`。
3. 加载 `%USERPROFILE%\ansys-auto\ansys-env.ps1`（或手动设置本机 env，见 §2.4），确认 `fluent.exe`/`RunWB2.exe`/CPython 存在。
4. 定位对应交付目录和既有 ASCII 工作目录；核对文件是否存在、成对、时间戳；**忽略作废目录**（如 `sim2_g9`、`sim2_g9_wb`）。
5. 选定路线：gmsh/脚本 `.msh`（推荐）或 Workbench DM+Mechanical（仅几何/网格交付）；复制模板脚本到新目录并改硬编码路径/文件名/参数。
6. 生成/检查网格（zone 名、shadow 名、`/mesh/check`、负体积/质量）。
7. 写 Fluent journal（新文件名），跑初算；检查日志 `Reading`、收敛、报告。
8. 做守恒验收；不够就 Scheme 单步补迭代；写新 case 文件名并确认 `Writing to`。
9. 按固定口径出报告/云图/XY/Excel；保存带云图对象的新 case；需要展示时用 GUI `Start-Process`。
10. 复制到交付目录，写清口径/单位/公式/平均值类型/局限；只汇报实际验证过的结果。

---

## 7. 参考文件（本 skill 目录内）

- `references/automation-deployment.md` — 部署脚本细节、参数、产物、Python API、跨版本/排错。
- `references/fluent-tui.md` — Fluent 批处理 journal 模板、报告/云图/导出/相机/XY/Excel/GUI 命令与更全的坑位表。
- `references/project-index.md` — 四个仿真实验/各组的交付目录、工作目录、关键数值、已做/未做边界、模板脚本索引。

项目内更原始但更详细的资料（以磁盘实际文件为准）：

- `<project-root>\ANSYS_使用方法与项目交接总手册.md`
- `<project-root>\ANSYS_AutoSetup\README.md`
- `<project-root>\仿真二\仿真二_ANSYS操作总结与Agent接管手册.md`
- `<project-root>\仿真三\ANSYS操作总结与Agent接管手册_仿真三.md`
- `<project-root>\仿真四\ANSYS流程与避坑总结_.md`
