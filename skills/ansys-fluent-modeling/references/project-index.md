# 项目索引、关键数值与状态边界

根目录：`<project-root>`（原实验项目资料根目录，交付件与手册同在；自动化临时目录默认在 `%USERPROFILE%\ansys-auto\`，历史目录见各节）。  
**任何数值/状态使用前先核对磁盘上的实际文件和日志时间戳；本文件是索引，不是原件。**  
> 路径占位符：`<project-root>` = 原实验项目根目录；`%USERPROFILE%` = 当前用户目录；`C:\Program Files\ANSYS Inc\v271` = 默认安装路径示例。本仓库只包含部署脚本与 skill 文档，不含 `<project-root>` 下的仿真资料。

## 0. 任务与总手册

- `ANSYS_使用方法与项目交接总手册.md`：环境、项目索引、Fluent TUI、Workbench 要点、易错状态纠正、交付路径速查。
- `四项仿真实验背景要求与ANSYS工作思路.md`：四项实验指导书参数、16 组表、公式、结果要求、单位换算、正式计算前待确认事项。
- `ANSYS_AutoSetup\`：自动化接口部署脚本（详见 `references/automation-deployment.md`）。
- 指导书照片：各实验目录下 `微信图片_*.jpg`；仿真三还有教程 PDF；照片是要求不是结果。
- 根目录大量 `fluent-*.trn`、`fluent-*-error.log`、`cleanup-fluent-*.bat` 是 Fluent 运行/清理残留，不是交付物，不要当结果依据。

## 1. 仿真一：多层复合平壁稳态导热

- **手册/报告**：`仿真一\ANSYS_使用方法与项目交接总手册.md`（旧副本）、`仿真一\第九组分析结果\第九组数据分析报告.md`、`Workbench工程说明.md`。
- **第九组（历史主项目）**：Al–Fe–Cu，30–15–15 mm，总 60×30 mm；热端 80/100/120 ℃，冷端 20 ℃，上下绝热；二维纯固体稳态导热。
  - 交付目录 `仿真一\第九组分析结果\`（含 `FluentCaseData\`、`WorkbenchProject\`、图、CSV、复现脚本）。
  - 关键算例：`FluentCaseData\group9_final2.cas.h5/.dat.h5`（100 ℃ 原始）；`group9_T80/T120` 工作副本；结果副本 `group9_T100_base*`、`group9_T100_qx_postprocessed*` 等。
  - 关键值（全收敛/理论对照）：单位面积热阻理论 `3.74421034276e-4 m²K/W`；q 仿真 80/100/120 ℃ ≈ `160247.41 / 213663.21 / 267079.02 W/m²`；界面温度（Al/Fe, Fe/Cu）100 ℃ 时 `68.33056 / 28.26871 ℃`；热量不平衡 0（报告精度）；热流相对误差 ~1e-6 % 量级。
  - 网格：Fluent case 7,200 Quad4 / 报告 7,499 节点（原始）；DM/Mechanical 工程 7,200 Quad4 / 7,381 节点（共享拓扑合并后）；**两套统计不可混用**。
  - Workbench 工程 `WorkbenchProject\group9_DM_Meshing.wbpj` + `group9_DM_Meshing_files\`：只交付几何、共享拓扑、网格、命名选择；**未赋 Al/Fe/Cu 材料、未施加热边界、未求解**。
  - 云图/中心线/热流：`第九组数据分析报告.md` 第 4 节；温度云图、热流密度云图、中心线温度/热流、q–ΔT 图、数据 CSV 均在交付目录。
- **第一组**：Al–Fe–Cu 20–20–20 mm，二维纯固体导热 80/100/120 ℃；交付 `<project-root>\..\第一组_铝铁铜_20-20-20\`（Workbench 几何/网格已完成，未赋材料/边界/求解；Fluent 结果另有 case；以总手册 §3.1 为准）。**不要与第九组混用。**
- 未完成：两组均无正式多网格独立性研究；仿真一 §7 待确认是否本次要以第九组为准。
- 复现脚本：`仿真一\第九组分析结果\group9_analysis.jou`、`group9_build_wb.py`、`group9_mesh_mech.py`、`group9_mesh_wb.py`、`process_group9.py`、各 `group9_*.jou`（热流/中心线/云图 GUI）。

## 2. 仿真二：管内/通道流动换热（第九组：结构3 圆柱挡流板 + 材质3 铝管）

- **必读**：`仿真二\仿真二_ANSYS操作总结与Agent接管手册.md`、`仿真二\仿真二_第九组_二维速度云图\README_第九组_二维速度云图.md`、`仿真二_第九组_数据处理与分析.md`、子目录 README。
- **交付目录**：`仿真二\仿真二_第九组_二维速度云图\`（含 `出口温度随流速_工况二\`、`出口温度随热流密度_工况一\`、`相关参数表_工况二\`）。
- **有效工作目录（ASCII）**：`%USERPROFILE%\ansys-fluent-auto\sim2_g9_2d\` 及 `...\q15_velocity_series\`。
  - **作废目录（勿用）**：`%USERPROFILE%\ansys-fluent-auto\sim2_g9\`（3D 准二维薄片、23 列、覆盖写失败）、`%USERPROFILE%\ansys-wb-auto\sim2_g9_wb\`。
- **口径（经用户确认，改动前先问）**：
  - 通道 700×36.4 mm，22 列圆柱 R=4 mm，列距 30 mm（x=30..660），每列 3 个、竖向圆心距 12 mm；奇数列 y=4.5/16.5/28.5 mm，偶数列 y=7.9/19.9/31.9 mm（±1.7 mm 错列，最小间隙 0.5 mm）。
  - 二维纯流体域；上下壁 `heated_walls`（x≤0.7 m）恒热流；圆柱 `cylinders` 绝热无滑移；计算域在 700 mm 后加 150 mm 绝热延长段，出口取 x=0.85 m；压降仍按 700 mm（x=0.7 线面）。
  - 水常物性 ρ=998.2、cp=4182、k=0.599、μ=0.001002；入口 293.15 K；出口 0 Pa 表压。
  - 工况一：u=0.2，q=5/15/25/35 W/cm²；工况二：q=15 W/cm²，u=0.1/0.2/0.3/0.4 m/s。
- **已验证流程要点**：
  - gmsh 5.0.0（ANSYS CPython）+ 自写 Fluent ASCII 2D `.msh`：结构3 云图域 105,098 三角形/58,155 节点；延长段域 120,798/66,604；光管 81,792/43,733。`/mesh/quality` 最小正交 0.3848、最大长宽比 5.05。
  - Fluent `2ddp -gu -t4 -driver null`，能量开，**Realizable k-ε**（Standard 发散），`hyb-initialization`。
  - 收敛验收：补 300 次单步；质量守恒 <0.01%（延长段模型）、能量/出口温度与理论 `20 + 2qL/(ṁcp)` 偏差 ≤0.009 ℃；残差 ~1e-3 波动如实记录。
  - 出口约 30% 回流污染 `Tout`（700 mm 域时）；延长段后回流降至 0.7%–2.1%。局部热点（q=35 时 208 ℃ 等）是纯流体无铝壁轴向导热+回流，属保守值。
- **关键结果**：
  - 工况一 q=5/15/25/35（u=0.2，延长段）：`Tout,mw` = 22.3032 / 26.9095 / 31.5158 / 36.1222 ℃（线性 20+0.4607q，q 单位 W/cm²）；`Tw,aw` = 34.36/63.09/91.81/120.53 ℃；Δp≈1414.3 Pa 不随 q 变。
  - 工况二 u=0.1/0.2/0.3/0.4（q=15）：`Tout,mw` = 33.8242 / 26.9095 / 24.6074 / 23.4549 ℃；Δp_700 = 512.71 / 1436.08 / 2570.19 / 3902.34 Pa；光管 Δp_700 = 3.917/11.547/21.486/33.129 Pa。
  - 参数表（q=15）：Re=7252/14505/21757/29010；Nu=339.1/460.0/505.0/535.6；f=10.684/7.481/5.951/5.082；h=2790.3/3784.8/4155.6/4407.0 W/(m²K)；PEC=0.3380/0.3392/0.3288/0.3247；光管 Nu0=197.6/271.7/311.7/336.5，f0=0.0816/0.0602/0.0497/0.0431。
  - 公式：Dh=2H=72.8 mm（2D 平行板）；Re=ρuDh/μ；h=q_w/ΔT，ΔT=Tw−(Tin+Tout)/2；Nu=hDh/k；f=[2Δp/(ρu²)]·(Dh/L)，L=0.7 m；PEC=(Nu/Nu0)/(f/f0)^(1/3)（同材质/同入口光管基准）。`Tout` 质量加权，`Tw` 受热壁面积加权，Δp 用入口−x=0.7 截面面积加权静压。
- **边界/未做**：纯流体二维、未建铝管壁/挡流板固体域、未做共轭传热 → 铝管材质效应未进入模型；未做网格无关性；未算其他结构/材质；属于湍流区（Re≈7252–29010）只用了 RANS；u=0.2/q=15 的 26.9007（run1）vs 26.9095（conv）差异 0.009 ℃，参数表用 conv 值。
- **模板脚本**：
  - `make_mesh_g9_2d.py`、`q15_velocity_series\make_mesh_ext.py`、`make_mesh_plain.py`
  - `solve_v0p20_r2.jou`（冷启动）、`fullconv_v0p20.jou`（补 300 步）、`finalize_v0p20.jou`（导速度/云图对象/保存 final）、`export_temp.jou`（导温度/温度对象）
  - `solve_ext_*.jou`、`solve_plain_*.jou`、`probe_x700*.jou`
  - `plot_velocity_contour.py`、`plot_temperature_contour.py`、`make_outlet_temp_plot.py`、`make_outlet_heatflux_plot.py`、`compute_metrics_g9.py`、`make_excel_g9.ps1`
  - `open_vel_gui.jou`、`open_temp_gui.jou`、`open_outlet_*_gui.jou`

## 3. 仿真三：翅片散热器强制对流换热

- **必读**：`仿真三\ANSYS操作总结与Agent接管手册_仿真三.md`；`仿真三\第九组_结构9_基准工况\结果说明_结构9_基准工况.md`、`云图分析与实验讨论_结构9.md`；参考 `第十组_结构10_基准工况\结果说明_结构10_基准工况.md`。
- **注意**：`仿真三\ANSYS流程与避坑总结_.md` 实际内容是仿真四第十组，不是仿真三；仿真三看本目录自己的接管手册。
- 分组：1–11 组=结构1–11（入口 25 ℃）；12–16 组=结构1–5（入口 35 ℃）。
- **第九组 = 结构9**：翅高 30、翅厚（宽）4、间距 5、阵列长 94、流动长 60、基板厚 2 mm；N=(94+5)/(4+5)=11 片；热源 100×60×3 mm 铝，体积热源 q'''=560000 W/m³ 基准（工况1 另有 280000/1000000/1400000 未算）；空气默认常物性。
  - 交付：`仿真三\第九组_结构9_基准工况\`（`fin_struct9_base_0p4ms_q560000.cas.h5/.dat.h5` 含 5 个云图对象+3 个平面；`fin_struct9_v0p2/v0p3/v0p5_q560000`；5 张云图；h–V 的 `.xy/.csv/.png`；`DesignModeler模型\`；`脚本与网格\`）。
  - 工作目录：`%USERPROFILE%\ansys-wb-auto\sim3_g9_wb\`（DM 建模）、`%USERPROFILE%\ansys-fins-auto\sim3_g9\`（网格/Fluent/后处理/绘图）。
  - 网格：脚本共形六面体，251,120 节点 / 238,896 Hex8 / 728,718 面；`/mesh/check` 无负体积，总网格体积 1.183×10⁻³ m³。
  - Fluent：3ddp、稳态、能量开、**标准 k-ε**、流固耦合壁面；物性 Fluent 默认 air（ρ=1.225, cp=1006.43, k=0.0242, μ=1.7894e-5）与 aluminum；入口 0.4 m/s、298.15 K、湍流 5%/水力直径 0.0086 m；出口 0 Pa；`reyuan` 体积热源 560000 W/m³。
  - 收敛：初算 `/solve/iterate 100` 提前停，随后 Scheme 循环 200 次单步；能量不平衡 0.0002%（Q=10.08 W）；变流速各档独立进程从基准 case 读入、改 vmag、`iterate 100 + 100 次单步`。
  - 基准关键值（0.4 m/s）：ṁ=0.0041405 kg/s；Tout_aw 28.35 ℃、Tout_mw 27.42 ℃；Tw=37.42 ℃；ΔP=0.1903 Pa；h=19.34 W/(m²K)；A（翅片-空气界面）=0.048496 m²；Dh=2wh/(w+h)=8.57 mm。
  - h(V) 表（0.2/0.3/0.4/0.5 m/s）：h=12.73/16.65/19.34/21.27 W/(m²K)，ΔP=0.0727/0.1277/0.1903/0.2601 Pa，Tout_mw=29.84/28.23/27.42/26.94 ℃；线性 h=28.30V+7.59 (R²=0.9759)，二次 h=−49.49V²+62.94V+2.15 (R²=0.9997)；Nu 估算 4.51/5.90/6.85/7.53。
  - 口径：第（6）项/能量校核 Tout 用质量加权；第（2）项 h 公式的 Tf 用 (Tin+Tout_aw)/2（面积加权出口温度与入口平均再平均，同第十组参考 `calc_h.py`）；Tw 用 `jiemian_air_chipian` 面积加权温度；ΔP 用 inlet/outlet 面积加权静压差；h=q·V_heat/[A(Tw−Tf)]。
- **第十组（只读参考）**：结构10（翅高30/翅宽5/间距3/阵列长93，参考脚本用 3 mm 基板+27 mm 翅=与指导书第九组 2+30 口径不同）；`第十组_结构10_基准工况\` 有模板 `make_fin_mesh.py`、`solve_base.jou`、`solve_velocity_cases.jou`、`write_xy.py`、`calc_h.py` 等，**不要改**。
- **未做/边界**：第九组工况1 其余 q 未算（分析文档为外推估算并已标注）；无正式 Nu/PEC 结果（只有估算）；无网格无关性；未算其他结构；Fluent 流体包络有旁通（顶 20/底 10/侧 15 mm），不是紧凑风道；DM 默认 30 mm 外壳与 Fluent 自定义包络不同（固体几何一致，已在 README 说明）。
- **DM 建模**：脚本 `DesignModeler模型\build_dm_geometry.py`（`build_geometry_wb.log` 应有 `GEOMETRY_BUILD_DONE`，`designmodeler_geometry.log` 应有 `GEOMETRY_DONE`）；体名 `reyuan`（18,000 mm³）、`chipian`（90,480 mm³）、`air`（1,715,520 mm³，DM 30 mm enclosure）。Mechanical 重命名过程见手册 §3.1。改其他结构时同时改 `make_fin_mesh_g9.py` 与 DM 脚本中的 FIN_T/GAP/NFIN/BASE_T/FIN_H、域边界与硬编码路径。

## 4. 仿真四：矩形微通道冷板流固共轭传热

- **必读**：`仿真四\ANSYS流程与避坑总结_.md`、`仿真四_第十组...\ANSYS流程与避坑总结_第十组.md`；各组 `README_*_说明.md`。
- **第九组 = 结构9**：水通道 0.87×0.58×14 mm，铝基底 0.87×0.20×14 mm，Dh 名义 0.7 mm；q=20 W/cm²=200,000 W/m²（基底底面），入口 288 K，层流，水/铝常物性（水 ρ998.2、cp4182、k0.599、μ0.001002；铝 ρ2719、cp871、k202.4）。
  - 交付：`仿真四\仿真四_第九组_结构与温度云图\`；本次只算 **0.08 m/s**：初算 54 步 `converged` 但能量不平衡 9.33%；`fullconv_g9.jou` 补 400 步（累计 454）后 Q_fluid=2.436000 W = Q_in，不平衡 1.7×10⁻⁵ %。
  - 关键值（0.08 m/s）：p_in=71.634398 Pa → Δp=71.634 Pa；Tout_mw=302.45568 K=29.31 ℃；heat_base 面积加权平均 343.79103 K=70.64 ℃；facet-max 84.01 ℃；界面平均 70.44 ℃；ṁ=4.0295338×10⁻⁵ kg/s；Q_in=qA=200000×(0.00087×0.014)=2.436 W。
  - 云图：速度 `vel_g9`（velocity_midplane，0–0.16 m/s）；外表面温度 `temp_g9`（14.85–84.00 ℃）；中心面温度 `temp_mid_g9`；带对象算例 `sim4_g9_v0p08_all_contours.cas.h5/.dat.h5`。
  - 工作目录：`%USERPROFILE%\ansys-wb-auto\sim4_g9_wb\`、`%USERPROFILE%\ansys-fluent-auto\sim4_g9\`（按总手册/仿真四手册约定；如不存在以交付目录内日志与脚本为准）。
  - 未做：0.06/0.10 m/s 三档汇总、压降-流速/基底温度-流速图、第（6）项参数表（可复用第十组脚本仅改速度与输出名）；无网格无关性。
- **第十组 = 结构10**：水通道 1.00×0.67×16 mm，铝基底 1.00×0.20×16 mm，Dh 名义 0.8 mm，q=20 W/cm²，入口 288 K；三档 0.06/0.08/0.10 m/s 全收敛（各补 400 步，累计 486/457/527）。
  - 交付：`仿真四\仿真四_第十组_结构与温度云图\`（`Fluent_温度云图\`、`Fluent_压降流速分析\`、`Fluent_基底温度流速分析\`、`Excel_相关参数汇总\`、`日志与脚本\`、`Workbench_DM建模\`、两个 README/避坑总结）。
  - 工作目录：`%USERPROFILE%\ansys-wb-auto\sim4_g10_wb\`、`%USERPROFILE%\ansys-fluent-auto\sim4_g10\`。
  - 关键值（全收敛）：
    | u m/s | Δp Pa | Tout_mw ℃ | 基底平均 ℃ | 基底最高 ℃ | 界面平均 ℃ | f | Nu | R K/W | P_pump W | 不平衡 % |
    |---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
    | 0.06 | 45.828 | 33.92 | 82.41 | 99.00 | 82.22 | 1.2753 | 4.619 | 21.114 | 1.842e-6 | 2.45e-5 |
    | 0.08 | 62.145 | 29.15 | 75.51 | 90.83 | 75.31 | 0.9728 | 5.010 | 18.957 | 3.331e-6 | 2.80e-5 |
    | 0.10 | 78.986 | 26.29 | 70.67 | 85.09 | 70.47 | 0.7913 | 5.353 | 17.442 | 5.292e-6 | 2.45e-5 |
  - 公式：Q=qA=3.2 W，A=w·l=1.6×10⁻⁵ m²；T_b=(288+Tout_mw)/2；h=Q/[A(Tw−Tb)]；Nu=hDh/k_f；R=(T_base−288)/Q；P_pump=Δp·u·w·h；Dh 取表列 0.8 mm（公式 2wh/(w+h)=0.8024，差 0.3%）；Pr≈6.996。
  - 拟合：Δp≈828.95u−4.00 Pa（R²=0.99992）；f·Re≈60.98/62.02/63.06。
  - 网格：DM+Mechanical 扫掠线性六面体 32,000 kHex8/36,057 节点（流体 25,600 + 固体 6,400），宽16/水道高16/基底厚4/长100；命名选择 `water_domain`、`aluminum_base_body`、`inlet`、`outlet`、`heat_base`、`fluid_solid_interface`、`adiabatic_walls`；Fluent `.msh` 由 `generate_mesh.py` 等价生成（含 x=0.5 mm 中心面 `velocity_midplane`；g9 为 x=0.435 mm），Mechanical 直接导出报 COM E_FAIL。
  - 云图（0.08 m/s）：`vel_g10` 0–0.16 m/s；`temp_g10` 外表面 14.85–90.82 ℃；`temp_mid_g10` 中心面；`pressure_g10` 0–64.73 Pa；四对象都在 `sim4_g10_v0p08_all_contours.cas.h5/.dat.h5`。
  - 未做：其他组/其他热流密度未算，无组间定量对照；仅第十组三档、第九组只 0.08 m/s；无网格无关性；云图只做 0.08 m/s。
- **模板脚本**（`日志与脚本\`）：`build_dm_geometry.py`、`mesh_wb.py`、`mesh_mech.py`、`generate_mesh.py`、`solve_g10.jou`、`solve_speeds_g10.jou`、`fullconv_v06/v08/v10.jou`、`post_g10_converged*.jou`、`make_dp_velocity_plot.py`、`make_baseT_velocity_plot.py`、`compute_metrics_g10.py`、`make_excel_g10.ps1`、`open_*_gui.jou`。

## 5. 其他目录/工作目录

- `肋片导入\`：`leipian.x_t`、`leipian.wbpj` + `leipian_import_files\`（几何导入草稿；使用前确认是否完成网格/物理设置）。
- Workbench 历史工作目录 `%USERPROFILE%\ansys-wb-auto\`：`group1_wb`、`group9_wb`、`leipian_wb`、`microchannel_group1_wb`、`sim2_g9_wb`（作废）、`sim3_g9_wb`、`sim4_g9_wb`、`sim4_g10_wb`、`box_static_demo*` 等 + `run_wb.ps1`（旧硬编码 2027）。换机/新任务优先 `%USERPROFILE%\ansys-auto\`。
- Fluent 历史工作目录 `%USERPROFILE%\ansys-fluent-auto\`：`group1`、`microchannel_group1`、`sim2_g9`（作废）、`sim2_g9_2d`（有效）、`sim3_g9`、`sim4_g9`、`sim4_g10` 等；`%USERPROFILE%\ansys-fins-auto\sim3_g9\`（仿真三）。
- 跨电脑这些 `%USERPROFILE%\...` 历史路径可能不存在，以交付目录里复制的脚本/日志和 `ANSYS_AutoSetup` 生成的新工作目录为准。

## 6. 四项实验通用公式/要求速记

- 实验一：`R''=Σ(L_i/k_i)`；`q''=(Th−Tc)/R''`；`ΔT_i=q''L_i/k_i`；能量残差参考 1e-6；冷热端热流不平衡建议 ≤1%；需温度云图、中心线 y=15 mm 温度、界面温度、q 对比理论、热阻/误差。
- 实验二：`Dh=4Ac/P`（2D 平行板通道=2H）；`Re=ρuDh/μ`；`h=q_w/ΔT`；`Nu=hDh/k`；`f=[2Δp/(ρu²)]·(Dh/l)`；`PEC=(Nu/Nu0)/(f/f0)^(1/3)`；入口 20 ℃、基准 0.2 m/s、壁面 5 W/cm²=50,000 W/m²、出口 0 Pa；指导书提出 k-ε，实际按 Re/网格核验。
- 实验三：热源 100×60×3 mm；翅厚 2 mm；入口 1–11 组 25 ℃ / 12–16 组 35 ℃；q'''（W/m³）对照 280k/560k/1M/1.4M @0.4 m/s；速度对照 0.2/0.3/0.4/0.5 @q'''=560k；`h=q'''V/[A(Tw−Tf)]`。
- 实验四：`Dh=2wh/(w+h)`；`Re=ρuDh/μ`；`f=2ΔpDh/(ρu²l)`；`h_c=Q/[A(Tw−Tb)]`；`Nu=h_cDh/k_f`；`R=(T_base−Tin)/Q`；`P_pump=Δp·Vdot`，`Vdot=uwh`；工况速度 0.06/0.08/0.10 m/s；热流 10/20/30 W/cm² = 100/200/300 kW/m²；基准（结构1、0.08 m/s、200 kW/m²）；截面每边≥15、基底≥4 层、长度≥100 的划分要求。
- 共同要求：先核对组别/尺寸/单位 → 保护原件/ASCII 工作目录 → 命名选择清晰 → 能量方程/材料/边界/单位正确 → 网格质量+至少三档网格独立性（若做）→ 残差+守恒/物理量验收 → 结果图标明变量/单位/位置/工况/平均方式 → 未做的验证如实写“未做”。

## 7. 常见“容易误读的历史状态”

| 容易误读 | 纠正 |
|---|---|
| 把仿真一第一组和第九组当同一模型 | 第一组 20/20/20、第九组 30/15/15；几何与结果不同 |
| “仿真一 Workbench 已求解” | Workbench 工程只有几何/网格/命名选择，未赋材料/边界/求解；结果来自单独 Fluent case |
| 仿真二旧 `sim2_g9`、`sim2_g9_wb` | 已作废；只认 `sim2_g9_2d` 与交付目录 |
| 仿真二 `solve_ext_u0p10_q15.*`、`u0p30_q15.*` | 踩“读入已收敛场后只走 1 步”坑的作废结果；有效是 `_conv` / `q15b` 版本（交付目录已重命名去掉后缀） |
| 仿真三 `ANSYS流程与避坑总结_.md` | 内容是仿真四，不是仿真三；仿真三看 `ANSYS操作总结与Agent接管手册_仿真三.md` |
| 仿真三十组参考参数 = 第九组指导书 | 十组参考脚本基板 3 mm+翅 27 mm；九组按指导书 2+30；不可直接说同口径 |
| 仿真四 Workbench 工程已求解 | 只有 DM 几何/共享拓扑/扫掠网格/命名选择；热流结果来自 Fluent 对等价脚本网格的求解 |
| “残差 converged 所以完成” | 仿真四初算能量不平衡约 8%/9.33%；必须补步并验收守恒 |
| 旧日志/PID 说明 GUI 仍开着 | 进程/窗口会变；重新检查 |
| 截图/PNG 可替代 case/data | PNG 只是图像；保留并核对源 case/data、`.wbpj`+`_files`、脚本/日志/CSV |
| 网格检查通过=网格无关性完成 | 两个平壁、微通道、仿真二、仿真三均未实际做多网格独立性研究 |
