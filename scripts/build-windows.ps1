# build-windows.ps1 — 一键在 Windows 上构建并打包一个自包含、双击即跑的产物。
#
# 自动完成：
#   1) 在 %USERPROFILE%\.cache\gdei-toolchain 部署便携工具链
#      （embeddable Python，再用 pip 装 cmake / ninja / aqtinstall，如已存在则跳过）；
#   2) 优先复用本地已有的 Qt6 (MinGW) 与 MinGW 编译器；
#      缺失时回退：Qt 走 aqtinstall，编译器走 MSYS2 (tuna 镜像，速度快)；
#   3) CMake 配置 + Ninja 编译；
#   4) CMake 配置 + Ninja 编译（编译树保持干净，不在树内部署运行库）；
#   5) 调用 deploy.ps1：exe 复制到暂存目录，对暂存副本跑 windeployqt 收集
#      Qt 依赖 / 插件 / QML 模块，刷新编译器运行库，最后输出 zip。
#
# 产物： artifacts\windows\gdei-auth-client\gdei-auth-client.exe
#        整个文件夹拷到任何 Windows 都能直接双击运行（不依赖本机是否装了 Qt）。
#
# 用法（在项目根目录，PowerShell 5+）：
#   powershell -ExecutionPolicy Bypass -File .\scripts\build-windows.ps1
# 可选： -QtVersion 6.8.3  -Arch win64_mingw  -BuildDir build  -DistDir artifacts/windows
param(
    [string]$QtVersion = "",   # 留空 = 自动选最新 6.x (仅在需 aqt 安装时生效)
    [string]$Arch      = "",   # 留空 = 自动选 mingw 套件 (仅在需 aqt 安装时生效)
    [string]$BuildDir  = "build",
    [string]$DistDir   = "artifacts/windows",
    [string]$Toolchain = ""
)

$ErrorActionPreference = "Stop"
$SRC = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
if (-not $Toolchain) { $Toolchain = Join-Path $env:USERPROFILE ".cache\gdei-toolchain" }
$dl = Join-Path $Toolchain "dl"
New-Item -ItemType Directory -Force $dl | Out-Null

function Die($m) { Write-Error $m; exit 1 }

# ---------- 0. 源码路径必须是纯 ASCII ----------
# Qt 的 qmlimportscanner / moc / rcc 在 Windows 下按 ANSI 代码页解析参数，
# 中文目录（如 F:\项目\...）会被解码成乱码，configure 直接报 No such file or directory。
# Qt's qmlimportscanner/moc/rcc decode arguments with the ANSI code page on Windows, so a
# non-ASCII source path arrives garbled and configure fails with 'No such file or directory'.
if ($SRC -match '[^\x00-\x7F]') {
    $msg = "源码路径含非 ASCII 字符，Qt 工具链无法处理: $SRC`n请把工程放到纯 ASCII 路径（例如 F:\gdei-auth-client）再构建。`nMove the project to an ASCII-only path and rebuild."
    Die $msg
}
function Run($cmd, $cmdArgs) {
    Write-Host ">> $cmd $($cmdArgs -join ' ')"
    & $cmd @cmdArgs
    if ($LASTEXITCODE -ne 0) { Die "命令失败 (exit $LASTEXITCODE): $cmd $($cmdArgs -join ' ')" }
}
function Dl($url, $out) {
    if (Test-Path $out) { Write-Host "已存在: $out"; return }
    Write-Host "下载 $url"
    Invoke-WebRequest -Uri $url -OutFile $out -UseBasicParsing
}
function Write-Utf8NoBom($path, $text) {
    [System.IO.File]::WriteAllText($path, $text, (New-Object System.Text.UTF8Encoding $false))
}

# ---------- 1. 便携 Python ----------
$pyVer = "3.12.8"
$pyDir = Join-Path $Toolchain "python"
$py = Join-Path $pyDir "python.exe"
if (-not (Test-Path $py)) {
    Dl "https://www.python.org/ftp/python/$pyVer/python-$pyVer-embed-amd64.zip" (Join-Path $dl "python.zip")
    if (-not (Test-Path $pyDir)) { New-Item -ItemType Directory -Force $pyDir | Out-Null }
    Expand-Archive -Path (Join-Path $dl "python.zip") -DestinationPath $pyDir -Force
}
if (-not (Test-Path $py)) { Die "python.exe 不存在: $py" }

# 启用 site + 让 embeddable Python 加载 site-packages（必须无 BOM，否则 python312.zip 路径损坏）
Write-Utf8NoBom (Join-Path $pyDir "python312._pth") `
    "python312.zip`r`n.`r`n`r`n# Uncomment to run site.main() automatically`r`nimport site`r`nLib\site-packages`r`n"

if (-not (Test-Path (Join-Path $pyDir "Scripts\pip.exe"))) {
    Dl "https://bootstrap.pypa.io/get-pip.py" (Join-Path $dl "get-pip.py")
    Run $py @((Join-Path $dl "get-pip.py"), "--no-warn-script-location")
}

# ---------- 2. CMake / Ninja / aqtinstall（pip 安装，稳定不依赖 GitHub 大文件） ----------
Run $py @("-m", "pip", "install", "--quiet", "--no-warn-script-location", "cmake", "ninja", "aqtinstall")
$cmake = Get-Item (Join-Path $pyDir "Scripts\cmake.exe") -ErrorAction SilentlyContinue
$ninja = Get-Item (Join-Path $pyDir "Scripts\ninja.exe") -ErrorAction SilentlyContinue
if (-not $cmake) { Die "cmake.exe 未安装到 $pyDir\Scripts" }
if (-not $ninja) { Die "ninja.exe 未安装到 $pyDir\Scripts" }
$cmakeDir = $cmake.DirectoryName
$ninjaDir = $ninja.DirectoryName
Write-Host "工具链就绪: python=$py  cmake=$($cmake.FullName)  ninja=$($ninja.FullName)"

# aqt 配置：其下载 worker 从配置文件读 response_timeout（默认仅 10 秒），
# 大文件在慢镜像上一读停顿就被掐断 -> 调到 1200s 并加重试，保证 Qt 大包能下完。
$aqtCfg = Join-Path $Toolchain "aqt-settings.ini"
Write-Utf8NoBom $aqtCfg @"
[requests]
connection_timeout = 30
response_timeout = 1200
max_retries_on_connection_error = 10
max_retries_on_checksum_error = 10
max_retries_to_retrieve_hash = 10
retry_backoff = 2
"@

# ---------- 3. 探测已有 Qt6 (MinGW)；没有再用 aqt 安装 ----------
function Find-QtMingw {
    # 递归找 mingw 套件的 qmake.exe，返回套件根目录（bin 的父目录）
    $roots = @(
        (Join-Path $Toolchain "mirrortest"),   # 镜像缓存（如 berkeley 下载的 Qt）
        (Join-Path $Toolchain "Qt"),
        (Join-Path $env:USERPROFILE "Qt"),
        "C:\Qt"
    ) | Where-Object { Test-Path $_ }
    foreach ($r in $roots) {
        $q = Get-ChildItem $r -Recurse -Filter "qmake.exe" -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match '\\mingw(_64)?\\bin\\qmake\.exe$' } |
            Select-Object -First 1
        if ($q) { return $q.Directory.Parent.FullName }
    }
    return $null
}

$qt = Find-QtMingw
if ($qt) {
    Write-Host "复用已有 Qt6 mingw 套件: $qt"
} else {
    Write-Host "本地未发现 Qt6 mingw 套件，回退到 aqtinstall 安装（需可访问 Qt 镜像）..."
    if (-not $QtVersion) {
        $versions = & $py -m aqt list-qt windows desktop 2>$null
        $QtVersion = ($versions -split '\s+' | Where-Object { $_ -match '^6\.\d+\.\d+$' } |
            Sort-Object { [version]$_ } -Descending | Select-Object -First 1)
        if (-not $QtVersion) { Die "无法列出 Qt 版本（aqt 不可用且本地无 Qt）" }
        Write-Host "自动选择 Qt 版本: $QtVersion"
    }
    if (-not $Arch) {
        $arches = & $py -m aqt list-qt windows desktop --arch $QtVersion 2>$null
        $Arch = ($arches -split '\s+' | Where-Object { $_ -match '^win64_mingw$' } | Select-Object -First 1)
        if (-not $Arch) { $Arch = ($arches -split '\s+' | Where-Object { $_ -match 'mingw' } | Select-Object -First 1) }
        if (-not $Arch) { Die "未找到 mingw 套件 (Qt $QtVersion)" }
        Write-Host "自动选择套件: $Arch"
    }
    Run $py @("-m", "aqt", "-c", $aqtCfg, "install-qt", "windows", "desktop", $QtVersion, $Arch, "-O", (Join-Path $Toolchain "Qt"), "--modules", "qt5compat")
    $qt = Find-QtMingw
}
if (-not $qt) { Die "未找到 Qt6 mingw 套件" }

# Core5Compat 提供 GBK QTextCodec；复用旧 Qt 时只补装该模块，不重下基础套件。
$core5CompatConfig = Join-Path $qt "lib\cmake\Qt6Core5Compat\Qt6Core5CompatConfig.cmake"
if (-not (Test-Path $core5CompatConfig)) {
    $qtVersionDir = Split-Path -Parent $qt
    $installedQtVersion = Split-Path -Leaf $qtVersionDir
    $qtArchFolder = Split-Path -Leaf $qt
    $installedQtArch = if ($qtArchFolder -eq "mingw_64") { "win64_mingw" } else { "" }
    if (-not $installedQtArch) { Die "无法识别 Qt 套件架构，请手动安装 qt5compat: $qt" }
    $qtInstallRoot = Split-Path -Parent $qtVersionDir
    Write-Host "为现有 Qt $installedQtVersion 补装 qt5compat..."
    Run $py @("-m", "aqt", "-c", $aqtCfg, "install-qt", "windows", "desktop",
        $installedQtVersion, $installedQtArch, "-O", $qtInstallRoot,
        "--noarchives", "--modules", "qt5compat")
}
if (-not (Test-Path $core5CompatConfig)) { Die "Qt6Core5Compat 未安装，无法提供 GBK 编码支持" }
Write-Host "Qt 套件根: $qt"

# ---------- 3b. 选择 CRT 风味与 Qt 一致的 MinGW 编译器 ----------
# Qt 6.8.3 的 mingw_64 预编译包是 msvcrt 构建。若拿 UCRT 版 g++ 编译，链接期会缺
# libQt6EntryPoint.a 引用的 __imp___argc；即便打垫片接上，启动时也会因跨 CRT 释放堆
# 指针直接 0xC0000374 崩溃。所以先读 Qt6Core.dll 的 CRT 风味，再挑同风味的 g++。
# Qt 6.8.3 mingw_64 is msvcrt-based; building it with a UCRT g++ fails to link
# (__imp___argc) and, even with a shim, aborts at startup on a cross-CRT free (0xC0000374).
# Detect the CRT flavour of Qt6Core.dll first, then require a g++ of the same flavour.
function Get-DllCrtFlavour([string]$dll) {
    if (-not (Test-Path $dll)) { return "unknown" }
    $txt = [System.Text.Encoding]::ASCII.GetString([System.IO.File]::ReadAllBytes($dll))
    if ($txt.Contains("api-ms-win-crt")) { return "ucrt" }
    if ($txt.Contains("msvcrt.dll")) { return "msvcrt" }
    return "unknown"
}
function Get-GccCrtFlavour([string]$gpp) {
    if (-not (Test-Path $gpp)) { return "unknown" }
    # gcc -v 把版本信息写到 stderr；$ErrorActionPreference=Stop 下 2>&1 会把它当成
    # NativeCommandError 抛出，所以这里临时放宽，读完立刻还原。
    # gcc -v prints to stderr, which trips NativeCommandError under Stop; relax locally.
    $prev = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try { $v = (& $gpp -v 2>&1 | Out-String) } finally { $ErrorActionPreference = $prev }
    if ($v -match "-msvcrt-") { return "msvcrt" }
    if ($v -match "-ucrt-") { return "ucrt" }
    return "unknown"
}

$qtCrt = Get-DllCrtFlavour (Join-Path $qt "bin\Qt6Core.dll")
Write-Host "Qt CRT 风味 / Qt CRT flavour: $qtCrt"

function Find-Gpp {
    param([string]$WantCrt)
    # 候选顺序：Qt 自带 Tools\mingw*_64（与 Qt 同源）→ 工具链缓存 MSYS2 → PATH 上的 g++。
    # Order: Qt-shipped Tools\mingw*_64 (same vendor as Qt) → cached MSYS2 → g++ on PATH.
    $cands = @()
    $qtTools = Join-Path (Split-Path -Parent (Split-Path -Parent $qt)) "Tools"
    if (Test-Path $qtTools) {
        foreach ($d in Get-ChildItem $qtTools -Directory -Filter "mingw*_64" -ErrorAction SilentlyContinue) {
            $cands += (Join-Path $d.FullName "bin\g++.exe")
        }
    }
    $cands += (Join-Path $Toolchain "msys64\mingw64\bin\g++.exe")
    $pathGpp = Get-Command g++.exe -ErrorAction SilentlyContinue
    if ($pathGpp) { $cands += $pathGpp.Source }

    foreach ($c in $cands) {
        if (-not (Test-Path $c)) { continue }
        $fl = Get-GccCrtFlavour $c
        if ($WantCrt -ne "unknown" -and $fl -ne "unknown" -and $fl -ne $WantCrt) {
            Write-Host "跳过 CRT 不匹配的编译器（$fl，Qt 为 $WantCrt）: $c"
            continue
        }
        return (Split-Path $c)
    }
    return $null
}

$mingwBin = Find-Gpp -WantCrt $qtCrt
if (-not $mingwBin) {
    Write-Host "未找到 CRT 匹配的 g++，用 aqt 安装 Qt 官方 mingw 工具链 (tools_mingw1310) ..."
    Run $py @("-m", "aqt", "-c", $aqtCfg, "install-tool", "windows", "desktop", "tools_mingw1310", "-O", (Join-Path $Toolchain "Qt"))
    $mingwBin = Find-Gpp -WantCrt $qtCrt
}
if (-not $mingwBin) { Die "未找到 CRT 与 Qt ($qtCrt) 匹配的 g++，请安装 Qt 官方 MinGW 工具链" }
$mingwCrt = Get-GccCrtFlavour (Join-Path $mingwBin "g++.exe")
Write-Host "MinGW bin: $mingwBin (CRT: $mingwCrt)"
if ($qtCrt -ne "unknown" -and $mingwCrt -ne "unknown" -and $mingwCrt -ne $qtCrt) {
    Die "编译器 CRT ($mingwCrt) 与 Qt ($qtCrt) 不一致，产出的 exe 会在启动时崩溃"
}

# ---------- 4. 配置环境并编译 ----------
$env:PATH = "$cmakeDir;$ninjaDir;$mingwBin;$qt\bin;$env:PATH"

Write-Host "==> 配置 CMake"
Run $cmake.FullName @("-S", $SRC, "-B", $BuildDir, "-G", "Ninja",
    "-DCMAKE_BUILD_TYPE=Release",
    "-DCMAKE_PREFIX_PATH=$qt",
    "-DCMAKE_C_COMPILER=gcc",
    "-DCMAKE_CXX_COMPILER=g++")

Write-Host "==> 编译（POST_BUILD 会自动运行 windeployqt 打包全部依赖）"
Run $cmake.FullName @("--build", $BuildDir, "--config", "Release")

# ---------- 5. 暂存打包：exe 复制到暂存目录，对暂存副本跑 windeployqt，出 zip ----------
# 编译树内不再部署 Qt 运行库（POST_BUILD 自动打包已移除）；否则 DLL 倾倒进 build
# 目录会污染后续编译器子进程的 DLL 加载（MinGW g++ 静默退出）。捆绑统一交由
# packaging/windows/deploy.ps1 在暂存目录完成，与 CI release.yml 流程一致。
$deployScript = Join-Path $SRC "packaging\windows\deploy.ps1"
& $deployScript -BuildDir $BuildDir -DistDir $DistDir -QmlDir (Join-Path $SRC "qml")
if ($LASTEXITCODE -ne 0) { Die "打包脚本 deploy.ps1 失败 (exit $LASTEXITCODE)" }

$staging = Join-Path $DistDir "gdei-auth-client"
$zip     = Join-Path $DistDir "gdei-auth-client-windows-x64.zip"

Write-Host ""
Write-Host "==================== 完成 ===================="
Write-Host "自包含目录 : $staging"
Write-Host "  -> 双击其中的 gdei-auth-client.exe 即可运行（已打包全部 Qt 依赖）"
Write-Host "分发包 zip : $zip"
Write-Host "  -> 拷到任何 Windows 机器解压即用"

# 显式归零退出码，避免调用方把成功构建误判为失败。
exit 0
