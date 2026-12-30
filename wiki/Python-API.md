# Python API

> 返回 [Wiki 首页](Home)

部署脚本会在 `%USERPROFILE%\ansys-auto\venv\` 创建虚拟环境，并尝试安装与校验三个 ANSYS Python 包：

| 包 | 导入名 | 用途 |
|---|---|---|
| `ansys-fluent-core` | `ansys.fluent.core` | PyFluent：驱动 Fluent |
| `ansys-mapdl-core` | `ansys.mapdl.core` | PyMAPDL：驱动 Mechanical APDL |
| `ansys-workbench-core` | `ansys.workbench.core` | PyWorkbench：驱动 Workbench |

## 使用

```powershell
. "$HOME\ansys-auto\ansys-env.ps1"

$py = "$HOME\ansys-auto\venv\Scripts\python.exe"

# 校验安装（逐包打印版本 + import OK/FAILED）
& $py "$HOME\ansys-auto\python_api_check.py"

# 运行自己的脚本
& $py .\my_pyfluent_script.py
```

`ansys-env.ps1` 还会把 `$env:ANSYS_AUTO_PYTHON` 指向 venv 的 `python.exe`。

## 脚本如何准备环境

1. **寻找候选 Python**：
   - `-BasePython` 指定值（无效则回退自动寻找）
   - ANSYS 2027 R1 自带 CPython（`commonfiles\CPython` / `CommonFiles\CPython` 下递归找 `python.exe`）
   - `py -3` launcher
   - `%LOCALAPPDATA%\Programs\Python\Python3*\python.exe`、`%ProgramFiles%\Python3*\python.exe`、`%ProgramFiles(x86)%\Python3*\python.exe`、`C:\Python3*\python.exe`
   - PATH 中的 `python.exe`（排除 WindowsApps 占位符）
2. 过滤出 Python 3.9+；排序时优先 minor ≥ 10，再按版本降序。
3. 若已有可用 venv 直接复用；否则逐个候选尝试 `python -m venv`，日志 `logs\venv-create.log`。
4. 运行：
   ```powershell
   venv\Scripts\python.exe -m pip install --disable-pip-version-check --no-input `
     ansys-fluent-core ansys-mapdl-core ansys-workbench-core
   ```
   输出写入 `logs\pip-install.log`；失败只 WARN，不影响 Workbench / Fluent 包装脚本。
5. 成功后运行 `python_api_check.py`，全部 import 通过才把 `pythonApi.verified` 置为 `true`。

## 常用选项

| 选项 | 用途 |
|---|---|
| `-SkipPython` | 完全跳过 venv 与 pip |
| `-SkipPip` | 只建/复用 venv，不安装、不校验 |
| `-BasePython "<python.exe>"` | 指定创建 venv 的解释器 |
| `-PipIndexUrl "<url>"` | pip 镜像源，例如 `https://pypi.tuna.tsinghua.edu.cn/simple` |
| `-WorkRoot "<ASCII路径>"` | 改了工作目录后，venv 位于 `<WorkRoot>\venv` |

## 版本兼容性（重要）

- **仅验证 ANSYS 2027 R1（v271）**：当前项目只支持并测试 2027 R1，其它 ANSYS 版本不支持，也不承诺兼容。
- **包版本不锁定**：部署脚本用 `pip install` 安装当前 Python 环境下最新的 `ansys-fluent-core`、`ansys-mapdl-core`、`ansys-workbench-core`，不会按 ANSYS 版本自动匹配。实测 2027 R1 + CPython 3.13 时导入通过的版本为 `ansys-fluent-core 0.45.1`、`ansys-mapdl-core 0.74.1`、`ansys-workbench-core 0.15.0`；之后 pip 装到更新版本时能否连接 2027 R1，需要以实际测试为准。
- **校验只到 import 级**：`python_api_check.py` 只确认包能导入，不代表 PyFluent / PyWorkbench 能启动并连接 Fluent / Workbench。首次使用请实际启动一次会话或求解验证。
- **PyMAPDL**：仅对安装并配置了 **Mechanical APDL** 组件的环境有效；**`import ansys.mapdl.core` 成功 ≠ 本机装了 MAPDL**（没有 `ansys\bin\winx64` 目录时不能求解）。启动时通常需要 `AWP_ROOT271`（包装/环境脚本已处理）。如果只用 Fluent / Workbench，这一项可直接忽略。
- **Python 版本**：推荐 Python 3.10+；ANSYS 2027 R1 自带 CPython 3.13 通常可用。
- 如需固定包版本，可在 venv 中手动 `pip install` 指定版本（例如 `ansys-fluent-core==<版本>`），并自行验证与 2027 R1 的连接。

## 离线/网络受限

- 仅配置 Workbench / Fluent：用 `-SkipPython`。
- 只想先准备 venv：用 `-SkipPip`。
- 网络慢或 pip 超时：用 `-PipIndexUrl` 换镜像源，或重跑部署脚本（会复用已有 venv 并重新 pip install）。
- 完全离线：在联网机器 `pip download` 准备 wheel，或把依赖复制到目标机后手动 `pip install --no-index --find-links <目录> ...`。直接拷贝整个 venv 不可靠（venv 绑定本机路径）。

## 手动兜底

不依赖部署脚本时：

```powershell
$env:AWP_ROOT271 = 'C:\Program Files\ANSYS Inc\v271'   # 按实际路径修改
$fl = "$env:AWP_ROOT271\fluent\ntbin\win64\fluent.exe"
$py = "$env:AWP_ROOT271\commonfiles\CPython\3_13\winx64\Release\python\python.exe"
```

## 下一步

- [许可证与组件判定](许可证与组件判定)
- [故障排查](故障排查)
- [配套 Agent Skill](配套-Skill)
