<#
.SYNOPSIS
    Portable ANSYS 2027 R1 (v271) automation interface setup (Windows).

.DESCRIPTION
    Detects an installed ANSYS 2027 R1 (v271) installation, sets user-level AWP_ROOT271 and
    ANSYSLMD_LICENSE_FILE environment variables, creates an ASCII work directory,
    generates portable Workbench / Fluent wrappers, and optionally prepares a Python
    virtual environment with PyFluent / PyMAPDL / PyWorkbench.

    Only ANSYS 2027 R1 (v271) is supported and verified; other ANSYS versions are not supported.

.PARAMETER License
    License spec, e.g. "1055@localhost" or "C:\path\to\license.lic".
    If omitted, an existing ANSYSLMD_LICENSE_FILE is reused.

.PARAMETER Versions
    Optional; only ANSYS 2027 R1 (code 271) is supported, e.g. -Versions 271 or -Versions "2027R1".
    Other versions are rejected.

.PARAMETER WorkRoot
    ASCII working directory. Default: %USERPROFILE%\ansys-auto

.PARAMETER BasePython
    Optional base python.exe used to create the virtual environment.

.PARAMETER PipIndexUrl
    Optional pip index URL (mirror), e.g. https://pypi.tuna.tsinghua.edu.cn/simple

.PARAMETER SkipPython
    Do not create a Python virtual environment or install Python API packages.

.PARAMETER SkipPip
    Create the virtual environment only; do not install/verify Python packages.

.PARAMETER SkipWrappers
    Do not write run_wb.ps1 / run_fluent.ps1 / ansys-env.ps1 wrappers.

.PARAMETER SmokeTest
    After setup, run a minimal Workbench batch smoke test on the default version.

.PARAMETER DryRun
    Detect ANSYS and print the plan without changing anything.

.EXAMPLE
    .\Setup-AnsysAuto.ps1 -License "1055@localhost" -SmokeTest

.EXAMPLE
    .\Setup-AnsysAuto.ps1 -Versions 2027R1 -PipIndexUrl "https://pypi.tuna.tsinghua.edu.cn/simple"
#>
[CmdletBinding()]
param(
    [string]$License = "",
    [string[]]$Versions = @(),
    [string]$WorkRoot = "",
    [string]$BasePython = "",
    [string]$PipIndexUrl = "",
    [switch]$SkipPython,
    [switch]$SkipPip,
    [switch]$SkipWrappers,
    [switch]$SmokeTest,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$ScriptVersion = '1.1.0'
$SupportedRange = 'ANSYS 2027 R1 (v271)'
$SupportedCode = '271'

# ============================================================================
# Logging helpers
# ============================================================================
$script:LogEntries = New-Object System.Collections.ArrayList

function Write-Log {
    param(
        [string]$Message,
        [ValidateSet('INFO', 'OK', 'WARN', 'ERROR', 'STEP')][string]$Level = 'INFO'
    )
    $ts = Get-Date -Format 'HH:mm:ss'
    $line = "[$ts] [$Level] $Message"
    $color = switch ($Level) {
        'OK'    { 'Green' }
        'WARN'  { 'Yellow' }
        'ERROR' { 'Red' }
        'STEP'  { 'Cyan' }
        default { 'Gray' }
    }
    Write-Host $line -ForegroundColor $color
    [void]$script:LogEntries.Add($line)
}

function Write-TextFile {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [AllowEmptyString()][string]$Content,
        [bool]$Bom = $true
    )
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    $enc = New-Object System.Text.UTF8Encoding($Bom)
    [System.IO.File]::WriteAllText($Path, $Content, $enc)
}

# ============================================================================
# Version helpers
# ============================================================================
function ConvertTo-VersionCode {
    param([string]$Version)
    if ([string]::IsNullOrWhiteSpace($Version)) { return $null }
    $v = ($Version.Trim().ToLowerInvariant() -replace '\s+', '')
    $v = $v -replace '^v', ''
    if ($v -match '^(\d{3})$') { return $Matches[1] }
    if ($v -match '^20(\d{2})r?([12])$') { return ($Matches[1] + $Matches[2]) }
    if ($v -match '^(\d{2})[.\-_]?r?([12])$') { return ($Matches[1] + $Matches[2]) }
    return $null
}

function Get-VersionLabel {
    param([string]$Code)
    if ($Code -match '^(\d{2})([12])$') {
        return ("20{0} R{1}" -f $Matches[1], $Matches[2])
    }
    return ("v{0}" -f $Code)
}

function Get-RootScore {
    param($Obj)
    $s = 0
    if ($Obj.fluent) { $s += 2 }
    if ($Obj.runwb2) { $s += 2 }
    if ($Obj.cpython) { $s += 1 }
    return $s
}

function Get-VersionObjectFromRoot {
    param([string]$Root)
    if ([string]::IsNullOrWhiteSpace($Root)) { return $null }
    $Root = $Root.Trim().Trim('"')
    try { $Root = [System.IO.Path]::GetFullPath($Root).TrimEnd('\') } catch { return $null }
    $leaf = Split-Path -Leaf $Root
    if ($leaf -notmatch '^v(\d{3})$') { return $null }

    $code = $Matches[1]
    $fluent = Join-Path $Root 'fluent\ntbin\win64\fluent.exe'
    $runwb2 = Join-Path $Root 'Framework\bin\Win64\RunWB2.exe'
    $hasFluent = Test-Path -LiteralPath $fluent -PathType Leaf
    $hasWb = Test-Path -LiteralPath $runwb2 -PathType Leaf
    if (-not ($hasFluent -or $hasWb)) { return $null }

    $cpython = ''
    foreach ($sub in @('commonfiles\CPython', 'CommonFiles\CPython')) {
        $cpRoot = Join-Path $Root $sub
        if (Test-Path -LiteralPath $cpRoot -PathType Container) {
            $py = Get-ChildItem -LiteralPath $cpRoot -Filter 'python.exe' -Recurse -File -ErrorAction SilentlyContinue |
                  Where-Object { $_.FullName -notmatch '\\(Scripts|Lib|venv|site-packages)\\' } |
                  Sort-Object @{ Expression = { $_.FullName.Length } } | Select-Object -First 1
            if ($py) { $cpython = $py.FullName; break }
        }
    }

    $mapdlDir = Join-Path $Root 'ansys\bin\winx64'
    $hasMapdl = Test-Path -LiteralPath $mapdlDir -PathType Container

    $fluentPath = ''
    if ($hasFluent) { $fluentPath = $fluent }
    $wbPath = ''
    if ($hasWb) { $wbPath = $runwb2 }
    $mapdlPath = ''
    if ($hasMapdl) { $mapdlPath = $mapdlDir }

    return [pscustomobject]@{
        code       = $code
        label      = (Get-VersionLabel -Code $code)
        awpRootVar = ('AWP_ROOT' + $code)
        root       = $Root
        fluent     = $fluentPath
        runwb2     = $wbPath
        cpython    = $cpython
        mapdlDir   = $mapdlPath
        source     = ''
    }
}

function Invoke-AnsysDetection {
    $byCode = @{}
    $pathRegex = [regex]'(?i)[A-Za-z]:\\(?:[^"''<>|*?\r\n;]+?\\)*v\d{3}'

    $tryAdd = {
        param([string]$Path, [string]$Source)
        $obj = Get-VersionObjectFromRoot -Root $Path
        if (-not $obj) { return }
        $obj.source = $Source
        if (-not $byCode.ContainsKey($obj.code)) {
            $byCode[$obj.code] = $obj
            return
        }
        $old = $byCode[$obj.code]
        if ((Get-RootScore -Obj $obj) -gt (Get-RootScore -Obj $old)) {
            $byCode[$obj.code] = $obj
        }
    }

    # 1) Environment variables AWP_ROOT###
    try {
        Get-ChildItem Env: -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^AWP_ROOT(\d{3})$' -and $_.Value } |
            ForEach-Object { & $tryAdd $_.Value ('env ' + $_.Name) }
    } catch {}

    # 2) ANSYS registry keys (scan string values for ...\vNNN)
    $regRoots = @(
        'HKLM:\SOFTWARE\ANSYS, Inc.',
        'HKLM:\SOFTWARE\WOW6432Node\ANSYS, Inc.',
        'HKCU:\SOFTWARE\ANSYS, Inc.',
        'HKCU:\SOFTWARE\WOW6432Node\ANSYS, Inc.'
    )
    foreach ($rk in $regRoots) {
        if (-not (Test-Path -LiteralPath $rk)) { continue }
        try {
            $keys = @()
            $keys += (Get-Item -LiteralPath $rk -ErrorAction SilentlyContinue)
            $keys += @(Get-ChildItem -LiteralPath $rk -Recurse -ErrorAction SilentlyContinue | Select-Object -First 2000)
            foreach ($k in $keys) {
                if (-not $k) { continue }
                try {
                    $item = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction SilentlyContinue
                    if (-not $item) { continue }
                    foreach ($prop in $item.PSObject.Properties) {
                        if ($prop.Value -is [string] -and $prop.Value) {
                            foreach ($m in $pathRegex.Matches($prop.Value)) {
                                & $tryAdd $m.Value ('registry')
                            }
                        }
                    }
                } catch {}
            }
        } catch {}
    }

    # 3) Uninstall registry entries mentioning ANSYS
    $uninstallRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($u in $uninstallRoots) {
        try {
            Get-ItemProperty -Path $u -ErrorAction SilentlyContinue |
                Where-Object { ($_.DisplayName -match 'ANSYS') -or ($_.Publisher -match 'ANSYS') -or ($_.PSChildName -match 'ANSYS') } |
                ForEach-Object {
                    foreach ($f in @($_.InstallLocation, $_.UninstallString, $_.DisplayIcon, $_.InstallSource)) {
                        if ($f -is [string] -and $f) {
                            foreach ($m in $pathRegex.Matches($f)) { & $tryAdd $m.Value ('uninstall registry') }
                        }
                    }
                }
        } catch {}
    }

    # 4) Disk scan of typical install locations
    $drives = @()
    try {
        $drives = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue |
                    Where-Object { $_.Root -match '^[A-Za-z]:\\$' -and (Test-Path -LiteralPath $_.Root) })
    } catch {}
    foreach ($d in $drives) {
        $bases = New-Object System.Collections.Generic.List[string]
        foreach ($rel in @('ANSYS Inc', 'Program Files\ANSYS Inc', 'Program Files (x86)\ANSYS Inc')) {
            $bases.Add((Join-Path $d.Root $rel))
        }
        try {
            Get-ChildItem -LiteralPath $d.Root -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match 'ANSYS' } |
                ForEach-Object {
                    $bases.Add($_.FullName)
                    $bases.Add((Join-Path $_.FullName 'ANSYS Inc'))
                }
        } catch {}
        foreach ($b in ($bases | Select-Object -Unique)) {
            if (-not (Test-Path -LiteralPath $b -PathType Container)) { continue }
            if ($b -match '\\v\d{3}$') { & $tryAdd $b 'disk scan'; continue }
            try {
                Get-ChildItem -LiteralPath $b -Directory -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -match '^v\d{3}$' } |
                    ForEach-Object { & $tryAdd $_.FullName 'disk scan' }
            } catch {}
        }
    }

    return @($byCode.Values | Sort-Object code)
}

# ============================================================================
# Python helpers
# ============================================================================
function Get-PythonInfo {
    param([string]$Exe)
    if ([string]::IsNullOrWhiteSpace($Exe) -or -not (Test-Path -LiteralPath $Exe -PathType Leaf)) { return $null }
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $Exe -c "import sys; print('%d.%d.%d' % sys.version_info[:3])" 2>$null
        $code = $LASTEXITCODE
    } catch {
        $code = 1
        $out = $null
    } finally {
        $ErrorActionPreference = $prev
    }
    if ($code -ne 0 -or -not $out) { return $null }
    $verText = ($out | Select-Object -First 1).ToString().Trim()
    if ($verText -notmatch '^(\d+)\.(\d+)\.(\d+)$') { return $null }
    return [pscustomobject]@{
        exe     = [System.IO.Path]::GetFullPath($Exe)
        version = $verText
        major   = [int]$Matches[1]
        minor   = [int]$Matches[2]
    }
}

function Find-PythonCandidates {
    param([object[]]$VersionObjects)
    $list = New-Object System.Collections.ArrayList
    $seen = @{}
    $add = {
        param([string]$Exe)
        if ([string]::IsNullOrWhiteSpace($Exe)) { return }
        try { $full = [System.IO.Path]::GetFullPath($Exe.Trim()) } catch { return }
        $key = $full.ToLowerInvariant()
        if ($seen.ContainsKey($key)) { return }
        $seen[$key] = $true
        [void]$list.Add($full)
    }

    foreach ($v in $VersionObjects) {
        if ($v.cpython) { & $add $v.cpython }
    }

    # py launcher
    try {
        $pyCmd = Get-Command py.exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($pyCmd) {
            $prev = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            $out = & $pyCmd.Source -3 -c "import sys; print(sys.executable)" 2>$null
            $code = $LASTEXITCODE
            $ErrorActionPreference = $prev
            if ($code -eq 0 -and $out) {
                & $add (($out | Select-Object -First 1).ToString().Trim())
            }
        }
    } catch {}

    # common system Python locations
    $patterns = @()
    if ($env:LOCALAPPDATA) { $patterns += (Join-Path $env:LOCALAPPDATA 'Programs\Python\Python3*\python.exe') }
    if ($env:ProgramFiles) { $patterns += (Join-Path $env:ProgramFiles 'Python3*\python.exe') }
    if (${env:ProgramFiles(x86)}) { $patterns += (Join-Path ${env:ProgramFiles(x86)} 'Python3*\python.exe') }
    $patterns += 'C:\Python3*\python.exe'
    foreach ($pat in $patterns) {
        try {
            Get-ChildItem -Path $pat -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq 'python.exe' } |
                ForEach-Object { & $add $_.FullName }
        } catch {}
    }

    # python on PATH (skip WindowsApps store stubs)
    try {
        Get-Command python.exe -All -ErrorAction SilentlyContinue |
            Where-Object { $_.Source -and ($_.Source -notmatch 'WindowsApps') } |
            ForEach-Object { & $add $_.Source }
    } catch {}

    return $list
}

# ============================================================================
# Embedded templates written to the work directory
# ============================================================================
$CommonModuleTemplate = @'
# AnsysAuto.Common.ps1 - shared helper for portable ANSYS automation wrappers
$script:AnsysAutoRoot = $PSScriptRoot
if (-not $script:AnsysAutoRoot) { $script:AnsysAutoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
$script:AnsysAutoConfigPath = Join-Path $script:AnsysAutoRoot 'config.json'

function Get-AnsysAutoConfig {
    if (-not (Test-Path -LiteralPath $script:AnsysAutoConfigPath -PathType Leaf)) {
        throw "AnsysAuto config not found: $script:AnsysAutoConfigPath. Run Setup-AnsysAuto.ps1 first."
    }
    $raw = Get-Content -LiteralPath $script:AnsysAutoConfigPath -Raw -Encoding UTF8
    return ($raw | ConvertFrom-Json)
}

function ConvertTo-AnsysVersionCode {
    param([Parameter(Mandatory = $true)][string]$Version)
    $v = ($Version.Trim().ToLowerInvariant() -replace '\s+', '')
    $v = $v -replace '^v', ''
    if ($v -match '^(\d{3})$') { return $Matches[1] }
    if ($v -match '^20(\d{2})r?([12])$') { return ($Matches[1] + $Matches[2]) }
    if ($v -match '^(\d{2})[.\-_]?r?([12])$') { return ($Matches[1] + $Matches[2]) }
    throw "Unrecognized ANSYS version '$Version'. Use forms like 271, v271, 27.1 or 2027R1."
}

function Resolve-AnsysVersion {
    param([string]$Version = '')
    $cfg = Get-AnsysAutoConfig
    $requested = $Version
    if ([string]::IsNullOrWhiteSpace($requested)) { $requested = $env:ANSYS_AUTO_VERSION }
    if ([string]::IsNullOrWhiteSpace($requested)) { $requested = [string]$cfg.defaultVersion }
    $code = ConvertTo-AnsysVersionCode -Version $requested
    $ver = @($cfg.versions | Where-Object { [string]$_.code -eq $code }) | Select-Object -First 1
    if (-not $ver) {
        $avail = (@($cfg.versions | ForEach-Object { "$($_.code) ($($_.label))" }) -join ', ')
        throw "ANSYS version '$requested' (code $code) is not configured. Available: $avail"
    }
    if ($ver.awpRootVar -and $ver.root) {
        [Environment]::SetEnvironmentVariable([string]$ver.awpRootVar, [string]$ver.root, 'Process')
    }
    if ($cfg.license) {
        [Environment]::SetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', [string]$cfg.license, 'Process')
    }
    if ($cfg.pythonApi -and $cfg.pythonApi.venvPython) {
        [Environment]::SetEnvironmentVariable('ANSYS_AUTO_PYTHON', [string]$cfg.pythonApi.venvPython, 'Process')
    }
    return $ver
}
'@

$RunWbTemplate = @'
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Script,
    [string]$Project = '',
    [string]$LogFile = '',
    [string]$Version = ''
)
# Portable wrapper for ANSYS Workbench batch scripts.
# Usage:
#   .\run_wb.ps1 -Script .\job.py [-Project .\model.wbpj] [-Version 2027R1] [-LogFile .\job.log]
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'AnsysAuto.Common.ps1')
try {
    $ver = Resolve-AnsysVersion -Version $Version
    if (-not $ver.runwb2 -or -not (Test-Path -LiteralPath $ver.runwb2 -PathType Leaf)) {
        throw ("RunWB2.exe not found for ANSYS {0}: {1}" -f $ver.label, $ver.runwb2)
    }
    if (-not (Test-Path -LiteralPath $Script -PathType Leaf)) { throw "Script file not found: $Script" }
    $scriptFull = (Resolve-Path -LiteralPath $Script).Path
    if (-not $LogFile) { $LogFile = [System.IO.Path]::ChangeExtension($scriptFull, '.log') }
    $LogFile = [System.IO.Path]::GetFullPath($LogFile)
    $logDir = Split-Path -Parent $LogFile
    if ($logDir -and -not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

    $cmdLine = '"' + $ver.runwb2 + '" -B'
    if ($Project) {
        if (-not (Test-Path -LiteralPath $Project -PathType Leaf)) { throw "Project file not found: $Project" }
        $projFull = (Resolve-Path -LiteralPath $Project).Path
        $cmdLine += ' -F "' + $projFull + '"'
    }
    $cmdLine += ' -R "' + $scriptFull + '" > "' + $LogFile + '" 2>&1'

    Write-Host ("[run_wb] ANSYS {0}; RunWB2 -B -R {1}" -f $ver.label, $scriptFull)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    cmd /c $cmdLine
    $code = $LASTEXITCODE
    $sw.Stop()
    Write-Host ("[run_wb] ExitCode={0}, elapsed {1:N1}s, log: {2}" -f $code, $sw.Elapsed.TotalSeconds, $LogFile)
    exit $code
} catch {
    Write-Host ("[run_wb] ERROR: " + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
'@

$RunFluentTemplate = @'
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Journal,
    [ValidateSet('batch', 'gui')][string]$Mode = 'batch',
    [ValidateSet('2d', '2ddp', '3d', '3ddp')][string]$Dimension = '3ddp',
    [int]$Threads = 1,
    [string]$LogFile = '',
    [string]$Version = '',
    [string[]]$ExtraArgs = @()
)
# Portable wrapper for ANSYS Fluent journals.
# Usage:
#   .\run_fluent.ps1 -Journal .\job.jou [-Mode batch|gui] [-Dimension 3ddp] [-Threads 1] [-Version 2027R1]
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'AnsysAuto.Common.ps1')
try {
    $ver = Resolve-AnsysVersion -Version $Version
    if (-not $ver.fluent -or -not (Test-Path -LiteralPath $ver.fluent -PathType Leaf)) {
        throw ("fluent.exe not found for ANSYS {0}: {1}" -f $ver.label, $ver.fluent)
    }
    if (-not (Test-Path -LiteralPath $Journal -PathType Leaf)) { throw "Journal file not found: $Journal" }
    $journalFull = (Resolve-Path -LiteralPath $Journal).Path

    $argList = @($Dimension, ("-t{0}" -f $Threads))
    if ($Mode -eq 'batch') { $argList += @('-gu', '-driver', 'null') }
    $argList += @('-i', $journalFull)
    if ($ExtraArgs -and $ExtraArgs.Count -gt 0) { $argList += $ExtraArgs }

    if ($Mode -eq 'gui') {
        $quotedArgs = @()
        foreach ($a in $argList) {
            if ($a -match '\s') { $quotedArgs += ('"' + $a + '"') } else { $quotedArgs += $a }
        }
        $p = Start-Process -FilePath $ver.fluent -ArgumentList $quotedArgs -PassThru
        Write-Host ("[run_fluent] GUI started: PID={0}, ANSYS {1}, journal={2}" -f $p.Id, $ver.label, $journalFull)
        exit 0
    }

    if (-not $LogFile) { $LogFile = [System.IO.Path]::ChangeExtension($journalFull, '.log') }
    $LogFile = [System.IO.Path]::GetFullPath($LogFile)
    $logDir = Split-Path -Parent $LogFile
    if ($logDir -and -not (Test-Path -LiteralPath $logDir)) { New-Item -ItemType Directory -Path $logDir -Force | Out-Null }

    $quoted = @()
    foreach ($a in $argList) {
        if ($a -match '\s') { $quoted += ('"' + $a + '"') } else { $quoted += $a }
    }
    $cmdLine = ('"' + $ver.fluent + '" ' + ($quoted -join ' ') + ' > "' + $LogFile + '" 2>&1')

    Write-Host ("[run_fluent] ANSYS {0}; Fluent {1} -t{2} -gu -driver null -i {3}" -f $ver.label, $Dimension, $Threads, $journalFull)
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    cmd /c $cmdLine
    $code = $LASTEXITCODE
    $sw.Stop()
    Write-Host ("[run_fluent] ExitCode={0}, elapsed {1:N1}s, log: {2}" -f $code, $sw.Elapsed.TotalSeconds, $LogFile)
    exit $code
} catch {
    Write-Host ("[run_fluent] ERROR: " + $_.Exception.Message) -ForegroundColor Red
    exit 1
}
'@

$EnvScriptTemplate = @'
# Dot-source this file to load the AnsysAuto environment into the current PowerShell session:
#   . "$HOME\ansys-auto\ansys-env.ps1"
. (Join-Path $PSScriptRoot 'AnsysAuto.Common.ps1')
$cfg = Get-AnsysAutoConfig
foreach ($v in $cfg.versions) {
    if ($v.awpRootVar -and $v.root) {
        [Environment]::SetEnvironmentVariable([string]$v.awpRootVar, [string]$v.root, 'Process')
    }
}
if ($cfg.license) { [Environment]::SetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', [string]$cfg.license, 'Process') }
if ($cfg.pythonApi -and $cfg.pythonApi.venvPython) { [Environment]::SetEnvironmentVariable('ANSYS_AUTO_PYTHON', [string]$cfg.pythonApi.venvPython, 'Process') }
Write-Host ("[ansys-env] versions: {0}; default: {1}; python: {2}" -f @($cfg.versions).Count, $cfg.defaultVersion, $cfg.pythonApi.venvPython)
Write-Host ("[ansys-env] wrappers directory: {0}" -f $PSScriptRoot)
'@

$PythonCheckTemplate = @'
"""Verify the ANSYS Python automation packages installed in the AnsysAuto venv."""
import importlib
import importlib.metadata as md

PACKAGES = [
    ("ansys-fluent-core", "ansys.fluent.core"),
    ("ansys-mapdl-core", "ansys.mapdl.core"),
    ("ansys-workbench-core", "ansys.workbench.core"),
]

ok = True
for dist, module in PACKAGES:
    try:
        ver = md.version(dist)
    except md.PackageNotFoundError:
        ver = "NOT INSTALLED"
    try:
        importlib.import_module(module)
        status = "import OK"
    except Exception as exc:
        status = "import FAILED: %s: %s" % (type(exc).__name__, exc)
        ok = False
    if ver == "NOT INSTALLED":
        ok = False
    print("%-24s %-14s %s" % (dist, ver, status))
raise SystemExit(0 if ok else 2)
'@

$QuickStartTemplate = @'
AnsysAuto 工作目录（由 Setup-AnsysAuto.ps1 生成）
====================================================

1. 加载环境到当前 PowerShell 会话
   . .\ansys-env.ps1

2. Workbench / Mechanical 批处理
   .\run_wb.ps1 -Script .\job.py
   .\run_wb.ps1 -Script .\job.py -Project .\model.wbpj -Version 2027R1 -LogFile .\job.log

3. Fluent journal
   .\run_fluent.ps1 -Journal .\job.jou                         # 无头批处理 (默认)
   .\run_fluent.ps1 -Journal .\job.jou -Mode gui               # 交互 GUI
   .\run_fluent.ps1 -Journal .\job.jou -Dimension 2ddp -Threads 2 -Version 2027R1

4. Python API (PyFluent / PyMAPDL / PyWorkbench)
   .\venv\Scripts\python.exe .\python_api_check.py
   .\venv\Scripts\python.exe 你的脚本.py

5. 查看配置
   config.json    ANSYS 2027 R1 路径、许可证、默认版本
   logs\          安装报告与 pip 日志

说明：
- run_wb.ps1 / run_fluent.ps1 默认使用 config.json 中的 defaultVersion（当前为 271）。
- -Version 可写 271、v271、27.1、2027R1、2027 R1 等；当前仅支持 ANSYS 2027 R1。
- 当前仅支持 ANSYS 2027 R1 (v271)，对应环境变量 AWP_ROOT271；其它版本暂不支持。
- Python API 仅在 ANSYS 2027 R1 上验证；包默认安装最新版本且只做 import 校验，实际连接能力取决于包版本与许可证。
- PyMAPDL 只对已安装 Mechanical APDL 组件的环境有效。
'@

# ============================================================================
# Main
# ============================================================================
$exitCode = 0
$logPath = ''
$transcript = $null

try {
    Write-Log "ANSYS 自动化接口一键配置 v$ScriptVersion（支持 $SupportedRange）" 'STEP'
    Write-Log ("计算机: {0}; 用户: {1}; PowerShell: {2}" -f $env:COMPUTERNAME, $env:USERNAME, $PSVersionTable.PSVersion.ToString())

    if ($PSVersionTable.PSVersion.Major -lt 3) {
        throw "需要 PowerShell 3.0 及以上版本。"
    }

    # ---- Resolve work root ----
    if ([string]::IsNullOrWhiteSpace($WorkRoot)) {
        $WorkRoot = Join-Path $env:USERPROFILE 'ansys-auto'
    }
    $WorkRoot = [System.IO.Path]::GetFullPath($WorkRoot).TrimEnd('\')
    if ($WorkRoot -notmatch '^[\x20-\x7E]+$') {
        Write-Log "工作目录包含非 ASCII 字符，ANSYS 自动化可能不稳定: $WorkRoot" 'WARN'
    }

    # ---- Detect ANSYS ----
    Write-Log "正在探测 ANSYS 安装（环境变量 / 注册表 / 卸载信息 / 磁盘常见路径）..." 'STEP'
    $all = @(Invoke-AnsysDetection)
    if ($all.Count -eq 0) {
        throw "未找到可用的 ANSYS 安装（需要包含 fluent.exe 或 RunWB2.exe 的 v### 目录）。"
    }
    foreach ($v in $all) {
        Write-Log ("发现 ANSYS {0} (v{1}) -> {2} [来源: {3}]" -f $v.label, $v.code, $v.root, $v.source)
        if (-not $v.fluent) { Write-Log ("  {0}: 未找到 Fluent (fluent.exe)" -f $v.label) 'WARN' }
        if (-not $v.runwb2) { Write-Log ("  {0}: 未找到 Workbench (RunWB2.exe)" -f $v.label) 'WARN' }
    }

    # ---- Keep only the supported version (ANSYS 2027 R1 / v271) ----
    $ignored = @($all | Where-Object { $_.code -ne $SupportedCode })
    if ($ignored.Count -gt 0) {
        $ignoredDesc = ($ignored | ForEach-Object { "{0} (v{1})" -f $_.label, $_.code }) -join ', '
        Write-Log ("检测到其它 ANSYS 版本: {0}；当前仅支持 ANSYS 2027 R1 (v271)，已忽略（其它版本未验证、不保证兼容）。" -f $ignoredDesc) 'WARN'
    }
    $all = @($all | Where-Object { $_.code -eq $SupportedCode })
    if ($all.Count -eq 0) {
        throw "未找到受支持的 ANSYS 2027 R1 (v271)。当前版本仅支持 ANSYS 2027 R1 (v271)，其它版本暂不支持。"
    }

    # ---- Optional version filter ----
    $selected = $all
    if ($Versions -and $Versions.Count -gt 0) {
        $wanted = @()
        foreach ($req in $Versions) {
            foreach ($part in ($req -split '[,;]')) {
                $p = $part.Trim()
                if (-not $p) { continue }
                $c = ConvertTo-VersionCode -Version $p
                if (-not $c) { throw "无法识别的版本参数: '$p'（示例: 271 或 2027R1）" }
                if ($c -ne $SupportedCode) {
                    throw ("当前版本仅支持 ANSYS 2027 R1 (v271)，不支持指定的版本 '{0}' (v{1})。" -f $p, $c)
                }
                $wanted += $c
            }
        }
        $wanted = @($wanted | Select-Object -Unique)
        $selected = @($all | Where-Object { $wanted -contains $_.code })
        foreach ($c in $wanted) {
            if (-not ($all | Where-Object { $_.code -eq $c })) {
                Write-Log ("指定的版本 v{0} 在本机未找到，已跳过。" -f $c) 'WARN'
            }
        }
        if ($selected.Count -eq 0) {
            throw ("指定的版本在本机均未找到: {0}" -f ($wanted -join ', '))
        }
    }
    $defaultVer = @($selected | Sort-Object code | Select-Object -Last 1)[0]
    $defaultCode = $defaultVer.code
    Write-Log ("将配置 {0} 个版本；默认版本: {1} (v{2})" -f $selected.Count, $defaultVer.label, $defaultCode) 'OK'

    # ---- Resolve license ----
    $licenseEffective = $License
    $licenseSource = ''
    if (-not [string]::IsNullOrWhiteSpace($licenseEffective)) {
        $licenseEffective = $licenseEffective.Trim()
        $licenseSource = '参数 -License'
    } else {
        foreach ($scope in @('Process', 'User', 'Machine')) {
            $val = [Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', $scope)
            if (-not [string]::IsNullOrWhiteSpace($val)) {
                $licenseEffective = $val.Trim()
                $licenseSource = "已有环境变量 ($scope)"
                break
            }
        }
    }
    if ($licenseEffective) {
        Write-Log ("许可证设置: {0} [来源: {1}]" -f $licenseEffective, $licenseSource)
    } else {
        Write-Log "未提供 -License，且系统未设置 ANSYSLMD_LICENSE_FILE。若本机没有其它授权方式（如 Ansys License Utility 配置），ANSYS 可能无法启动。" 'WARN'
    }

    # ---- Dry run ----
    if ($DryRun) {
        Write-Log "DryRun 模式：仅显示探测结果，不做任何修改。" 'STEP'
        $selected | Select-Object code, label, root, fluent, runwb2, cpython, mapdlDir |
            Format-Table -AutoSize | Out-String -Width 4096 | Write-Host
        Write-Log ("工作目录将为: {0}" -f $WorkRoot)
        exit 0
    }

    # ---- Create work directories ----
    $dirs = @(
        $WorkRoot,
        (Join-Path $WorkRoot 'logs'),
        (Join-Path $WorkRoot 'work\wb'),
        (Join-Path $WorkRoot 'work\fluent'),
        (Join-Path $WorkRoot 'examples')
    )
    foreach ($d in $dirs) {
        if (-not (Test-Path -LiteralPath $d -PathType Container)) {
            New-Item -ItemType Directory -Path $d -Force | Out-Null
        }
    }

    # ---- Start transcript-like report ----
    $logPath = Join-Path $WorkRoot ("logs\setup-report-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    try {
        $transcript = Start-Transcript -Path $logPath -Force -ErrorAction Stop
    } catch {
        $transcript = $null
    }

    # ---- Set environment variables ----
    Write-Log "配置用户级环境变量..." 'STEP'
    foreach ($v in $selected) {
        $old = [Environment]::GetEnvironmentVariable($v.awpRootVar, 'User')
        [Environment]::SetEnvironmentVariable($v.awpRootVar, $v.root, 'User')
        [Environment]::SetEnvironmentVariable($v.awpRootVar, $v.root, 'Process')
        if ($old -ne $v.root) {
            Write-Log ("  {0}: '{1}' -> '{2}'" -f $v.awpRootVar, $old, $v.root) 'OK'
        } else {
            Write-Log ("  {0} 已正确: {1}" -f $v.awpRootVar, $v.root) 'OK'
        }
    }
    if ($licenseSource -eq '参数 -License') {
        $oldLic = [Environment]::GetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', 'User')
        [Environment]::SetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', $licenseEffective, 'User')
        [Environment]::SetEnvironmentVariable('ANSYSLMD_LICENSE_FILE', $licenseEffective, 'Process')
        if ($oldLic -ne $licenseEffective) {
            Write-Log ("  ANSYSLMD_LICENSE_FILE: '{0}' -> '{1}'" -f $oldLic, $licenseEffective) 'OK'
        } else {
            Write-Log ("  ANSYSLMD_LICENSE_FILE 已正确: {0}" -f $licenseEffective) 'OK'
        }
    }

    # ---- Write common module and wrappers ----
    $commonPath = Join-Path $WorkRoot 'AnsysAuto.Common.ps1'
    $runWbPath = Join-Path $WorkRoot 'run_wb.ps1'
    $runFluentPath = Join-Path $WorkRoot 'run_fluent.ps1'
    $envScriptPath = Join-Path $WorkRoot 'ansys-env.ps1'
    $checkPath = Join-Path $WorkRoot 'python_api_check.py'

    if (-not $SkipWrappers) {
        Write-Log "生成便携包装脚本..." 'STEP'
        Write-TextFile -Path $commonPath -Content $CommonModuleTemplate -Bom $true
        Write-TextFile -Path $runWbPath -Content $RunWbTemplate -Bom $true
        Write-TextFile -Path $runFluentPath -Content $RunFluentTemplate -Bom $true
        Write-TextFile -Path $envScriptPath -Content $EnvScriptTemplate -Bom $true
        Write-Log ("  {0}" -f $runWbPath) 'OK'
        Write-Log ("  {0}" -f $runFluentPath) 'OK'
        Write-Log ("  {0}" -f $envScriptPath) 'OK'
    } else {
        Write-Log "已跳过包装脚本生成 (-SkipWrappers)。"
    }
    Write-TextFile -Path $checkPath -Content $PythonCheckTemplate -Bom $false
    Write-TextFile -Path (Join-Path $WorkRoot 'QuickStart.txt') -Content $QuickStartTemplate -Bom $true

    # ---- Python API environment ----
    $venvDir = Join-Path $WorkRoot 'venv'
    $venvPy = Join-Path $venvDir 'Scripts\python.exe'
    $baseUsed = ''
    $pipOk = $false
    $pipSkipped = $false
    $pyCheckOk = $false
    $venvOk = (Test-Path -LiteralPath $venvPy -PathType Leaf)

    if ($SkipPython) {
        Write-Log "已跳过 Python API 环境配置 (-SkipPython)。"
    } else {
        Write-Log "配置 Python API 环境（PyFluent / PyMAPDL / PyWorkbench）..." 'STEP'
        if ($venvOk) {
            $vi = Get-PythonInfo -Exe $venvPy
            if ($vi) {
                $baseUsed = "已有 venv (Python $($vi.version))"
                Write-Log ("  复用已有虚拟环境: {0}" -f $venvDir) 'OK'
            } else {
                Write-Log "  已有 venv 无法运行，将重新创建。" 'WARN'
                $venvOk = $false
            }
        }
        if (-not $venvOk) {
            $candidates = @()
            if (-not [string]::IsNullOrWhiteSpace($BasePython)) {
                $bi = Get-PythonInfo -Exe $BasePython
                if ($bi) { $candidates = @($bi) }
                else { Write-Log ("  指定的 -BasePython 无效: {0}" -f $BasePython) 'WARN' }
            } else {
                $rawCands = @(Find-PythonCandidates -VersionObjects $selected)
                $infos = @()
                foreach ($c in $rawCands) {
                    $pi = Get-PythonInfo -Exe $c
                    if ($pi -and $pi.major -eq 3 -and $pi.minor -ge 9) { $infos += $pi }
                }
                $candidates = @($infos | Sort-Object @{Expression = { if ($_.minor -ge 10) { 1 } else { 0 } }; Descending = $true }, @{Expression = { $_.minor }; Descending = $true }, @{Expression = { $_.version }; Descending = $true })
            }

            if ($candidates.Count -eq 0) {
                Write-Log "  未找到可用的 Python 3.9+（ANSYS 自带 CPython 或系统 Python）。跳过 Python API 环境。" 'WARN'
            } else {
                $venvLog = Join-Path $WorkRoot 'logs\venv-create.log'
                foreach ($ci in $candidates) {
                    Write-Log ("  尝试用 Python {0} ({1}) 创建 venv..." -f $ci.version, $ci.exe)
                    if (Test-Path -LiteralPath $venvDir) {
                        try { Remove-Item -LiteralPath $venvDir -Recurse -Force -ErrorAction SilentlyContinue } catch {}
                    }
                    $prev = $ErrorActionPreference
                    $ErrorActionPreference = 'Continue'
                    & $ci.exe -m venv $venvDir *> $venvLog
                    $vcode = $LASTEXITCODE
                    $ErrorActionPreference = $prev
                    if ($vcode -eq 0 -and (Test-Path -LiteralPath $venvPy -PathType Leaf)) {
                        $venvOk = $true
                        $baseUsed = ("{0} (Python {1})" -f $ci.exe, $ci.version)
                        Write-Log ("  venv 创建成功: {0} <- {1}" -f $venvDir, $baseUsed) 'OK'
                        break
                    } else {
                        Write-Log ("  使用 {0} 创建 venv 失败 (ExitCode={1})，详见 {2}" -f $ci.exe, $vcode, $venvLog) 'WARN'
                    }
                }
            }
        }

        if ($venvOk -and $SkipPip) {
            $pipSkipped = $true
            Write-Log "已跳过 pip 安装 (-SkipPip)。" 'INFO'
        } elseif ($venvOk) {
            Write-Log "  pip 安装 ansys-fluent-core / ansys-mapdl-core / ansys-workbench-core（可能需要几分钟，取决于网络）..." 'STEP'
            $pipLog = Join-Path $WorkRoot 'logs\pip-install.log'
            $pipArgs = @('-m', 'pip', 'install', '--disable-pip-version-check', '--no-input')
            if ($PipIndexUrl) { $pipArgs += @('-i', $PipIndexUrl) }
            $pipArgs += @('ansys-fluent-core', 'ansys-mapdl-core', 'ansys-workbench-core')
            $prev = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            & $venvPy @pipArgs *> $pipLog
            $pipCode = $LASTEXITCODE
            $ErrorActionPreference = $prev
            if ($pipCode -eq 0) {
                $pipOk = $true
                Write-Log "  pip 安装完成（日志: $pipLog）" 'OK'
            } else {
                Write-Log ("  pip 安装失败 (ExitCode={0})，详见 {1}。可稍后重试或使用 -PipIndexUrl 指定镜像源。" -f $pipCode, $pipLog) 'WARN'
                try { Get-Content -LiteralPath $pipLog -Tail 15 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host ("    | " + $_) -ForegroundColor DarkYellow } } catch {}
            }

            if ($pipOk) {
                Write-Log "  校验 Python 包导入..." 'INFO'
                $prev = $ErrorActionPreference
                $ErrorActionPreference = 'Continue'
                $checkLines = @(& $venvPy $checkPath 2>&1 | ForEach-Object { $_.ToString() })
                $checkCode = $LASTEXITCODE
                $ErrorActionPreference = $prev
                foreach ($ln in $checkLines) { Write-Host ("    " + $ln) }
                if ($checkCode -eq 0) {
                    $pyCheckOk = $true
                    Write-Log "  Python API 包校验通过。" 'OK'
                } else {
                    $pyCheckOk = $false
                    Write-Log "  部分 Python 包导入失败（安装可能不完整，或与当前 Python/系统不兼容）。" 'WARN'
                }
            }
        } else {
            Write-Log "  Python API 环境未就绪。" 'WARN'
        }
    }

    # ---- Write config.json ----
    $cfgObj = [ordered]@{
        schema           = 1
        generator        = 'Setup-AnsysAuto.ps1'
        generatorVersion = $ScriptVersion
        generatedAt      = (Get-Date).ToString('s')
        host             = $env:COMPUTERNAME
        workRoot         = $WorkRoot
        license          = $licenseEffective
        defaultVersion   = $defaultCode
        versions         = @($selected | ForEach-Object {
            [ordered]@{
                code       = $_.code
                label      = $_.label
                awpRootVar = $_.awpRootVar
                root       = $_.root
                fluent     = $_.fluent
                runwb2     = $_.runwb2
                cpython    = $_.cpython
                mapdlDir   = $_.mapdlDir
                source     = $_.source
            }
        })
        wrappers         = [ordered]@{
            wb     = $runWbPath
            fluent = $runFluentPath
            env    = $envScriptPath
            common = $commonPath
        }
        pythonApi        = [ordered]@{
            venv         = $venvDir
            venvPython   = $venvPy
            basePython   = $baseUsed
            exists       = [bool](Test-Path -LiteralPath $venvPy -PathType Leaf)
            pipSkipped   = [bool]$pipSkipped
            pipInstalled = [bool]$pipOk
            verified     = [bool]$pyCheckOk
            checkScript  = $checkPath
        }
        notes            = @(
            '当前仅支持并验证 ANSYS 2027 R1 (v271)；其它 ANSYS 版本不保证兼容。',
            'Python API 包由 pip 安装当前可用的最新版本，脚本只做 import 校验，不代表能与 Fluent/Workbench 建立连接。',
            'PyMAPDL 只对已安装 Mechanical APDL 组件的环境有效。',
            '环境变量为当前用户级设置；新开的终端会自动生效，当前终端可 dot-source ansys-env.ps1。'
        )
    }
    $cfgPath = Join-Path $WorkRoot 'config.json'
    Write-TextFile -Path $cfgPath -Content ($cfgObj | ConvertTo-Json -Depth 8) -Bom $false
    Write-Log ("已写入配置: {0}" -f $cfgPath) 'OK'

    # ---- Optional Workbench smoke test ----
    $smokeOk = $null
    if ($SmokeTest) {
        if ($SkipWrappers) {
            Write-Log "已跳过冒烟测试（-SkipWrappers 未生成 run_wb.ps1）。" 'WARN'
        } else {
            Write-Log ("运行 Workbench 批处理冒烟测试（默认版本 {0}）..." -f $defaultVer.label) 'STEP'
            $smokePy = Join-Path $WorkRoot ("examples\wb_smoke_{0}.py" -f $defaultCode)
            $smokeOut = Join-Path $WorkRoot ("logs\wb_smoke_{0}.txt" -f $defaultCode)
            $smokeLog = Join-Path $WorkRoot ("logs\wb_smoke_{0}.log" -f $defaultCode)
            if (Test-Path -LiteralPath $smokeOut) { Remove-Item -LiteralPath $smokeOut -Force -ErrorAction SilentlyContinue }
            $wbScriptVer = $defaultCode.Substring(0, 2) + '.' + $defaultCode.Substring(2, 1)
            $smokeContent = @(
                '# Workbench batch smoke test generated by Setup-AnsysAuto.ps1',
                ('SetScriptVersion(Version="{0}")' -f $wbScriptVer),
                ('out = r"{0}"' -f $smokeOut),
                'f = open(out, "w")',
                'f.write("ok")',
                'f.close()'
            ) -join "`r`n"
            Write-TextFile -Path $smokePy -Content $smokeContent -Bom $false
            & $runWbPath -Script $smokePy -LogFile $smokeLog -Version $defaultCode
            $wbCode = $LASTEXITCODE
            if ($wbCode -eq 0 -and (Test-Path -LiteralPath $smokeOut)) {
                $smokeOk = $true
                Write-Log ("Workbench 冒烟测试通过（日志: {0}）" -f $smokeLog) 'OK'
            } else {
                $smokeOk = $false
                Write-Log ("Workbench 冒烟测试未通过 (ExitCode={0})，请检查 {1}（常见原因: 许可证服务不可用）。" -f $wbCode, $smokeLog) 'WARN'
            }
        }
    }

    # ---- Summary ----
    Write-Log "================ 配置汇总 ================" 'STEP'
    $selected | Select-Object code, label, root, awpRootVar |
        Format-Table -AutoSize | Out-String -Width 4096 | ForEach-Object { Write-Host $_ }
    Write-Log ("默认版本: {0} (v{1})" -f $defaultVer.label, $defaultCode)
    Write-Log ("工作目录: {0}" -f $WorkRoot)
    Write-Log ("许可证: {0}" -f $(if ($licenseEffective) { $licenseEffective } else { '(未设置)' }))
    if (-not $SkipWrappers) {
        Write-Log ("Workbench 包装: {0}" -f $runWbPath)
        Write-Log ("Fluent 包装:    {0}" -f $runFluentPath)
        Write-Log ("环境加载脚本:   {0}" -f $envScriptPath)
    }
    if ($SkipPython) {
        Write-Log "Python API: 已跳过 (-SkipPython)"
    } elseif (-not (Test-Path -LiteralPath $venvPy -PathType Leaf)) {
        Write-Log "Python API: 未创建 venv（未找到可用的 Python 3.9+ 或创建失败）" 'WARN'
    } elseif ($pipSkipped) {
        Write-Log ("Python API: venv 已就绪 ({0})；pip 安装已跳过" -f $venvDir)
    } elseif ($pipOk -and $pyCheckOk) {
        Write-Log ("Python API: 已安装并校验通过 ({0})" -f $venvPy) 'OK'
    } elseif ($pipOk) {
        Write-Log ("Python API: pip 安装完成但导入校验未通过 ({0})" -f $venvPy) 'WARN'
    } else {
        Write-Log ("Python API: venv 已就绪 ({0})，但 pip 安装失败；可重试或指定 -PipIndexUrl" -f $venvPy) 'WARN'
    }
    if ($null -ne $smokeOk) { Write-Log ("Workbench 冒烟测试: {0}" -f $(if ($smokeOk) { '通过' } else { '未通过' })) }
    Write-Log ("配置报告: {0}" -f $logPath) 'OK'
    Write-Log "下一步: 打开新的 PowerShell 窗口，或执行  . '$envScriptPath'  加载环境。" 'INFO'
    Write-Log "完成。" 'OK'
}
catch {
    $exitCode = 1
    Write-Log ("失败: " + $_.Exception.Message) 'ERROR'
    if ($_.ScriptStackTrace) { Write-Host $_.ScriptStackTrace -ForegroundColor DarkRed }
}
finally {
    if ($transcript) {
        try { Stop-Transcript | Out-Null } catch {}
    }
    # Ensure the log exists even when Start-Transcript failed or DryRun was used.
    if (-not $logPath -and $WorkRoot -and -not $DryRun) {
        try {
            $logDir = Join-Path $WorkRoot 'logs'
            if (Test-Path -LiteralPath $logDir -PathType Container) {
                $logPath = Join-Path $logDir ("setup-report-{0}.log" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
            }
        } catch {}
    }
    if ($logPath -and (Test-Path -LiteralPath (Split-Path -Parent $logPath) -PathType Container) -and $exitCode -ne 0) {
        try { Add-Content -LiteralPath $logPath -Value (($script:LogEntries | Select-Object -Last 20) -join "`r`n") -Encoding UTF8 } catch {}
    }
}
exit $exitCode
