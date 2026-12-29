# Fluent TUI / Workbench 脚本速查与坑位

来源：项目内 2027 R1 实测记录（`ANSYS_使用方法与项目交接总手册.md`、仿真二/三/四接管手册与避坑总结）。版本/模型/zone 名不同时先用交互 TUI `?` 或短 journal 探测，不要盲套。

## 1. 启动与环境

```powershell
$env:ANSYSLMD_LICENSE_FILE = '1055@localhost'
$env:AWP_ROOT271 = 'D:\ANSYS2027\ANSYS Inc\v271'
$fl = 'D:\ANSYS2027\ANSYS Inc\v271\fluent\ntbin\win64\fluent.exe'
$py = 'D:\ANSYS2027\ANSYS Inc\v271\commonfiles\CPython\3_13\winx64\Release\python\python.exe'
```

- 2D 批处理：`& $fl 2ddp -gu -t4 -driver null -i "C:\...\job.jou" *> "C:\...\job.log"`
- 3D 批处理：`& $fl 3ddp -gu -t4 -driver null -i "C:\...\job.jou" *> "C:\...\job.log"`（单线程 `-t1` 用于后处理/GUI 也很常见）
- GUI：`Start-Process $fl -ArgumentList '3ddp','-t1','-i','C:\...\open_gui.jou'`；journal 末尾**不要** `/exit`；启动后 30–40 s 才出现 `cx2710` 窗口；纯 XY 图 journal 只写 `/plot/file "<xy绝对路径>"`。
- 批处理 journal 结尾：`/file/write-case-data "<新文件名>"` 后 `/exit yes`。GUI journal 不要 `/exit`。
- 日志编码：Fluent 日志是 **UTF-16**；Python 解析 `raw.decode("utf-16")`，否则正则全不匹配。
- 一档工况一个 Fluent 进程；同一进程连续 `read-case-data` 第二次起可能不真正重读（日志无 `Reading from ...dat.h5`）。

## 2. 已验证 journal 片段

### 2.1 2D 纯流体水（仿真二圆柱挡板，Realizable k-ε）

```scheme
(ti-menu-load-string "/file/read-case \"C:/.../sim2_g9_2d.msh\"")
(ti-menu-load-string "/mesh/check")
(ti-menu-load-string "/define/models/energy yes no no no no")
(ti-menu-load-string "/define/models/viscous/ke-realizable yes")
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
(ti-menu-load-string "/define/boundary-conditions/set/wall cylinders () thermal-bc yes heat-flux q")
(ti-menu-load-string "/define/boundary-conditions/set/wall cylinders () heat-flux no 0 q")
(ti-menu-load-string "/solve/initialize/hyb-initialization")
(ti-menu-load-string "/solve/iterate 700")
;; ... reports ...
(ti-menu-load-string "/file/write-case-data \"C:/.../new_name.cas.h5\"")
(ti-menu-load-string "/exit yes")
```

- Standard k-ε 在该圆柱细网格+窄缝模型上第一步就剧烈振荡发散；**Realizable k-ε** 稳定。模型选择按实际 Re/几何核算，不盲目套。
- 读入已收敛 case-data 后改边界：`iterate N` 可能只走 1 步；用 §3 的单步循环。
- 出口回流大（约 30% 面积）会污染 `mass-weighted-avg temperature` 与 `ṁcpΔT` 能量校核；可加绝热延长段（本项目 x=0.700→0.850 m）让尾迹闭合，压降仍按物理段 x=0.7 m 线面取（`/surface/line-surface x700 0.7 0.0 0.7 0.0364` 后报 `area-weighted-avg x700 () pressure no`）。读入已含 `x700` 的 case 不要再建同名线面，否则 `Invalid Surface name ... already exists` 中断后续。

### 2.2 3D 共轭传热/翅片（仿真三/四）

```scheme
(ti-menu-load-string "/file/read-case \"C:/.../mesh.msh\"")
(ti-menu-load-string "/mesh/check")
(ti-menu-load-string "/define/models/energy yes no no no no")
(ti-menu-load-string "/define/models/viscous/ke-standard yes")   ; 翅片外流仿真三基准用；微通道用 laminar
;; 水/铝材料
(ti-menu-load-string "/define/materials/copy fluid water-liquid")
(ti-menu-load-string "/define/materials/change-create water-liquid water_g10 yes constant 998.2 yes constant 4182 yes constant 0.599 yes constant 0.001002 no no no")
(ti-menu-load-string "/define/materials/change-create aluminum aluminum_g10 yes constant 2719 yes constant 871 yes constant 202.4 no")
(ti-menu-load-string "/define/boundary-conditions/set/fluid water_channel () material yes water_g10 q")
(ti-menu-load-string "/define/boundary-conditions/set/solid aluminum_base () material yes aluminum_g10 q")
(ti-menu-load-string "/define/boundary-conditions/zone-type inlet velocity-inlet")
(ti-menu-load-string "/define/boundary-conditions/zone-type outlet pressure-outlet")
(ti-menu-load-string "/define/boundary-conditions/set/velocity-inlet inlet () vmag no 0.08 quit")
(ti-menu-load-string "/define/boundary-conditions/set/velocity-inlet inlet () temperature no 288 quit")
(ti-menu-load-string "/define/boundary-conditions/set/pressure-outlet outlet () gauge-pressure no 0 quit")
(ti-menu-load-string "/define/boundary-conditions/set/wall heat_base () thermal-bc yes heat-flux q")
(ti-menu-load-string "/define/boundary-conditions/set/wall heat_base () heat-flux no 200000 q")
;; 固体体积热源
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () material yes aluminum q")
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () sources? yes q")
(ti-menu-load-string "/define/boundary-conditions/set/solid reyuan () source-terms 1 yes 560000 q")
;; 耦合壁面（读 mesh 后先确认实际名称及 shadow 名）
(ti-menu-load-string "/define/boundary-conditions/set/wall wall-10 () thermal-bc yes coupled q")
(ti-menu-load-string "/define/boundary-conditions/set/wall wall-10-shadow () thermal-bc yes coupled q")
(ti-menu-load-string "/solve/initialize/hyb-initialization")
(ti-menu-load-string "/solve/iterate 100")
```

- 入口湍流（仿真三）：`/define/boundary-conditions/set/velocity-inlet inlet () ke-spec no no no yes q`、`turb-intensity 5 q`、`turb-hydraulic-diam 0.0086 q`。
- shadow 名（如 `wall-8-shadow`、`wall-9-shadow`、`wall-10-shadow`）由 Fluent 读入内部界面时自动生成；先读网格用 probe journal 查，不要凭猜。
- 翅片 3D 中平面 `plane-surface` 是交互式多行；`yz-plane` 是 x=常数，`zx-plane` 是 y=常数，`xy-plane` 是 z=常数。
- 纯固体导热（仿真一，2D）：`/define/models/energy yes no no no no`；zone-type 设为 solid；材料设置 `/define/boundary-conditions/set/solid al_zone () material yes al_solid q`；壁面温度 `/define/boundary-conditions/set/wall hot_left () thermal-bc yes temperature q` 和 `/define/boundary-conditions/set/wall hot_left () temperature no 373.15 q`（K）；绝热 `/heat-flux no 0 q`。

## 3. 收敛验收与补迭代

```scheme
(do ((i 0 (+ i 1))) ((= i 400)) (ti-menu-load-string "/solve/iterate 1"))
```

- 已收敛解再 `/solve/iterate 300` 常只走 1 步；必须单步循环。每档单独进程，写新 case 文件名；检查日志 `Writing to ...` 与时间戳。
- 验收：
  - 共轭传热/流体：`Q_fluid = mdot * cp * (Tout_mw - Tin)`，对比 `Q_in = q*A` 或 `q'''*V`；不平衡率 `<0.1%` 才算好（全收敛实例约 `1e-5 %`）；`mdot` 取 `mass-flow-rate` 报告。
  - 纯固体：冷热端面积加权热流绝对值比较，建议不平衡 ≤1%，另对理论串联热阻。
  - 质量守恒：进出口 `mass-flow-rate` 相对差；实例见各项目参考文件。
- 残差只辅助：仿真四 0.06 m/s 在默认判据下 `converged` 但能量不平衡 ~8%，补 400 步后 ~2×10⁻⁵ %；仿真二补 300 步后连续性残差仍可能 1e-3~2e-3 波动，但积分量稳定（如实记录，不宣称达标）。

## 4. 报告 TUI 与口径

```scheme
/report/surface-integrals/mass-flow-rate inlet () no
/report/surface-integrals/mass-flow-rate outlet () no
/report/surface-integrals/area-weighted-avg inlet () pressure no
/report/surface-integrals/area-weighted-avg outlet () pressure no
/report/surface-integrals/area-weighted-avg x700 () pressure no
/report/surface-integrals/mass-weighted-avg outlet () temperature no
/report/surface-integrals/area-weighted-avg outlet () temperature no
/report/surface-integrals/area-weighted-avg heated_walls () temperature no
/report/surface-integrals/integral heated_walls () heat-flux no
/report/surface-integrals/facet-max heated_walls () temperature no
/report/surface-integrals/facet-min heated_walls () temperature no
/report/surface-integrals/vertex-max heat_base () temperature no
/report/volume-integrals/max fluid () temperature no
/report/volume-integrals/max fluid () velocity-magnitude no
/define/units temperature C
```

- 质量流量用 `surface-integrals/mass-flow-rate`；**不要**用 `/report/fluxes/...`（`mass-flow-rate` 无效；`heat-transfer` 交互式会报 `Please answer y[es] or n[o]` 并中断 journal）。
- `Tout`（混合温度、能量校核、第（6）项）用 **mass-weighted**；壁面/基底/界面平均温度、压降用 **area-weighted**；`facet-max`（面节点最大）/`vertex-max`/`volume-integrals/max`（单元体积最大）定义不同，别混。
- 所有报告温度默认 K；`/define/units temperature C` 只影响显示/部分报告；`/file/export/ascii` 导出的温度仍为 K。
- 压降 = 入口面积加权静压 − 出口（或指定截面）面积加权静压；表压 0 Pa 出口时即 p_in（需确认出口静压是否正好 0）。
- 2D 每米深度热量：`Q_in = q * 2L`（上下壁受热）或按模型实际受热周长算；二维质量流量报告是每米深度。

## 5. 后处理

### 5.1 云图对象/平面/相机/PNG

```scheme
/define/units temperature C
/display/set/picture/driver png
/display/set/picture/x-resolution 1600
/display/set/picture/y-resolution 1000
/display/set/picture/color-mode color
;; 可选：/display/set/picture/use-window-size no 等按版本验证

;; 2D 区域面：surfaces-list () 留空（Fluent 自动建 zone surface）
/display/objects/create contour vel_g9 field velocity-magnitude surfaces-list () node-values? yes filled? yes coloring smooth q
/display/objects/display vel_g9
/display/views/camera/target 0.35 0.0182 0.0
/display/views/camera/up-vector 0 1 0
/display/views/camera/position 0.35 0.0182 0.05
/display/views/camera/projection orthographic
/display/views/auto-scale
/display/save-picture "C:/.../new_name.png"
/file/write-case-data "C:/.../new_name.cas.h5"
```

- 对象名用小写短名（`vel_g9`、`temp_g9`、`temp_g10`）。`surfaces-list (fluid)` → `eval: unbound variable fluid` / `Invalid surface`；写 `()`。
- 3D/指定面：`surfaces-list (chan_mid)`；外表面集合用括号列多个面名；带引号的面名如 `"adiabatic_wall:012"` 按实际。
- 自定义色标：`... node-values? no filled? yes coloring banded q range-option auto-range-off minimum 37.10 maximum 37.75 q q`（`node-values? no` + smooth 会进交互；补完 `q`；单位跟随当前温度单位，°C 时写 °C）。
- 相机顺序：`target` → `up-vector` → `position` → `projection orthographic` → `auto-scale`（position 先于 target 曾导致相机警告、平面只显示一条线）。
- 交互式平面（一行一条）：

```scheme
/surface/plane-surface
chan_mid
yz-plane
0.0045
```

- `line-surface` 2D：`/surface/line-surface line15 0 0.015 0.06 0.015`（语法由网格定采样点，不追加点参数）。
- Fluent 原生 PNG 在 `-driver null` 下版式留白很大、可能覆盖静默失败；最终图建议导出节点值 + matplotlib 重绘（见 §5.3），原生图仅作核对证据。

### 5.2 导出节点值（云图重绘）

```scheme
/file/export/ascii "C:/.../export_interior_final.csv" (interior) yes velocity-magnitude x-velocity y-velocity () no
/file/export/ascii "C:/.../export_temp_final.csv" (interior) yes temperature () no
```

- 顺序：`"文件" (面列表) yes 物理量1 物理量2 … () no`；写成 `(interior) () yes ...` 会报 `Please answer y[es] or n[o]` 并中断 journal。
- 面 `(interior)` 在 2D 导出全部节点；温度列仍是 K，画图减 273.15。
- 温度云图色标上限取节点最大；`volume max`/单元最大是另一种口径。

### 5.3 matplotlib 重绘模板

- 仿真二：`仿真二\仿真二_第九组_二维速度云图\plot_velocity_contour.py`、`plot_temperature_contour.py`（读 gmsh `.msh` 取节点坐标+三角形连接，`scipy.spatial.cKDTree` 匹配 Fluent 导出 CSV 第 2~3 列坐标（m→mm），`matplotlib.tri.Triangulation` + `tripcolor(shading='gouraud', cmap='jet')`；空洞自动留白）。
- 中文字体：`plt.rcParams["font.sans-serif"] = ["Microsoft YaHei", "SimHei", "DejaVu Sans"]`；`axes.unicode_minus=False`。
- 用 ANSYS CPython 运行（有 numpy/scipy/matplotlib/PIL）。改中文脚本用 `edit`/`write` 工具或显式 UTF-8；PS 5.1 默认 ANSI 读写会破坏中文导致 Glyph missing。

### 5.4 曲线/XY

```scheme
;; Fluent 原生 XY 图（批处理）：先设 picture driver/分辨率/color，再
/plot/file "C:/.../curve.xy"
/display/save-picture "C:/.../new_plot.png"
```

- Fluent `.xy` 文本格式（`/plot/file` 可直接打开）：

```text
(title "Outlet temperature versus inlet velocity")
(labels "Inlet velocity [m/s]" "Outlet temperature [C]")
((xy/key/label "Fluent")
  (xy/key/visible? #t)
  (xy/line/pattern "----")
  0.100000 33.824220
  0.200000 26.900700
)
```

- 仿真二/三/四都有 Python 生成 CSV/XY/PNG 的模板：`make_outlet_temp_plot.py`、`make_h_plot_g9.py`、`make_dp_velocity_plot.py`、`make_baseT_velocity_plot.py`、`write_xy.py`、`compute_metrics_g9.py`、`compute_h_g9.py`、`compute_metrics_g10.py`。

### 5.5 Excel（PowerShell COM）

模板：`仿真二\仿真二_第九组_二维速度云图\相关参数表_工况二\make_excel_g9.ps1`、`仿真四\仿真四_第十组_结构与温度云图\Excel_相关参数汇总\...` 同目录脚本 `日志与脚本\make_excel_g10.ps1`。

- PS 5.1 含中文 `.ps1` 必须 UTF-8 with BOM；否则 ParserError。
- `.WrapText = $true` 直接设在 Range；`HorizontalAlignment` 设在 Range；合并单元格长文本设 `RowHeight`。
- 追加工作表用 `$wb.Worksheets.Add([System.Reflection.Missing]::Value, $afterSheet)`，否则插到最前。
- 数字赋值建议循环里直接 `$cells.Item($r,$c).Value2 = [double]$v`，不要经过无类型函数参数（曾报 Double→String 转换错）。
- `$wb.SaveAs($out, 51)`；结束 `$wb.Close($false); $ex.Quit(); [Runtime.InteropServices.Marshal]::ReleaseComObject(...)`；清理空窗口 `EXCEL.EXE`。
- 生成后用 COM 读回关键单元格；WPS 打开会锁文件（先复制到交付目录，再打开；更新前关 WPS）。

### 5.6 GUI 展示/截图

- `Start-Process $fl -ArgumentList '3ddp','-t1','-i','C:\...\open_temp_gui.jou'`；等 35 s 查 `cx2710.exe`；窗口标题应含 case 名（纯 XY 时是 `Parallel Fluent@...`）。
- 后台进程 `SetForegroundWindow` 常失败；可 `ShowWindow(h,3)` + `SetWindowPos(TOPMOST)` + `SwitchToThisWindow` + `SetForegroundWindow`，2 s 后取消 topmost 再截图；或用 `PrintWindow` API。截图：`System.Windows.Forms.Screen.PrimaryScreen` + `Graphics.CopyFromScreen`。
- **不要 SendKeys/鼠标操作已开 GUI**；要换展示内容就杀掉自己启动的 `cx2710`（`taskkill /T /F /PID <id>`，别误杀其他）再用新 journal 启动。
- 关闭/复制 case/xlsx 前确认没有进程占用；获取进程命令行可用 `Get-CimInstance Win32_Process`。

## 6. Workbench / DesignModeler / Mechanical 要点

### 6.1 Workbench 批处理骨架

```powershell
& 'C:\Users\67682\ansys-wb-auto\run_wb.ps1' -Script 'C:\...\build_dm_geometry.py' -LogFile 'C:\...\build_console.log'
# 或部署后的: & "$HOME\ansys-auto\run_wb.ps1" -Script ... -Version 2027R1
```

- `RunWB2.exe -B [-F <工程>] -R <脚本>`；经 `cmd /c` 并把 stdout/stderr 合并写日志更稳。
- `SetScriptVersion(Version="27.1")`（按安装版本，如 24.1）→ `Reset()`（只新建时用，会清空当前会话）→ `GetTemplate(TemplateName="Fluid Flow")`（**不要带 `Solver="FLUENT"`**）或 `GetTemplate(TemplateName="Steady-State Thermal", Solver="ANSYS")` → `CreateSystem()`。
- `Save(FilePath=..., Overwrite=True)`（不是 `File=`）；`.wbpj` 与 `_files` 同级。新建几何后可用 `system.GetComponent(Name="Model").Refresh()`。
- FFF 系统名称 `GetSystem(Name="FFF")`；容器是 `GetContainer(ComponentName="Mesh")`（不是 `"Model"`）；错误使用会导致 WB 退出码 2、日志空。
- 容器发送 Mechanical Python：`model.Edit(Interactive=False)` → `model.SendCommand(Language="Python", Command='execfile(r"<ASCII路径脚本>")')` → `model.Exit()`；然后 `Save(...)`。`analysis.Solve(True)` 才等待完成；`Solve()` 无参数可能非阻塞。

### 6.2 DesignModeler

- 必须交互式打开：`geo.Edit(Interactive=True)` → `Start-Sleep 4` → `geo.SendCommand(Command=JS)` → `geo.Exit()`；批处理直接 `ag.gui` 为 null。
- JScript 常用：`ag.gui.setUnits(ag.c.UnitMillimeter, ag.c.UnitDegree, ag.c.No)`；XY 平面 `agb.GetXYPlane()`/`plane.NewSketch()`/`Line`/`Circle`；`agb.Extrude(agc.Frozen, sketch, agc.DirNormal, agc.ExtentFixed, depth, ...)`；`agb.FormNewPartFromAllBodies()` 共享拓扑；`ag.gui.CreateEnclosure()` + `ag.gui.Commit()`。
- 梳形轮廓不要有零长度线段（曾导致体 vol=-1、Enclosure 失败）；草图单位 mm。
- 日志出现 `GEOMETRY_DONE` 才算成功；`body[i]` 显示 `???` 可能只是 locale；`ag.fm.Body(i).Volume` 可能返回 -1，以 Mechanical 复核为准。

### 6.3 Mechanical

- 获取几何实体用 `body.GetGeoBody()`；`Face/Edge.Centroid` 返回数组用 `[0]/[1]/[2]`；不要假设 `.Id/.Faces/.Edges` 直接在 Body 上。
- 命名选择：`SelectionManager.CreateSelectionInfo(SelectionTypeEnum.GeometryEntities)` → 设 `.Ids` → `model.AddNamedSelection()` → 赋 `.Name`/`.Location` → 回读验证。
- 扫掠网格：每个 Body 加 `mesh.AddAutomaticMethod()`，`Method=MethodType.Sweep` 并显式设 `SourceLocation`/`TargetLocation`；`mesh.AddSizing()` 用 `SizingType.NumberOfDivisions`、`SizingBehavior.Hard`；`mesh.GenerateMesh()`；复核 `model.Analyses[0].MeshData` 统计（kHex8/节点数）。
- 线性映射四边形（仿真一）：`mesh.ElementOrder = ElementOrder.Linear`、`mesh.UseAdaptiveSizing = False`、`ElementSize = Quantity("0.5 [mm]")`、`AddSizing`、`AddFaceMeshing`、`FaceMeshingMethod.Quadrilaterals`、`GenerateMesh()`。
- 载荷 `Magnitude` 是 Field，直接赋数字可能变 0；用 `pressure.Magnitude.Output.DiscreteValues = [Quantity("1 [MPa]")]` 并回读确认。
- **`mesh.InternalObject.WriteFluentInputFile(...)` 在本机返回 COM E_FAIL**；不要用它判断网格未生成（先看 `MeshData` 统计），Fluent 网格走 §7 脚本生成并在 README 说明。
- 截图：`mesh.Activate()` → `Graphics.Camera.SetFit()` → `Graphics.ExportImage(...)`；保存截图成功不代表求解完成。

## 7. gmsh 与 Fluent ASCII `.msh`

- 运行用 ANSYS CPython（内置 gmsh 5.0.0；环境中没有 `gmsh` 命令/包时优先用它）。
- 模板：`仿真二\...\make_mesh_g9_2d.py`、`出口温度随流速_工况二\make_mesh_ext.py`、`make_mesh_plain.py`。
- gmsh 5.0：`Curvature` 场没有 `CurvesList` 选项（会报 `Unknown option 'CurvesList'`）；用 `Distance`（到壁面曲线，Sampling 400）+ `Threshold`（`SizeMin/SizeMax/DistMin/DistMax`）+ `setAsBackgroundMesh`；`Mesh.Algorithm=6`、`Mesh.Smoothing=5`、`Mesh.MshFileVersion=2.2`。
- 几何：矩形外框 + 每个孔 `addCircleArc` 四段组成 `addCurveLoop`；`addPlaneSurface([outer] + hole_loops)`；单位 SI 米。
- 自写 Fluent ASCII 2D `.msh`：
  - 节点头 `(10 (0 1 <nn hex> 0 2))` + `(10 (1 1 <nn> 1 2)( x y … ))`；cell zone `(12 (1 1 <nc> 1 1))`（zone_type=1 fluid，elem_type=1 三角形，2D 四边形=3）；面 `(13 (0 1 <nf hex> 0))`、`(13 (1 1 <nc hex> 0))`、内部面 `(13 (2 1 <n> 2 2)( n0 n1 c0 c1 … ))`、边界 zone bc_type=3；`(45 (1 fluid fluid)())` 等命名。
  - 三角形节点逆时针（CCW，面积正）；边按 CCW 走 `a→b`；内部面 `c0/c1` 为两侧 cell，边界面 `c1=0`。
  - 边界按边中点坐标归属（inlet/outlet/heated_walls/adiabatic_ext/cylinders 等）；读入 Fluent 后节点数可能因未用几何点略少于 gmsh 统计，以 Fluent 显示为准。
- 3D 共形六面体模板：`仿真三\第九组_结构9_基准工况\脚本与网格\make_fin_mesh_g9.py`、`仿真四\...第十组...\日志与脚本\generate_mesh.py`（`(12 ...)` + `(45 (zone solid chipian)())` 等；内部界面 wall 两侧均有 cell → 读入自动拆 shadow）；先 probe 确认 zone 名/统计，`/mesh/check` 无负体积。

## 8. 更多坑位（汇总）

| # | 现象 | 处理 |
|---:|---|---|
| 1 | `/file/read-mesh` 读纯网格 | 用 `/file/read-case "*.msh"`（已验证） |
| 2 | 读入已含 `x700` 的 case 再建同名线面报错中断 | 删掉重复创建行或先删面；journal 结尾必须确认 `Writing to` |
| 3 | 云图色标温度用 K 当 °C | 先切 `/define/units temperature C`；自定义范围写 °C 数值；导出 CSV 温度仍旧是 K |
| 4 | `node-values? no` 后 journal 整段失效 | 用 `node-values? yes ... smooth q` 或补完 banded 交互 `q` |
| 5 | 固体云图自动范围包含 25 ℃ 流体导致全红 | 设自定义窄区间（如 37.10–37.75 ℃） |
| 6 | 仿真三 DM 默认 30 mm 外壳 vs Fluent 自定义包络不同 | 交付声明；两者固体几何一致，外围流体域不同；改紧凑风道需重算 |
| 7 | 参考组与指导书参数不一致（如 g10 3 mm 基板+27 mm 翅 vs g9 2+30） | 以指导书和用户确认口径为准，文档如实说明 |
| 8 | 2D 纯流体模型局部热点温度离谱（q=35 时 208 ℃ 等） | 纯流体无铝壁轴向导热 + 回流；说明保守值，正式壁温需共轭传热 |
| 9 | 云图色标上限（节点最大 0.7529）≠ 报告单元最大（0.8331） | 图中注明用节点值；报告区分口径 |
| 10 | 用 PowerShell 拼含引号 journal 出现断行/错乱 | 用 `write` 工具直接写 journal 文件 |
| 11 | 覆盖写 case/data/PNG/XY 静默失败 | 新文件名 + `Move-Item -Force` 替换；核对时间戳/大小/`Writing to` |
| 12 | 迭代结果/报告“全部一样” | 检查是否同进程多次 read-case-data 或覆盖失败；一档一进程、核对 `Reading from` |
| 13 | 改边界后 iterate 只走 1 步 | Scheme 单步循环 + 质量流量/能量验收 |
| 14 | 云图对象名用长名/大写/连字符出错 | 用小写短名（`vel_g9`、`temp_g10`） |
| 15 | 仿真二 `make_mesh` 报 `Curvature` 场 `CurvesList` 未知 | 去掉 Curvature 场，只用 Distance+Threshold |
| 16 | Fluent 中文界面切换 `lang=zh` 失败/未验证 | 不要自动重试；用户曾叫停 |
| 17 | 中文路径/编码导致解析失败/乱码 | 自动化目录纯 ASCII；`.ps1` UTF-8 BOM；中文 `.py` 用 UTF-8 工具改 |
| 18 | 覆盖/替换中文交付文件时被 WPS/Excel/Fluent 占用 | 先关占用进程；先复制再打开 WPS；清理隐藏 `EXCEL.EXE` |
