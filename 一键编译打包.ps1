# ============================================================
#  AntiDupl 深色主题版 · 一键编译并打包
#  作用：调用 Visual Studio 编译 Release x64，再跑官方 MakeBin.cmd，
#        直接产出可直接分发的安装包 AntiDupl.NET-<版本>.exe 与 .zip
#  用法：右键「以 PowerShell 运行」，或在 VS 的开发者 PowerShell 里执行：
#        powershell -ExecutionPolicy Bypass -File .\一键编译打包.ps1
# ============================================================

$ErrorActionPreference = 'Stop'

# 切到脚本所在目录（即仓库根）
$root = Split-Path -Parent $MyInvocation.MyCommand.Definition
Set-Location $root
Write-Host "工作目录：$root" -ForegroundColor Cyan

# ---------- 1. 检查 .NET 10 SDK ----------
$sdks = & dotnet --list-sdks 2>$null
if (-not $sdks -or -not ($sdks | Select-String -Pattern '^10\.')) {
    Write-Warning "未检测到 .NET 10 SDK（本工程目标框架为 net10.0-windows7.0）。"
    Write-Host  "请从 https://dotnet.microsoft.com/download/dotnet/10.0 安装后重试。" -ForegroundColor Yellow
    exit 1
}
Write-Host "已检测到 .NET 10 SDK。" -ForegroundColor Green

# ---------- 2. 定位 MSBuild ----------
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path $vswhere)) {
    Write-Warning "未找到 vswhere.exe，请确认已安装 Visual Studio 2022。"
    Write-Host  "需勾选工作负载：.NET 桌面开发、使用 C++ 的桌面开发。" -ForegroundColor Yellow
    exit 1
}
$msbuild = & $vswhere -latest -products * -requires Microsoft.Component.MSBuild `
    -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (-not $msbuild) {
    Write-Warning "未找到 MSBuild.exe，请在 VS Installer 里补装「使用 C++ 的桌面开发」。"
    exit 1
}
Write-Host "MSBuild：$msbuild" -ForegroundColor Green

# ---------- 3. 准备 vcpkg ----------
$vcpkgRoot = if ($env:VCPKG_ROOT) { $env:VCPKG_ROOT } else { $null }
if ($vcpkgRoot -and (Test-Path (Join-Path $vcpkgRoot 'vcpkg.exe'))) {
    Write-Host "集成 vcpkg：$vcpkgRoot" -ForegroundColor Cyan
    & (Join-Path $vcpkgRoot 'vcpkg.exe') integrate install | Out-Host
} else {
    Write-Warning "未找到可用的 vcpkg。C++ 比对核心依赖它自动拉取第三方库。"
    Write-Host  "一次性安装：" -ForegroundColor Yellow
    Write-Host  "  git clone https://github.com/Microsoft/vcpkg.git" -ForegroundColor Yellow
    Write-Host  "  cd vcpkg; .\bootstrap-vcpkg.bat; .\vcpkg integrate install" -ForegroundColor Yellow
    $go = Read-Host "已装好 vcpkg 并设好 VCPKG_ROOT 了吗？继续请输入 y"
    if ($go -ne 'y') { exit 1 }
}

# ---------- 4. 编译 Release / x64 ----------
Write-Host "`n开始编译（首次会由 vcpkg 下载构建第三方库，耗时较长）……" -ForegroundColor Cyan
& $msbuild 'src\AntiDupl.sln' /p:Configuration=Release /p:Platform=x64 /m /nologo
if ($LASTEXITCODE -ne 0) {
    Write-Warning "编译失败，退出码 $LASTEXITCODE。请查看上方 MSBuild 输出定位错误。"
    exit $LASTEXITCODE
}
Write-Host "编译完成。" -ForegroundColor Green

# ---------- 5. 打包 ----------
Write-Host "`n调用官方打包脚本 MakeBin.cmd ……" -ForegroundColor Cyan
Push-Location 'cmd'
& cmd /c 'MakeBin.cmd'
$code = $LASTEXITCODE
Pop-Location

# ---------- 6. 报告产物 ----------
$version = (Get-Content 'src\version.txt' -Raw).Trim()
$outDir  = Join-Path $root 'out\bin'
Write-Host "`n===== 产物（可直接分发）=====" -ForegroundColor Cyan
Get-ChildItem $outDir -Filter "AntiDupl.NET-$version.*" -ErrorAction SilentlyContinue |
    ForEach-Object { "{0}  ({1:N1} MB)" -f $_.Name, ($_.Length / 1MB) }

Write-Host "`n安装包：out\bin\AntiDupl.NET-$version.exe" -ForegroundColor Green
Write-Host "绿色包：out\bin\AntiDupl.NET-$version.zip" -ForegroundColor Green
Write-Host "注意：MakePublish.cmd 生成的 *_SingleFilePortable.exe.hash.txt 记录的是另一个文件名，属上游脚本小瑕疵，可忽略。" -ForegroundColor DarkGray
